"""Merge PRTS theme entries into one collectible row per name.

Run after the scraper, or rerun locally with:
    python tools/build_prts_curio_catalogue.py
"""

from __future__ import annotations

import csv
import hashlib
import io
import json
import os
import re
import tempfile
from collections import Counter, defaultdict, OrderedDict
from pathlib import Path
from urllib.parse import urlsplit

import requests


OUTPUT = Path(__file__).resolve().parents[1] / "content" / "藏品"
CLASSES = ("先锋", "近卫", "重装", "狙击", "术师", "医疗", "辅助", "特种")
CLASS_PREFIXES = {
    "钝爪-": "先锋", "折戟-": "近卫", "铁卫-": "重装", "残弩-": "狙击",
    "断杖-": "术师", "医者-": "医疗", "支柱-": "辅助", "锈刃-": "特种",
}
# These cross-theme renames use the same image and have the same mechanical effect.
# Keep the later in-game name, except the wiki disambiguation suffix on “复仇者”.
NAME_ALIASES = {
    "锈刃-扰袭": "锈刃-久居",
    "医者-理智固剂": "医者-固化序列",
    "锈刃-无人之境": "锈刃-可视静谧",
    "锈刃-处决": "锈刃-研磨",
    "钝爪-拾柴": "钝爪-掠食",
    "“复仇者”(收藏品)": "“复仇者”",
    "断杖-和声": "断杖-波纹",
    "折戟-战吼": "折戟-裂岩",
}
SUBCLASSES = {
    "决战者", "扩散术师", "链术师", "冲锋手", "尖兵", "战术家", "铁卫", "驭法铁卫",
    "重射手", "神射手", "攻城手", "轰击术师", "无畏者", "伏击客", "阵法术师", "炮手",
    "投掷手", "中坚术师", "武者", "行商", "怪杰", "凝滞师", "削弱者", "护佑者",
    "剑豪", "教官", "处决者", "傀儡师", "要塞", "吟游者", "疗养师", "秘术师",
    "召唤师", "工匠", "群愈师", "链愈师", "行医", "收割者", "斗士", "驭械术师",
    "本源术师", "巫役", "速射手", "回环射手", "哨戒铁卫", "领主", "策士",
}
THEME_LEVELS = (
    "常态化", "高寒化", "冻土化", "极地化", "实在的", "巧思的", "幻想的", "架空的",
    "现代的", "近代的", "古代的", "远古的", "结构化", "半结构化", "非结构化", "混沌化",
)
LEVEL_PATTERN = "|".join(THEME_LEVELS)
TIER_LABELS = ("初级", "中级", "高级", "特级", "终极")
SAFE_CONDITIONAL_PREFIXES = (
    "每场战斗获得", "所有攻击和受击回复的技能每", "战斗后有", "每进入一个非战斗节点，获得源石锭",
    "敌人被晕眩、冰冻、束缚时", "所有干员技能触发后1秒内", "敌人受到的一次性晕眩",
    "所有我方单位每秒回复", "所有我方单位获得", "干员触发闪避后", "随机临时招募1名",
    "每次作战若未损失目标生命", "战斗损伤导致的灯火损失降低", "干员的[斗2]弹药类",
    "我方干员技能结束时",
)
FIELDS = [
    "curio_id", "name", "aliases_json", "category", "target", "enhancement",
    "category_sequence", "classification_path", "effect_path", "sequence_id", "sequence",
    "tier", "tier_rank", "tier_count", "grade_basis", "strength",
    "representative_effect", "description", "primary_image_theme_id", "primary_image_sha256", "primary_image_path",
    "primary_image_source_url", "image_variants_json", "theme_variants_json", "source_keys_json",
    "source_count", "source_theme_count",
]
IMAGE_FIELDS = [
    "sha256", "local_path", "width", "height", "bytes", "curio_ids_json",
    "source_entry_keys_json", "source_urls_json",
]


def compact(value: str) -> str:
    return re.sub(r"\s+", " ", value).strip()


def stable_id(prefix: str, value: str) -> str:
    return prefix + hashlib.sha256(value.encode("utf-8")).hexdigest()[:12]


