"""Build the portrait DLC catalogue from the local, deduplicated PRTS dataset.

No network requests or image processing. The gallery contains every source
row. Only a fully matched representative effect is eligible for a live roll.
Run from any working directory: python tools/import_prts_relics.py
"""
from __future__ import annotations

import csv
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "content" / "藏品"
DEST = ROOT / "game" / "assets" / "prts"

# These five IDs are referenced by existing stores, events and saved receipts.
SAVED = {
    "热水壶": "kettle", "古旧钱币": "coin", "被撬开的道具箱": "toolbox",
    "游戏室管理员权限卡": "joker", "投币玩具": "coin_toy",
}
# One-time grants from the previous prototype already live in the wallet.
# Replace the item record, not the wallet. No replacement fires on migration.
LEGACY = {
    "first_aid": "《杜林地上环游记》", "spyglass": "锈蚀刀片", "trail_map": "至宝指环",
    "lantern": "人偶之家", "compass": "古旧乐谱残章", "alarm": "锈刃-可视静谧",
    "notes": "解约协议", "ink": "制式防暴用具", "dispatch": "蓝色丝巾",
    "helmet": "难闻的止血剂", "brooch": "赶车夫的长鞭", "flask": "立体艺术装置",
    "satchel": "微缩舞台模型", "biscuits": "特殊抑制器", "wireless": "幸运硬币",
}

