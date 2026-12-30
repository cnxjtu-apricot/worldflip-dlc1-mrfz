"""Sync repeated collectibles from the six PRTS catalogues after IS1.

Usage:
    python tools/sync_prts_relics.py --audit
    python tools/sync_prts_relics.py
    python tools/sync_prts_relics.py --verify
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import json
import os
import re
import tempfile
import threading
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote, urljoin, urlsplit, urlunsplit

import requests
from bs4 import BeautifulSoup
from PIL import Image
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry


API = "https://prts.wiki/api.php"
OUTPUT = Path(__file__).resolve().parents[1] / "content" / "藏品"
PAGES = [
    ("IS2", "傀影与猩红孤钻/长生者宝盒"),
    ("IS3", "水月与深蓝之树/生物制品陈设"),
    ("IS4", "探索者的银凇止境/仪式用品索引"),
    ("IS5", "萨卡兹的无终奇语/想象实体图鉴"),
    ("IS6", "岁的界园志异/珍玩集册"),
    ("IS7", "沉沦者的黑流树海/拟造物质编目"),
]
EXPECTED_COUNTS = {"IS2": 245, "IS3": 262, "IS4": 263, "IS5": 296, "IS6": 294, "IS7": 251}
THREAD_LOCAL = threading.local()


def make_session() -> requests.Session:
    session = requests.Session()
    session.headers.update({"User-Agent": "WorldflipDLC1-PRTS-catalogue/1.0 (asset research; six catalogue pages)"})
    retry = Retry(total=5, backoff_factor=0.7, status_forcelist=[429, 500, 502, 503, 504], allowed_methods=["GET"])
    adapter = HTTPAdapter(max_retries=retry, pool_connections=8, pool_maxsize=8)
    session.mount("https://", adapter)
    return session


def worker_session() -> requests.Session:
    if not hasattr(THREAD_LOCAL, "session"):
        THREAD_LOCAL.session = make_session()
    return THREAD_LOCAL.session


def compact(text: str) -> str:
    return re.sub(r"\s+", " ", text).strip()


def clean_text(tag) -> str:
    copy = BeautifulSoup(str(tag), "html.parser")
    for unwanted in copy.select("style, script"):
        unwanted.decompose()
    return compact(copy.get_text(" ", strip=True))


def source_url(title: str) -> str:
    return "https://prts.wiki/w/" + quote(title.replace(" ", "_"), safe="/")


def full_image_url(url: str) -> str:
    """Use the original MediaWiki file rather than its 100px thumbnail."""
    absolute = urljoin("https://prts.wiki", url)
    parts = urlsplit(absolute)
    match = re.fullmatch(r"/thumb/([^/]+)/([^/]+)/([^/]+)/[^/]+", parts.path)
    if match and parts.netloc == "media.prts.wiki":
        return urlunsplit((parts.scheme, parts.netloc, "/" + "/".join(match.groups()), "", ""))
    return absolute


def fetch_catalogue(session: requests.Session, theme_id: str, title: str) -> tuple[dict, list[dict]]:
    response = session.get(API, params={"action": "parse", "page": title, "prop": "text|revid", "format": "json"}, timeout=(10, 120))
    response.raise_for_status()
    payload = response.json()
    if "error" in payload:
        raise RuntimeError(f"PRTS API {title}: {payload['error']}")
    page = payload["parse"]
    html = page["text"]["*"]
    soup = BeautifulSoup(html, "html.parser")
    tables = soup.select("table.wikitable.logo.prts-table-dark")
    metadata = {
        "theme_id": theme_id,
        "theme": title.split("/", 1)[0],
        "catalogue": title.split("/", 1)[1],
        "title": page["title"],
        "pageid": page["pageid"],
        "revision": page["revid"],
        "url": source_url(page["title"]),
        "count": len(tables),
    }
    entries = [parse_table(table, metadata) for table in tables]
    return metadata, entries


def parse_table(table, page: dict) -> dict:
    tbody = table.find("tbody", recursive=False)
    if tbody is None:
        raise ValueError(f"{page['title']}: table without tbody")
    rows = tbody.find_all("tr", recursive=False)
    first = rows[0].find_all(["th", "td"], recursive=False)
    if len(first) < 2:
        raise ValueError(f"{page['title']}: invalid first row")
    number_match = re.fullmatch(r"(?:No\.\s*)?([A-Za-z0-9]+)", clean_text(first[0]))
    if number_match is None:
        raise ValueError(f"{page['title']}: invalid number {clean_text(first[0])!r}")
    number = number_match.group(1)
    name_header = first[1]
    name = compact(next(name_header.stripped_strings))
    if not name or name == "查看详情页面":
        raise ValueError(f"{page['title']} #{number}: invalid name")
    detail_link = name_header.find("a", string=lambda s: s and "查看详情页面" in s)
    detail_url = urljoin("https://prts.wiki", detail_link["href"]) if detail_link else ""
    header_annotations = []
    for div in name_header.find_all("div", recursive=False):
        value = clean_text(div)
        if value and value != "查看详情页面":
            header_annotations.append(value.replace("查看详情页面", "").strip())
    header_annotations = [value for value in header_annotations if value]
    image = table.find("img")
    image_url = full_image_url(image.get("src") or image.get("data-src") or "") if image else ""
    if not image_url:
        raise ValueError(f"{page['title']} #{number}: image missing")

    fields: dict[str, list[str]] = defaultdict(list)
    for row in rows[3:]:
        cells = row.find_all(["th", "td"], recursive=False)
        for index, cell in enumerate(cells[:-1]):
            if cell.name == "th" and cells[index + 1].name == "td":
                label = clean_text(cell)
                value = clean_text(cells[index + 1])
                if label and value:
                    fields[label].append(value)

    heading = table.find_previous(["h2", "h3"])
    category = clean_text(heading) if heading else ""
    second = rows[1].find_all(["th", "td"], recursive=False)
    third = rows[2].find_all(["th", "td"], recursive=False)
    labels = [clean_text(cell) for cell in second if cell.name == "th"]
    values = [cell for cell in third if cell.name == "td"]
    if "效果" not in labels or not values:
        raise ValueError(f"{page['title']} #{number}: effect cell missing")
    price = clean_text(values[0]) if "售价" in labels else ""
    effect_cell = values[-1]
    descriptions = [clean_text(tag) for tag in effect_cell.find_all("i")]
    effect_copy = BeautifulSoup(str(effect_cell), "html.parser")
    for italic in effect_copy.find_all("i"):
        italic.decompose()
    effect = clean_text(effect_copy)

    return {
        "key": f"{page['theme_id']}:{number}",
        "theme_id": page["theme_id"],
        "theme": page["theme"],
        "catalogue": page["catalogue"],
        "category": category,
        "number": number,
        "name": name,
        "price": price,
        "effect": effect,
        "description": "\n".join(descriptions),
        "unlock_condition": "\n".join(fields.pop("解锁条件", [])),
        "acquisition": "\n".join(fields.pop("获取方式", [])),
        "remarks": "\n".join(fields.pop("备注", [])),
        "header_annotations": "\n".join(header_annotations),
        "extra_fields": dict(fields),
        "source_page_url": page["url"] + "#" + quote(number),
        "source_revision": page["revision"],
        "detail_url": detail_url,
        "image_source_url": image_url,
        "image_sha256": "",
        "image_local_path": "",
        "image_width": "",
        "image_height": "",
        "image_bytes": "",
        "raw_table_text": clean_text(table),
    }


def download_image(url: str) -> dict:
    response = worker_session().get(url, timeout=(10, 90))
    response.raise_for_status()
    data = response.content
    with Image.open(io.BytesIO(data)) as image:
        image.verify()
    with Image.open(io.BytesIO(data)) as image:
        image_format = image.format
        width, height = image.size
    extensions = {"PNG": "png", "JPEG": "jpg", "WEBP": "webp", "GIF": "gif"}
    if image_format not in extensions:
        raise ValueError(f"unsupported image type {image_format}: {url}")
    digest = hashlib.sha256(data).hexdigest()
    relative = Path("图片") / digest[:2] / f"{digest}.{extensions[image_format]}"
    target = OUTPUT / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        if hashlib.sha256(target.read_bytes()).hexdigest() != digest:
            raise ValueError(f"existing image hash mismatch: {target}")
    else:
        with tempfile.NamedTemporaryFile(dir=target.parent, suffix=".tmp", delete=False) as temp:
            temp.write(data)
            temp_path = Path(temp.name)
        os.replace(temp_path, target)
    return {
        "sha256": digest,
        "path": relative.as_posix(),
        "width": width,
        "height": height,
        "bytes": len(data),
    }


def atomic_write_text(path: Path, content: str, encoding: str = "utf-8") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding=encoding, newline="", dir=path.parent, suffix=".tmp", delete=False) as temp:
        temp.write(content)
        temp_path = Path(temp.name)
    os.replace(temp_path, path)


def validate(pages: list[dict], entries: list[dict]) -> None:
    actual = Counter(row["theme_id"] for row in entries)
    for page in pages:
        theme_id = page["theme_id"]
        if actual[theme_id] != page["count"]:
            raise ValueError(f"{theme_id}: parsed {actual[theme_id]} entries, page has {page['count']} tables")
        if actual[theme_id] < EXPECTED_COUNTS[theme_id]:
            raise ValueError(f"{theme_id}: page count fell from baseline {EXPECTED_COUNTS[theme_id]} to {actual[theme_id]}")
    keys = [row["key"] for row in entries]
    if len(keys) != len(set(keys)):
        duplicate = [key for key, count in Counter(keys).items() if count > 1]
        raise ValueError(f"duplicate catalogue keys: {duplicate}")
    for row in entries:
        if not row["name"] or not row["effect"] or not row["image_source_url"]:
            raise ValueError(f"incomplete row {row['key']}")


def sync(workers: int, audit: bool) -> None:
    from build_prts_curio_catalogue import select_repeated_source_rows

    session = make_session()
    pages: list[dict] = []
    entries: list[dict] = []
    for theme_id, title in PAGES:
        page, rows = fetch_catalogue(session, theme_id, title)
        pages.append(page)
        entries.extend(rows)
        print(f"{theme_id} {page['title']}: {len(rows)} entries, revision {page['revision']}", flush=True)
    validate(pages, entries)
    all_count = len(entries)
    entries = select_repeated_source_rows(entries)
    urls = sorted({row["image_source_url"] for row in entries})
    print(f"Selected: {len(entries)}/{all_count} theme entries, {len(urls)} distinct image URLs", flush=True)
    if audit:
        print("Additional fields:", dict(Counter(key for row in entries for key in row["extra_fields"])))
        print("Image hosts:", dict(Counter(urlsplit(url).netloc for url in urls)))
        return

    images: dict[str, dict] = {}
    failures: dict[str, str] = {}
    with ThreadPoolExecutor(max_workers=workers) as executor:
        tasks = {executor.submit(download_image, url): url for url in urls}
        for done, future in enumerate(as_completed(tasks), 1):
            url = tasks[future]
            try:
                images[url] = future.result()
            except Exception as exc:
                failures[url] = str(exc)
            if done % 100 == 0 or done == len(urls):
                print(f"Images: {done}/{len(urls)}, failures: {len(failures)}", flush=True)
    if failures:
        for url, reason in list(failures.items())[:20]:
            print(f"FAILED {url}: {reason}")
        raise RuntimeError(f"{len(failures)} images failed; catalogues were not written")

    for row in entries:
        image = images[row["image_source_url"]]
        row["image_sha256"] = image["sha256"]
        row["image_local_path"] = image["path"]
        row["image_width"] = image["width"]
        row["image_height"] = image["height"]
        row["image_bytes"] = image["bytes"]

    atomic_write_text(OUTPUT / "藏品信息.jsonl", "\n".join(json.dumps(row, ensure_ascii=False) for row in entries) + "\n")
    metadata = {
        "fetched_at_utc": datetime.now(timezone.utc).isoformat(),
        "source_api": API,
        "pages": pages,
    }
    atomic_write_text(OUTPUT / "来源版本.json", json.dumps(metadata, ensure_ascii=False, indent=2) + "\n")
    from build_prts_curio_catalogue import rebuild

    rebuild(OUTPUT)
    print(f"Wrote the merged catalogue to {OUTPUT}", flush=True)


def verify() -> None:
    from build_prts_curio_catalogue import FIELDS, IMAGE_FIELDS, build_catalogue, image_index, select_repeated_source_rows

    metadata = json.loads((OUTPUT / "来源版本.json").read_text(encoding="utf-8"))
    with (OUTPUT / "藏品信息.csv").open(encoding="utf-8-sig", newline="") as stream:
        entries = list(csv.DictReader(stream))
    with (OUTPUT / "来源页面" / "条目记录.jsonl").open(encoding="utf-8") as stream:
        source_entries = [json.loads(line) for line in stream if line.strip()]
    with (OUTPUT / "图片索引.csv").open(encoding="utf-8-sig", newline="") as stream:
        images = list(csv.DictReader(stream))
    if (len(entries) != metadata["entry_count"] or len(source_entries) != metadata["source_entry_count"]
            or len(images) != metadata["unique_image_count"]):
        raise ValueError("index count mismatch")
    if len(entries) != len(images):
        raise ValueError("collectibles and local images are not one-to-one")
    if len({row["image_sha256"] for row in source_entries}) != metadata["source_image_hash_count"]:
        raise ValueError("source image variant count mismatch")
    if source_entries != select_repeated_source_rows(source_entries):
        raise ValueError("source record filter mismatch")
    if any(int(row["source_theme_count"]) < 2 for row in entries):
        raise ValueError("single-theme collectible in merged catalogue")
    for entry in entries:
        latest = max(json.loads(entry["theme_variants_json"]), key=lambda variant: int(variant["theme_id"][2:]))
        if (entry["primary_image_theme_id"] != latest["theme_id"]
                or entry["primary_image_sha256"] != latest["image_sha256"]
                or entry["primary_image_source_url"] != latest["image_source_url"]):
            raise ValueError(f"representative image is not from the latest theme: {entry['name']}")
    primary_by_key = {key: row["primary_image_sha256"]
                      for row in entries for key in json.loads(row["source_keys_json"])}
    if any(row["image_local_path"] and row["image_sha256"] != primary_by_key[row["key"]]
           for row in source_entries):
        raise ValueError("unselected image variant still has a local path")
    rebuilt = build_catalogue(source_entries)
    rebuilt_images = image_index(source_entries, rebuilt)
    if len(rebuilt) != len(entries) or len(rebuilt_images) != len(images):
        raise ValueError("rebuilt catalogue count mismatch")
    for row, expected in zip(entries, rebuilt):
        if any(row[field] != str(expected[field]) for field in FIELDS):
            raise ValueError(f"merged catalogue mismatch: {row['curio_id']}")
    for row, expected in zip(images, rebuilt_images):
        if any(row[field] != str(expected[field]) for field in IMAGE_FIELDS):
            raise ValueError(f"image index mismatch: {row['sha256']}")
    if {row["primary_image_sha256"] for row in entries} != {image["sha256"] for image in images}:
        raise ValueError("representative image hashes do not match the image library")
    for image in images:
        path = OUTPUT / image["local_path"]
        if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != image["sha256"]:
            raise ValueError(f"bad image hash: {path}")
    if {page["theme_id"] for page in metadata["pages"]} != {theme_id for theme_id, _ in PAGES}:
        raise ValueError("wrong catalogue page scope")
    if sum(page["retained_count"] for page in metadata["pages"]) != len(source_entries):
        raise ValueError("retained page counts do not match source records")
    if len(list((OUTPUT / "图片").rglob("*.png"))) != len(images):
        raise ValueError("unused or missing local image files")
    print(f"Verified {len(source_entries)} source entries, {len(entries)} merged curios and {len(images)} image hashes.")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--audit", action="store_true", help="inspect live pages without writing files")
    parser.add_argument("--verify", action="store_true", help="verify the existing local catalogue")
    parser.add_argument("--workers", type=int, default=6, help="parallel image downloads (default: 6)")
    args = parser.parse_args()
    if args.verify:
        verify()
    else:
        sync(args.workers, args.audit)


if __name__ == "__main__":
    main()