def select_repeated_source_rows(source_rows: list[dict]) -> list[dict]:
    """Keep only collectibles present in at least two themes from IS2 onward."""
    eligible = [row for row in source_rows if int(row["theme_id"][2:]) >= 2]
    themes: dict[str, set[str]] = defaultdict(set)
    for row in eligible:
        themes[NAME_ALIASES.get(row["name"], row["name"])].add(row["theme_id"])
    repeated = {name for name, theme_ids in themes.items() if len(theme_ids) >= 2}
    return [row for row in eligible if NAME_ALIASES.get(row["name"], row["name"]) in repeated]


def base_effect(effect: str) -> str:
    """Use the first in-theme strength for classification; retain all levels in the source variant."""
    first = re.match(rf"^【(?:{LEVEL_PATTERN})】(.*?)(?=【(?:{LEVEL_PATTERN})】|$)", effect)
    return compact(first.group(1)) if first else compact(effect)


def wiki_group(rows: list[dict]) -> str:
    for row in rows:
        heading = row["category"]
        if heading:
            return re.sub(r"^(?:No\.|编号\.)[\w?.-]+\s*", "", heading).strip()
    return ""


def class_targets(name: str, effect: str) -> list[str]:
    for prefix, profession in CLASS_PREFIXES.items():
        if name.startswith(prefix):
            return [profession]
    found = []
    for profession in CLASSES:
        if (f"【{profession}】干员" in effect or f"{profession}干员的" in effect
                or f"{profession}招募券" in effect or re.search(rf"所有.{{0,6}}{profession}和", effect)):
            found.append(profession)
    return found


def axis(effect: str) -> str:
    if "让探索走向不同的结局" in effect or "让探索开启不同的方向" in effect:
        return "结局路径"
    if "每次战斗中携带" in effect:
        return "战术道具携带"
    if "支援道具" in effect:
        return "道具使用"
    if "元素损伤" in effect or "凋亡" in effect or "灼燃" in effect:
        return "元素损伤"
    if "指挥经验" in effect or "经验值" in effect:
        return "指挥经验"
    if "收藏品" in effect and ("掉落" in effect or "获得" in effect):
        return "藏品获取"
    if ("高台部署" in effect or "低地部署" in effect or "部署在高台" in effect
            or "部署在低地" in effect):
        return "部署地形"
    if "法术抗性" in effect:
        return "法术抗性"
    if "晕眩" in effect or "冰冻" in effect or "寒冷" in effect:
        return "控制效果"
    if "移动速度" in effect:
        return "移动速度"
    if "抵抗" in effect:
        return "抵抗"
    if "庇护" in effect:
        return "庇护"
    if "迷彩" in effect:
        return "迷彩"
    if "力度" in effect:
        return "力度"
    for theme_resource in ("灯火", "钥匙", "掷骰", "骰子", "排异反应", "启示", "灵感", "思绪", "坍缩", "抗干扰指数", "烛火", "负荷", "通宝", "厉钱", "票券", "零件", "加工品", "自然物", "追猎"):
        if theme_resource in effect:
            return theme_resource
    if "部署位" in effect:
        return "部署位"
    if "进阶" in effect and (effect.startswith("立即进阶") or "招募券" not in effect):
        return "进阶"
    if "招募券" in effect or effect.startswith("招募"):
        return "招募"
    if "初始部署费用" in effect or "初始费用" in effect:
        return "开局费用"
    if "可携带干员" in effect and "希望" in effect:
        return "希望与携带上限"
    if "可携带干员" in effect:
        return "携带上限"
    if "可同时部署人数" in effect and "希望" in effect:
        return "希望与部署上限"
    if "可同时部署人数" in effect:
        return "部署上限"
    if "部署费用" in effect and "生命" in effect:
        return "部署费用与生命"
    if "部署费用" in effect and ("回复" in effect or "获得" in effect):
        return "费用回复"
    if "部署费用" in effect:
        return "部署费用"
    if "初始技力" in effect:
        return "初始技力"
    if "技力消耗" in effect or "技力需求" in effect:
        return "技力消耗"
    if "技力" in effect:
        return "技力回复"
    if "再部署时间" in effect:
        return "再部署"
    if "攻击力" in effect and "防御力" in effect and "生命" in effect:
        return "综合属性"
    if "攻击力" in effect and "防御力" in effect:
        return "攻击与防御"
    if "攻击力" in effect and "生命" in effect:
        return "攻击与生命"
    if "防御力" in effect and "生命" in effect:
        return "防御与生命"
    if "攻击速度" in effect or "攻速" in effect:
        return "攻击速度"
    if "攻击力" in effect:
        return "攻击力"
    if "防御力" in effect:
        return "防御力"
    if "生命" in effect:
        return "生命"
    if "希望" in effect:
        return "希望"
    if "源石锭" in effect:
        return "源石锭"
    if "护盾" in effect:
        return "护盾"
    if "治疗" in effect or "回复" in effect:
        return "治疗与恢复"
    if "伤害" in effect:
        return "伤害"
    if "阻挡" in effect:
        return "阻挡"
    if "闪避" in effect:
        return "闪避"
    return "特殊效果"