# Integer percentages everywhere except flat changes and SP per second.
SIMPLE = {
    r"立即获得目标生命\+(\d+)": "goal",
    r"希望\+(\d+)": "hope",
    r"立即获得源石锭\+(\d+)": "ingots",
    r"每进入一个非战斗节点，获得源石锭\+(\d+)": "on_visit",
    r"战斗掉落的源石锭\+(\d+)%": "loot",
    r"战斗获得的指挥经验\+(\d+)%": "xp",
    r"所有敌方单位的攻击力-(\d+)%": "enemy_atk",
    r"所有敌方单位的防御力-(\d+)%": "enemy_def",
    r"所有敌方单位的生命-(\d+)%": "enemy_hp",
    r"所有我方单位的防御力\+(\d+)%": "def",
    r"所有我方近战单位的攻击力\+(\d+)%": "melee",
    r"所有我方远程单位的攻击力\+(\d+)%": "ranged",
    r"所有我方单位的生命\+(\d+)%": "hp",
    r"所有我方单位法术抗性\+(\d+)": "res",
    r"所有敌方单位受到的物理伤害\+(\d+)%": "physical",
    r"所有敌方单位受到的法术伤害\+(\d+)%": "arts",
    r"所有敌方单位受到的真实伤害\+(\d+)%": "pure",
    r"所有敌方单位受到的元素伤害\+(\d+)%": "element",
    r"所有我方单位每秒回复(\d+)%的最大生命值": "regen",
    r"初始部署费用\+(\d+)": "start_dp",
    r"每场战斗获得(\d+)点临时目标生命值": "temp",
    r"所有干员的初始技力\+(\d+)": "sp",
    r"每有5源石锭，所有我方单位的攻击速度\+(\d+)": "coins_haste",
    r"战斗编队中每有一个职业不同的干员，所有干员的攻击力\+(\d+)%": "diversity",
    r"目标生命值为1时，所有我方单位的攻击速度\+(\d+)": "last_haste",
}
EXACT = {
    "立即进阶两个干员（不消耗希望）": {"promotion": 2},
    "立即进阶三个干员（不消耗希望）": {"promotion": 3},
    "招募4星干员的希望消耗-2": {"hope_cut_4": 2},
    "招募5星干员的希望消耗-2": {"hope_cut_5": 2},
    "招募6星干员的希望消耗-2": {"hope_cut_6": 2},
    "招募所有干员的希望消耗-2": {"hope_cut": 2},
    "商店中购买道具所需源石锭-50%": {"half_price": 1},
    "所有我方单位受到的治疗和生命回复效果+20%": {"care": 20},
    "所有我方单位受到的治疗和生命回复效果+30%": {"care": 30},
    "所有我方单位获得15%物理闪避": {"phys_dodge": 15},
    "所有我方单位获得15%法术闪避": {"arts_dodge": 15},
    "所有我方单位获得10%物理与法术闪避": {"phys_dodge": 10, "arts_dodge": 10},
    "所有干员每次受到伤害时回复1点技力，每次受到元素损伤时回复1点技力": {"hurt_sp": 1},
    "所有干员技能触发后1秒内攻击力+60%": {"skill_burst": 60},
    "所有干员技能触发后1秒内攻击力+100%": {"skill_burst": 100},
    "所有我方单位仅阻挡1名敌人时，攻击力+100%": {"duel": 100},
    "仅一次，在非区域最终战斗中失败时不结束探索，目标生命+1并继续下一步行动": {"rescue": 1},
    "所有干员攻击【感染生物】时攻击力提升至150%并使其失去特殊能力3秒": {"quarantine": 50},
    "所有干员在场上停留100秒后防御力+300，法术抗性+30": {"entrench": 100},
    "所有我方单位受到的治疗和生命回复效果+30%，且受到的元素损伤-30%": {"care": 30, "element_guard": 30},
    "所有我方单位的法术抗性+15，且部署后抵挡一次伤害": {"res": 15, "layers": 1},
    "所有我方单位受到的治疗溢出时，周围敌人会受到相当于该次溢出治疗量的法术伤害": {"overflow": 1},
    "战斗后掉落招募券时，增加一个可选项": {"voucher_extra": 1},
    "可携带干员+1，可同时部署人数+1，护盾值+1": {"carry": 1, "deploy": 1, "shield": 1},
    "所有我方干员技能未开启时60秒内攻击力逐渐提升至最高+60%，每次技能结束时失去该加成": {"patience": 60},
    "所有我方单位在部署时获得2层护盾": {"layers": 2},
    "目标生命为1时，所有干员的阻挡数+2": {"last_block": 2},
    "目标生命为1时，所有干员每2秒额外回复1点技力": {"last_sp": 1},
    "目标生命为1时，所有我方单位的攻击力+50%，集齐3件及以上国王收藏品后变为+150%": {"last_atk": 50},
    "回复4目标生命，护盾值+2": {"heal": 4, "shield": 2},
    "护盾值+5": {"shield": 5},
    "护盾值+2，将目标生命全部转化为等量护盾值（目标生命不会低于1）": {"shield": 2, "convert": 1},
    "随机临时招募1名5星干员，且直接就是已进阶的状态": {"temporary": 5},
    "随机临时招募1名6星干员，且直接就是已进阶的状态": {"temporary": 6},
    "战斗结束后使目标生命-2（目标生命不会低于1），希望+1，源石锭+5": {"tribute": 1},
    "所有我方近战单位部署时获得相当于最大生命50%的屏障": {"wood": 50},
    "所有我方单位阻挡2名及以上敌人后，攻击力+40%，防御力+40%，持续30秒": {"two_block": 40},
    "所有我方单位阻挡3名及以上敌人后，攻击速度+80，获得50%的物理和法术闪避，持续30秒": {"three_block": 80},
    "所有干员周围4格每有一名干员，攻击力+20%": {"company": 20},
    "护盾值+1；战斗开始时如果拥有护盾值，所有我方单位的最大生命+60%": {"shield": 1, "shield_hp": 60},
    "战斗后有概率使所有我方单位的攻击力和防御力永久+5%（最多叠加10层）": {"altar": 5},
    "每次在诡意行商购买一件道具，或在失与得交换一次，希望+1": {"purchase_hope": 1},
    "每通过一场紧急作战，所有我方单位的生命值永久+3%（最多叠加15层）": {"urgent_hp": 3},
    "每通过一场紧急作战，所有我方单位的攻击速度永久+5（最多叠加15层）": {"urgent_haste": 5},
    "所有干员从异常状态恢复后，攻击力+60%并获得抵抗，持续15秒": {"recover_atk": 60},
    "战斗获得的指挥经验+20%，指挥等级到达10级时，立刻获得50源石锭": {"xp": 20, "key": 50},
    "护盾值+3，将目标生命全部转化为等量护盾值且战斗结束后使目标生命-1，护盾值+1": {"shield": 3, "convert": 1, "shield_exchange": 1},
    "目标生命为1时，所有干员每2秒额外回复1点技力和3%的生命值": {"last_sp": 1, "last_regen": 3},
    "目标生命值达到上限时，所有干员的防御力+20%，法术抗性+10": {"full_def": 20, "full_res": 10},
    "目标生命值达到上限时，所有干员的攻击速度+30": {"full_haste": 30},
    "目标生命值达到上限时，所有干员的最大生命值+80%，集齐3件及以上魔王收藏品后变为+200%": {"full_hp": 80},
    "立即获得目标生命+2，希望+1": {"goal": 2, "hope": 1},
    "立即进阶一个干员（不消耗希望）": {"promotion": 1},
    "战斗后掉落收藏品时，增加一个可选项": {"choices": 1},
    "所有我方单位的攻击力和防御力+35%，生命+45%": {"atk": 35, "def": 35, "hp": 45},
    "所有干员的部署费用+5，但攻击力、防御力和生命+10%": {"cost": 5, "atk": 10, "def": 10, "hp": 10},
    "回复7目标生命，每次战斗结束后额外回复1目标生命": {"heal": 7, "victory_heal": 1},
    "所有敌方单位的生命-15%，移动速度-15%": {"enemy_hp": 15, "enemy_speed": 15},
    "所有敌方单位受到的法术伤害+20%，受到的元素损伤+100%": {"arts": 20, "element": 100},
    "所有敌方单位受到的法术伤害+10%，受到的元素损伤+50%": {"arts": 10, "element": 50},
    "战斗开始时，使随机一名干员在本局内攻击力+100%，生命+100%": {"lucky": 100},
    "作战开始时，我方部署费用最高的干员攻击力与防御力+50%": {"dearest": 50},
    "战斗开始时，打乱所有干员的部署费用": {"shuffle": 1},
}
ROLE_RULES = {
    "攻击力+25%": {"atk": 25},
    "攻击力+60%": {"atk": 60},
    "攻击力+20%": {"atk": 20},
    "攻击力+50%，防御力+50%": {"atk": 50, "def": 50},
    "攻击力+40%，防御力+40%": {"atk": 40, "def": 40},
    "生命-40%，但攻击力+40%": {"hp": -40, "atk": 40},
    "生命-40%，但造成的法术伤害+70%": {"hp": -40, "arts_out": 70},
    "防御力-40%，但攻击力+40%，攻击速度+30": {"def": -40, "atk": 40, "haste": 30},
    "生命值+40%，防御力+40%，法术抗性+20": {"hp": 40, "def": 40, "res": 20},
    "部署费用-2，生命+60%": {"cost": -2, "hp": 60},
    "部署费用-3，生命+40%": {"cost": -3, "hp": 40},
    "部署费用-3，生命+60%": {"cost": -3, "hp": 60},
    "初始技力+15": {"sp": 15},
    "技力消耗-35%": {"discount_sp": 35},
    "技力消耗-40%": {"discount_sp": 40},
    "技力恢复+0.4/s": {"regen_sp": 0.4},
    "技力恢复+0.3/s": {"regen_sp": 0.3},
    "攻击速度+70": {"haste": 70},
    "攻击速度+50": {"haste": 50},
    "攻击速度+30": {"haste": 30},
    "再部署时间-35%": {"redeploy": 35},
}


