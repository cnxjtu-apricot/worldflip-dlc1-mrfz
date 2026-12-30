"""Archive a working tree without editor state, test runs, signing keys or installers."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE = {
    ".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".godot", ".cfg",
    ".py", ".ps1", ".cmd", ".js", ".mjs", ".cjs", ".json", ".uid", ".md",
    ".csv", ".tsv", ".glsl", ".gdextension",
}
MEDIA = {
    ".png", ".webp", ".glb", ".ogg", ".mp3", ".wav", ".ttf", ".res",
    ".bin", ".study", ".table", ".import", ".txt",
}
SKIP = {".godot", "__pycache__", "node_modules", ".git", "checks", ".temp", ".review", "预览"}


def files(include_assets=False):
    for folder in ("game", "tools", "docs", "content/角色设计"):
        allowed = SOURCE | MEDIA if include_assets and folder == "game" else SOURCE
        for base, dirs, names in os.walk(ROOT / folder):
            dirs[:] = [d for d in dirs if d not in SKIP and not d.startswith(".")]
            for name in names:
                path = Path(base, name)
                if name.startswith(".") or name.lower() == "export_credentials.cfg":
                    continue
                if path.suffix.lower() in allowed and not path.is_symlink():
                    yield path
    for key in ("content/角色素材/干员索引.csv",
                "content/角色素材/index.json", "README.md", "AGENTS.md", "开始试玩.cmd"):
        yield ROOT / key


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version", help="Project version, for example 0.2.4")
    parser.add_argument("--assets", action="store_true", help="Include all runtime assets")
    args = parser.parse_args()
    project = (ROOT / "game/project.godot").read_text(encoding="utf-8")
    version = re.search(r'^config/version="([^"]+)"', project, re.MULTILINE)
    if args.version != "接入前" and (not version or version[1] != args.version
                                   or not re.fullmatch(r"\d+\.\d+\.\d+", args.version)):
        parser.error("Version must match game/project.godot")
    suffix = "assets" if args.assets else "source"
    dst = ROOT / "build/archives" / f"{args.version}-{suffix}.zip"
    dst.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(dst, "x", compression=zipfile.ZIP_DEFLATED, compresslevel=5) as out:
        digests = {}
        for path in sorted(files(args.assets)):
            key = path.relative_to(ROOT).as_posix()
            data = path.read_bytes()
            digests[key] = hashlib.sha256(data).hexdigest()
            out.writestr(key, data)
        out.writestr("sha256.json", json.dumps(digests, ensure_ascii=False, indent=2))
    with zipfile.ZipFile(dst) as archive:
        damaged = archive.testzip()
        if damaged:
            raise zipfile.BadZipFile(damaged)
        print(dst.name, len(archive.namelist()), "files,", dst.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