def classify(name: str, effect: str, group: str, theme: str) -> tuple[str, str, str]:
    effect = base_effect(effect)
    if re.fullmatch(r"初始部署费用\+\d+", effect):
        return "泛用增强", "开局费用", "初始部署费用"
    if "初始费用" in effect:
        return "泛用增强", "开局费用", axis(effect)
    if "遭诅古物" in group:
        return "风险与诅咒", theme, axis(effect)
    if ("叙事珍奇" in group or "让探索走向不同的结局" in effect
            or "让探索开启不同的方向" in effect):
        return "剧情与结局", theme, axis(effect)
    if "支援道具" in group or "调查装备" in group or "每次战斗中携带" in effect:
        return "战术道具", "战斗携带", axis(effect)
    if "支援道具" in effect:
        return "战术道具", "支援道具", axis(effect)
    professions = class_targets(name, effect)
    if professions:
        if len(professions) == 1:
            return "职业增强", professions[0] + "所属", axis(effect)
        return "职业协同", "+".join(professions), axis(effect)
    subclasses = [term for term in re.findall(r"【([^】]+)】", effect) if term in SUBCLASSES]
    if subclasses:
        return "职分增强", "+".join(dict.fromkeys(subclasses)), axis(effect)
    if "招募券" in effect or "招募" in effect or "进阶" in effect:
        return "招募与培养", "全队", axis(effect)
    theme_words = ("零件", "加工品", "自然物", "密文板", "坍缩", "灯火", "思绪", "烛火", "负荷", "岁时", "票券", "骰子", "掷骰", "排异反应", "构想", "启示", "灵感", "燃烛", "通宝", "厉钱", "追猎", "抗干扰指数", "小玩意")
    if any(word in effect for word in theme_words):
        target = next(word for word in theme_words if word in effect)
        return "主题机制", target, axis(effect)
    if any(word in effect for word in ("可携带干员", "可同时部署人数", "目标生命", "希望", "源石锭", "护盾值")):
        match = re.search(r"初始部署费用|可携带干员|可同时部署人数|目标生命|希望|源石锭|护盾值", effect)
        target = {"可携带干员": "携带上限", "可同时部署人数": "部署上限", "护盾值": "护盾"}.get(match.group(), match.group())
        return "泛用增强", target, axis(effect)
    if any(word in effect for word in ("商店", "行商", "节点", "区域", "探索", "钥匙", "刷新", "经验", "收藏品")):
        return "探索经营", theme, axis(effect)
    if any(word in effect for word in ("敌", "攻击", "防御", "伤害", "技力", "生命", "部署", "治疗", "闪避", "阻挡", "迷彩", "元素损伤", "庇护", "弹药", "费用", "攻速", "战术道具", "凋亡", "灼燃")):
        if "所有干员" in effect or "所有我方" in effect or "所有友方" in effect:
            return "泛用增强", "全队", axis(effect)
        return "战斗机制", "战斗", axis(effect)
    return "特殊藏品", theme, axis(effect)


