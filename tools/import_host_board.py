"""Stage only the host board frames used by the standalone DLC battle."""
import json
import shutil
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
HOST = HERE.parents[1] / "game"
OUT = HERE.parent / "game/battle/native"
COMMON = HOST / "assets/common"


def copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)


def clip(source, target, branches):
    used = set()
    for name in branches:
        graph = source / (name + ".parts.json")
        used.update(part["p"] for part in json.loads(graph.read_text())["i"] if "p" in part)
        for suffix in (".parts.json", ".timeline.json"):
            copy(source / (name + suffix), target / (name + suffix))
    for filename, key in (("parts.json", "name"), ("native_atlas.json", "n")):
        rows = [row for row in json.loads((source / filename).read_text()) if row[key] in used]
        (target / filename).write_text(json.dumps(rows, ensure_ascii=False), encoding="utf8")
        if key == "name":
            for row in rows:
                copy(source / row["file"], target / row["file"])


def main():
    for script in ("prototype_board_geometry.gd", "fever_state.gd", "power_flip_data.gd", "paddle_charge.gdshader"):
        copy(HOST / "scripts/expedition" / script, OUT / script)
    copy(COMMON / "scenes/paddle.png", OUT / "paddle.png")
    # Sample the three full-charge colours of paddle_charge.gdshader. The renderer
    # clips the next level by the same UV.y so each squad can share this single atlas.
    blade = Image.open(OUT / "paddle.png").convert("RGBA")
    atlas = Image.new("RGBA", (blade.width * 4, blade.height))
    atlas.paste(blade, (0, 0))
    for stage, rgb in enumerate(((1, .77, .08), (.27, 1, .19), (.91, 1, 1)), 1):
        pixels = []
        for red, _, _, alpha in blade.getdata():
            t = min(1, max(0, (red / 255 - .04) / .46))
            lum = .46 + .54 * t * t * (3 - 2 * t)
            pixels.append((*[round(255 * channel * lum) for channel in rgb], alpha))
        recoloured = Image.new("RGBA", blade.size)
        recoloured.putdata(pixels)
        atlas.paste(recoloured, (blade.width * stage, 0))
    atlas.save(OUT / "paddle_levels.png")
    copy(COMMON / "audio/flipper.mp3", OUT / "flipper.mp3")
    for name in ("fever_frame", "fever_title", "fever_indicator01", "fever_indicator02", "fever_indicator03"):
        copy(COMMON / "field_ui" / (name + ".png"), OUT / (name + ".png"))
    clip(COMMON / "effects/pf_spin", OUT / "pf_spin", ["powerflip_attack_spin_" + n for n in ("one", "two", "three")])
    fever = COMMON / "field_fidelity/fever"
    for phase in ("open", "active", "close"):
        name = "rotation_panel_" + phase
        clip(fever / name, OUT / name, [name])
    for kind in ("base", "arrow"):
        for source in (fever / kind).iterdir():
            if source.suffix in (".json", ".png"):
                copy(source, OUT / kind / source.name)


if __name__ == "__main__":
    main()