def rules(s: str) -> dict:
    if s in EXACT:
        return EXACT[s]
    for pattern, key in SIMPLE.items():
        if match := re.fullmatch(pattern, s):
            return {key: int(match[1])}
    if m := re.fullmatch(r"希望\+(\d+)(?:，可携带干员\+(\d+))?(?:，可同时部署人数\+(\d+))?", s):
        return {"hope": int(m[1]), "carry": int(m[2] or 0), "deploy": int(m[3] or 0)}
    if m := re.fullmatch(r"所有【(.+?)】干员的?(.+)", s):
        return {"job": m[1], **ROLE_RULES[m[2]]} if m[2] in ROLE_RULES else {}
    if m := re.fullmatch(r"所有自然回复技能的技力恢复\+([0-9.]+)/s", s):
        return {"passive_sp": float(m[1])}
    if m := re.fullmatch(r"所有攻击和受击回复的技能每([0-9.]+)秒回复1点技力", s):
        return {"period": float(m[1])}
    if m := re.fullmatch(r"可同时部署人数\+(\d+)，所有我方单位的(防御力|生命值)\+(\d+)%", s):
        return {"deploy": int(m[1]), "def" if m[2] == "防御力" else "hp": int(m[3])}
    if m := re.fullmatch(r"可携带干员\+(\d+)，所有我方单位的(攻击速度|攻击力|攻击力、防御力和生命值)\+(\d+)%?", s):
        stats = {"攻击速度": ["haste"], "攻击力": ["atk"], "攻击力、防御力和生命值": ["atk", "def", "hp"]}
        return {"carry": int(m[1]), **dict.fromkeys(stats[m[2]], int(m[3]))}
    if m := re.fullmatch(r"可携带干员\+(\d+)，所有我方单位每秒回复(\d+)点生命", s):
        return {"carry": int(m[1]), "flat_regen": int(m[2])}
    if m := re.fullmatch(r"战斗编队中每有一名(.+?)和(.+?)干员，所有\1和\2干员的(攻击速度|攻击力|防御力)\+(\d+)%?", s):
        key = {"攻击速度": "haste", "攻击力": "atk", "防御力": "def"}[m[3]]
        return {"pair": [m[1], m[2]], key: int(m[4])}
    if m := re.fullmatch(r"所有干员部署后10秒内攻击速度\+(\d+)", s):
        return {"opening_haste": int(m[1])}
    return {}