def scalable_template(effect: str, category: str) -> tuple[str, tuple[float, ...], tuple[float, ...]] | None:
    normalized = re.sub(r"\s+", "", base_effect(effect))
    if category in ("风险与诅咒", "剧情与结局", "特殊藏品"):
        return None
    safe_conditional = normalized.startswith(SAFE_CONDITIONAL_PREFIXES)
    if len(normalized) > 110 or (not re.search(r"[+-]\d", normalized) and not safe_conditional):
        return None
    if not safe_conditional and any(word in normalized for word in ("但", "随机", "每次", "每进入", "如果", "让探索", "触发", "获得时", "部署时", "攻击时", "受击时", "战斗结束", "可叠加")):
        return None
    numbers = tuple(float(value) for value in re.findall(r"\d+(?:\.\d+)?", normalized))
    if not numbers or len(numbers) > 3:
        return None
    template = re.sub(r"\d+(?:\.\d+)?", "{数值}", normalized)
    rank_numbers = (-numbers[0], *numbers[1:]) if normalized.startswith("所有攻击和受击回复的技能每") else numbers
    return template, rank_numbers, numbers


def choose_image(rows: list[dict]) -> tuple[dict, list[dict]]:
    variants: dict[str, dict] = OrderedDict()
    frequency = Counter(row["image_sha256"] for row in rows)
    for row in rows:
        digest = row["image_sha256"]
        variant = variants.setdefault(digest, {
            "sha256": digest, "local_path": row["image_local_path"],
            "width": int(row["image_width"]), "height": int(row["image_height"]),
            "bytes": int(row["image_bytes"]), "themes": [], "source_urls": [],
        })
        variant["themes"].append(row["theme_id"])
        if row["image_source_url"] not in variant["source_urls"]:
            variant["source_urls"].append(row["image_source_url"])
    best = max(rows, key=lambda row: (
        int(row["theme_id"][2:]), int(row["image_width"]) * int(row["image_height"]),
        frequency[row["image_sha256"]],
    ))
    return best, list(variants.values())


def validate_aliases(source_rows: list[dict]) -> None:
    names: dict[str, list[dict]] = defaultdict(list)
    for row in source_rows:
        names[row["name"]].append(row)
    for alias, canonical in NAME_ALIASES.items():
        if not names[alias] or not names[canonical]:
            continue
        old = names[alias]
        current = names[canonical]
        if not ({row["image_sha256"] for row in old} & {row["image_sha256"] for row in current}):
            raise ValueError(f"alias no longer shares an image: {alias} -> {canonical}")
        if {row["theme_id"] for row in old} & {row["theme_id"] for row in current}:
            raise ValueError(f"alias appears beside canonical item in one theme: {alias}")
        effect_old = re.sub(r"\s+", "", base_effect(old[0]["effect"])).replace("叠加8次", "叠加8层")
        effect_new = re.sub(r"\s+", "", base_effect(current[0]["effect"])).replace("叠加8次", "叠加8层")
        if effect_old != effect_new:
            raise ValueError(f"alias effect changed: {alias} -> {canonical}")


def build_catalogue(source_rows: list[dict]) -> list[dict]:
    validate_aliases(source_rows)
    by_name: dict[str, list[dict]] = OrderedDict()
    for row in source_rows:
        by_name.setdefault(NAME_ALIASES.get(row["name"], row["name"]), []).append(row)
    records: list[dict] = []
    for name, rows in by_name.items():
        representative = next((row for row in rows if row["name"] == name), rows[0])
        theme = representative["theme"]
        category, target, enhancement = classify(name, representative["effect"], wiki_group(rows), theme)
        primary, image_variants = choose_image(rows)
        source_variants = [{
            "key": row["key"], "name": row["name"], "theme_id": row["theme_id"], "theme": row["theme"],
            "category": row["category"], "effect": row["effect"], "description": row["description"],
            "price": row["price"], "unlock_condition": row["unlock_condition"],
            "acquisition": row["acquisition"], "remarks": row["remarks"],
            "header_annotations": row["header_annotations"], "extra_fields": row["extra_fields"],
            "source_page_url": row["source_page_url"], "source_revision": row["source_revision"],
            "detail_url": row["detail_url"], "image_sha256": row["image_sha256"],
            "image_local_path": row["image_local_path"], "image_source_url": row["image_source_url"],
        } for row in rows]
        scalable = scalable_template(representative["effect"], category)
        if scalable:
            template, strength, display_strength = scalable
            family = (category, target, enhancement, template)
            basis = "数值序列"
        else:
            family = (category, target, enhancement, base_effect(representative["effect"]))
            strength = ()
            display_strength = ()
            basis = "独立效果"
        records.append({
            "curio_id": stable_id("C", name), "name": name,
            "aliases_json": json.dumps([other for other in dict.fromkeys(row["name"] for row in rows) if other != name], ensure_ascii=False),
            "category": category, "target": target, "enhancement": enhancement,
            "category_sequence": f"{category}-{target}",
            "representative_effect": representative["effect"],
            "description": representative["description"],
            "primary_image_theme_id": primary["theme_id"],
            "primary_image_sha256": primary["image_sha256"],
            "primary_image_path": primary["image_local_path"],
            "primary_image_source_url": primary["image_source_url"],
            "image_variants_json": json.dumps(image_variants, ensure_ascii=False),
            "theme_variants_json": json.dumps(source_variants, ensure_ascii=False),
            "source_keys_json": json.dumps([row["key"] for row in rows], ensure_ascii=False),
            "source_count": len(rows), "source_theme_count": len({row["theme_id"] for row in rows}),
            "_family": family, "_strength": strength, "_display_strength": display_strength,
            "grade_basis": basis,
        })
    ids = [record["curio_id"] for record in records]
    if len(ids) != len(set(ids)):
        raise ValueError("collectible ID collision")

    groups: dict[tuple, list[dict]] = defaultdict(list)
    for record in records:
        groups[record["_family"]].append(record)
    for family, members in groups.items():
        strengths = sorted({record["_strength"] for record in members})
        scalable = members[0]["grade_basis"] == "数值序列"
        comparable = scalable and all(
            len(left) == len(right) and all(a <= b for a, b in zip(left, right))
            for left, right in zip(strengths, strengths[1:])
        )
        if scalable and not comparable:
            for record in members:
                record["_family"] = (*family, record["name"])
                record["grade_basis"] = "独立效果"
                record["_strength"] = ()
            continue
        for record in members:
            rank = strengths.index(record["_strength"]) + 1 if comparable else 1
            record["sequence_id"] = stable_id("S", "|".join(family))
            record["sequence"] = record["target"] if record["target"] == record["enhancement"] else f"{record['target']}·{record['enhancement']}"
            record["tier_rank"] = rank
            record["tier_count"] = len(strengths) if comparable else 1
            record["tier"] = TIER_LABELS[rank - 1] if rank <= len(TIER_LABELS) else f"第{rank}级"
            record["strength"] = "/".join(str(int(value)) if value.is_integer() else str(value) for value in record["_display_strength"])
    for record in records:
        if "sequence_id" not in record:
            family = record["_family"]
            record["sequence_id"] = stable_id("S", "|".join(family))
            record["sequence"] = f"{record['target']}·{record['enhancement']}·{record['name']}"
            record["tier_rank"] = 1
            record["tier_count"] = 1
            record["tier"] = "初级"
            record["strength"] = ""
        record["classification_path"] = "-".join((record["category"], record["target"], record["tier"]))
        record["effect_path"] = "/".join((record["category"], record["target"], record["enhancement"], record["tier"]))
        record.pop("_family")
        record.pop("_strength")
        record.pop("_display_strength")
    return records


def image_index(source_rows: list[dict], records: list[dict]) -> list[dict]:
    by_key = {row["key"]: row for row in source_rows}
    indexed = []
    for record in records:
        digest = record["primary_image_sha256"]
        matching = [by_key[key] for key in json.loads(record["source_keys_json"])
                    if by_key[key]["image_sha256"] == digest]
        if not matching:
            raise ValueError(f"primary image has no source entry: {record['name']}")
        first = matching[0]
        indexed.append({
            "sha256": digest, "local_path": record["primary_image_path"],
            "width": first["image_width"], "height": first["image_height"], "bytes": first["image_bytes"],
            "curio_ids_json": json.dumps([record["curio_id"]], ensure_ascii=False),
            "source_entry_keys_json": json.dumps([row["key"] for row in matching], ensure_ascii=False),
            "source_urls_json": json.dumps(list(dict.fromkeys(row["image_source_url"] for row in matching)), ensure_ascii=False),
        })
    if len({item["sha256"] for item in indexed}) != len(records):
        raise ValueError("two collectibles share a representative image")
    return sorted(indexed, key=lambda item: item["sha256"])