def gd(v):
    return json.dumps(v, ensure_ascii=False, separators=(",", ":"))


def build():
    with (SOURCE / "藏品信息.csv").open(encoding="utf-8-sig", newline="") as src:
        rows = list(csv.DictReader(src))
    assert len(set(r["curio_id"] for r in rows)) == len(rows)
    assert len(set(r["primary_image_sha256"] for r in rows)) == len(rows)
    ids = {r["name"]: SAVED.get(r["name"], r["curio_id"]) for r in rows}
    assert len(set(ids.values())) == len(rows)
    assert SAVED.keys() <= ids.keys()
    icon_order = list(SAVED) + [r["name"] for r in rows if r["name"] not in SAVED]
    entries, images = [], {}
    for r in rows:
        name = r["name"]
        effect = rules(r["representative_effect"])
        key = r["curio_id"]
        assert re.fullmatch(r"C[a-f0-9]+", key)
        path = (SOURCE / r["primary_image_path"]).resolve()
        assert path.is_relative_to(SOURCE.resolve())
        png = path.read_bytes()
        assert hashlib.sha256(png).hexdigest() == r["primary_image_sha256"], name
        images[key] = png
        variants = json.loads(r["theme_variants_json"])
        price = next((int(v["price"]) for v in variants if str(v.get("price", "")).isdigit()), 0)
        item = {
            "id": ids[name], "source_id": key, "name": name, "aliases": json.loads(r["aliases_json"]),
            "icon": icon_order.index(name), "description": r["representative_effect"],
            "flavor": r["description"], "price": price, "group": r["category"],
            "category": r["category"], "target": r["target"], "enhancement": r["enhancement"],
            "sequence_id": r["sequence_id"], "sequence": r["sequence"], "tier": r["tier"],
            "tier_rank": int(r["tier_rank"]), "tier_count": int(r["tier_count"]),
            "playable": bool(effect), "effect": effect,
        }
        entries.append(item)

    active = {e["id"] for e in entries if e["playable"]}
    assert set(SAVED.values()) <= active
    old = {old: ids[name] for old, name in LEGACY.items()}
    assert set(old.values()) <= active
    assert len(set(old.values())) == len(old)
    lookup = {item["id"]: i for i, item in enumerate(entries)}
    icons = [r["curio_id"] for r in sorted(rows, key=lambda r: icon_order.index(r["name"]))]
    text = '\n'.join([
        'extends RefCounted',
        '# Generated by tools/import_prts_relics.py from content/藏品/藏品信息.csv.',
        'const ALL := [', *['\t' + gd(e) + ',' for e in entries], ']',
        'const ICONS := ' + gd(icons),
        'const LOOKUP := ' + gd(lookup),
        'const REPLACEMENTS := ' + gd(old), '',
    ])
    DEST.mkdir(parents=True, exist_ok=True)
    for key, png in images.items():
        dst = DEST / (key + '.png')
        if not dst.exists() or dst.read_bytes() != png:
            dst.write_bytes(png)
    gdfile = DEST / 'catalogue.gd'
    if not gdfile.exists() or gdfile.read_text(encoding='utf-8') != text:
        gdfile.write_text(text, encoding='utf-8', newline='\n')
    print(f'{len(images)} PRTS images verified · {len(active)} playable · {len(old)} legacy migrations')


if __name__ == "__main__":
    build()