def write_atomic(path: Path, content: str, encoding: str = "utf-8") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", encoding=encoding, newline="", dir=path.parent, suffix=".tmp", delete=False) as stream:
        stream.write(content)
        temporary = Path(stream.name)
    os.replace(temporary, path)


def make_csv(rows: list[dict], fields: list[str]) -> str:
    stream = io.StringIO(newline="")
    writer = csv.DictWriter(stream, fieldnames=fields, extrasaction="ignore", lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return stream.getvalue()


def restore_primary_images(source_rows: list[dict], records: list[dict], output: Path) -> None:
    by_key = {row["key"]: row for row in source_rows}
    for record in records:
        digest = record["primary_image_sha256"]
        matching = [by_key[key] for key in json.loads(record["source_keys_json"])
                    if by_key[key]["image_sha256"] == digest]
        path_text = next((row["image_local_path"] for row in matching if row["image_local_path"]), "")
        if not path_text:
            suffix = Path(urlsplit(record["primary_image_source_url"]).path).suffix.lower()
            if suffix not in (".png", ".jpg", ".webp", ".gif"):
                raise ValueError(f"cannot infer image format: {record['name']}")
            path_text = (Path("图片") / digest[:2] / f"{digest}{suffix}").as_posix()
        target = output / path_text
        if not target.resolve().is_relative_to(output.resolve()):
            raise ValueError(f"image path escapes output directory: {target}")
        if not target.is_file():
            response = requests.get(record["primary_image_source_url"], timeout=(10, 60),
                                    headers={"User-Agent": "WorldflipDLC1-PRTS-catalogue/1.0"})
            response.raise_for_status()
            data = response.content
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(f"source image changed: {record['name']}")
            target.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=target.parent, suffix=".tmp", delete=False) as stream:
                stream.write(data)
                temporary = Path(stream.name)
            os.replace(temporary, target)
        for row in matching:
            row["image_local_path"] = path_text


def rebuild(output: Path = OUTPUT) -> None:
    original = output / "藏品信息.jsonl"
    source = output / "来源页面" / "条目记录.jsonl"
    rows_path = original if original.exists() else source
    all_rows = [json.loads(line) for line in rows_path.read_text(encoding="utf-8").splitlines() if line]
    source_rows = select_repeated_source_rows(all_rows)
    records = build_catalogue(source_rows)
    restore_primary_images(source_rows, records, output)
    primary_by_key = {key: record["primary_image_sha256"]
                      for record in records for key in json.loads(record["source_keys_json"])}
    for row in source_rows:
        if row["image_sha256"] != primary_by_key[row["key"]]:
            row["image_local_path"] = ""
    records = build_catalogue(source_rows)
    images = image_index(source_rows, records)
    if len(records) != len({record["name"] for record in records}):
        raise ValueError("duplicate collectible name after merge")
    for image in images:
        if not (output / image["local_path"]).is_file():
            raise ValueError(f"missing retained image: {image['local_path']}")
    write_atomic(output / "藏品信息.csv", make_csv(records, FIELDS), "utf-8-sig")
    write_atomic(output / "图片索引.csv", make_csv(images, IMAGE_FIELDS), "utf-8-sig")
    write_atomic(source, "\n".join(json.dumps(row, ensure_ascii=False) for row in source_rows) + "\n")
    if original.exists():
        original.unlink()
    metadata_path = output / "来源版本.json"
    metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    metadata["selection"] = "IS2及以后、合并别名后至少出现于两个不同主题"
    metadata["image_selection"] = "每件藏品选其最后出现的主题版本贴图；未出现于IS7时取最后实际出现的主题"
    metadata["pages"] = [page for page in metadata["pages"] if int(page["theme_id"][2:]) >= 2]
    retained_by_theme = Counter(row["theme_id"] for row in source_rows)
    for page in metadata["pages"]:
        page.pop("snapshot", None)
        page["retained_count"] = retained_by_theme[page["theme_id"]]
    metadata["source_entry_count"] = len(source_rows)
    metadata["entry_count"] = len(records)
    metadata["unique_image_count"] = len(images)
    metadata["source_image_hash_count"] = len({row["image_sha256"] for row in source_rows})
    metadata["sequence_count"] = len({record["sequence_id"] for record in records})
    write_atomic(metadata_path, json.dumps(metadata, ensure_ascii=False, indent=2) + "\n")
    image_root = (output / "图片").resolve()
    if not image_root.is_relative_to(output.resolve()):
        raise ValueError(f"image library escapes output directory: {image_root}")
    retained_paths = {image["local_path"] for image in images}
    for path in image_root.rglob("*.png"):
        if not path.resolve().is_relative_to(image_root):
            raise ValueError(f"image escapes library: {path}")
        if re.fullmatch(r"[0-9a-f]{64}", path.stem) and path.relative_to(output).as_posix() not in retained_paths:
            path.unlink()
    for folder in image_root.iterdir():
        if folder.is_dir() and not any(folder.iterdir()):
            folder.rmdir()
    for theme_id in range(1, 8):
        snapshot = source.parent / f"IS{theme_id}.html"
        if snapshot.is_file() and snapshot.resolve().is_relative_to(source.parent.resolve()):
            snapshot.unlink()
    page_lines = "\n".join(f"- {page['theme_id']} [{page['title']}]({page['url']})：本页 {page['count']} 件，保留 {page['retained_count']} 条，修订版 {page['revision']}。" for page in metadata["pages"])
    readme = f"""# PRTS 集成战略藏品素材

仅收录傀影与猩红孤钻（IS2）及之后六个集成战略主题中，合并别名后至少出现在两个不同主题的藏品。同步时间（UTC）：{metadata['fetched_at_utc']}。{len(source_rows)} 条符合条件的主题记录合并为 **{len(records)} 件藏品、本地 {len(images)} 张代表主图**，严格一件一图。每件选它最后出现的主题所用贴图（优先 IS7，未出现则依次回溯）；`primary_image_theme_id` 标明所选主题。主题来源共使用 {metadata['source_image_hash_count']} 种图片，其余版本仅保留原 URL 和哈希。同名记录及 8 组图像和效果一致的跨主题改名已合并；旧名称存于 `aliases_json`。

## 文件与关联

- `藏品信息.csv`：**唯一藏品信息表**，每件藏品一行。`classification_path` 为「大类-所属-阶段」，`effect_path` 进一步标出增强项；`sequence_id` 标识可比较的增强序列，`tier_rank` 从弱到强排列。
- `primary_image_sha256`、`primary_image_path` 指向唯一的本地代表主图；`图片索引.csv` 每件藏品一行。`image_variants_json` 保留其他主题图片的原 URL 和哈希，其 `local_path` 为空。
- `theme_variants_json` 保留同一藏品在各主题的效果、售价、获得与解锁条件、说明、图片及来源版本。`来源页面/条目记录.jsonl` 仅保留符合筛选条件的来源记录。
- `来源版本.json` 记录抓取时间、页面修订版、主题记录数和合并结果。同步脚本：`python tools/sync_prts_relics.py`；本地重建分类：`python tools/build_prts_curio_catalogue.py`。

数值模板相同且强度单调递增的藏品共享序列，等值藏品处于同一阶段。例如开局费用 +10、+20、+30 对应「泛用增强-开局费用-初级/中级/高级」；「钝爪-突破」归入「职业增强-先锋所属-初级」，增强项为「部署费用与生命」。复合或剧情效果不强行比较，保留独立序列。后续主题的四档效果保留在 `theme_variants_json`，不混作不同藏品。

PRTS 的[版权说明](https://prts.wiki/w/MediaWiki:Copyright)区分站内内容与《明日方舟》游戏图像、原文的权利归属；站内内容的许可条款见[PRTS:版权](https://prts.wiki/w/PRTS:版权)。本库逐项保留来源 URL 与页面修订版。

## 来源页面

{page_lines}
"""
    write_atomic(output / "README.md", readme)
    print(f"Merged {len(source_rows)} source entries into {len(records)} curios, {metadata['sequence_count']} sequences and {len(images)} images.")
    print("Categories:", dict(Counter(record["category"] for record in records)))


if __name__ == "__main__":
    rebuild()
