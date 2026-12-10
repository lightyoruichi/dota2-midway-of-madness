#!/usr/bin/env python3
"""Diff the installed game's Midway text data (data/game, copied from dota_addons/dark_carnival)
against the pre-update datamine (data/baseline, midwaywiki JSON) -> skill/references/game-update.md

  python3 scripts/gamediff.py            # uses data/game as already copied
  python3 scripts/gamediff.py --copy     # re-copy from the local Dota 2 install first

ponytail: text KV only. Souvenir pools / difficulty / encounters live in compiled .vdata_c and are not decoded.
"""
import json, re, shutil, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import kv

ROOT = Path(__file__).resolve().parent.parent
G, B = ROOT / "data/game", ROOT / "data/baseline"
OUT = ROOT / "skill/references/game-update.md"
DOTA = Path.home() / "Library/Application Support/Steam/steamapps/common/dota 2 beta/game"

if "--copy" in sys.argv:
    src = DOTA / "dota_addons/dark_carnival"
    shutil.copytree(src / "scripts/npc", G / "npc", dirs_exist_ok=True)
    shutil.copy(src / "resource/addon_english.txt", G / "addon_english.txt")
    shutil.copy(DOTA / "dota/steam.inf", G / "steam.inf")
    import vpk
    pak = str(DOTA / "dota/pak01_dir.vpk"); e = vpk.index(pak)
    for f in ("dark_carnival_game_mode_english", "abilities_english"):
        (G / f"{f}.txt").write_bytes(vpk.get(pak, e, f"resource/localization/{f}.txt"))

top = lambda d: next(iter(d.values())) if len(d) == 1 else d
K = lambda n: top(kv.load(G / "npc" / f"{n}.txt"))
tok = {}
for f in ("abilities_english.txt", "dark_carnival_game_mode_english.txt", "addon_english.txt"):  # later wins
    if (G / f).exists():
        tok.update(top(kv.load(G / f)).get("Tokens", {}))
tokl = {k.lower(): v for k, v in tok.items()}
inf = dict(l.split("=", 1) for l in (G / "steam.inf").read_text().splitlines() if "=" in l)


def flat(av):
    """AbilityValues -> {key: 'v'} (nested {'value': x} flattened; per-ability affix blocks kept as a.b)."""
    out = {}
    for k, v in (av if isinstance(av, dict) else {}).items():
        if isinstance(v, dict):
            if "value" in v:
                out[k] = v["value"]
            else:
                for k2, v2 in v.items():
                    out[f"{k}.{k2}"] = v2["value"] if isinstance(v2, dict) and "value" in v2 else v2
        else:
            out[k] = v
    return {k: str(v).strip() for k, v in out.items() if not isinstance(v, dict)}


def text(key, vals):
    for t in (f"DOTA_Tooltip_Ability_{key}", f"DOTA_Tooltip_ability_{key}"):
        name = tokl.get(t.lower())
        if name is not None:
            desc = tokl.get((t + "_Description").lower(), "")
            desc = re.sub(r"%(\w+)%", lambda m: vals.get(m.group(1), m.group(0)).split(" ")[-1], desc)
            desc = re.sub(r"<[^>]+>", " ", desc.replace("%%", "%")).replace("  ", " ").strip()
            return name, desc
    return key, ""


def changes(old, new):
    out = []
    for k in sorted(set(old) | set(new)):
        o, n = old.get(k), new.get(k)
        if o != n and k not in ("AbilityTextureName",):
            out.append(f"{k} {o if o is not None else '∅'} → {n if n is not None else '∅'}")
    return out


md = [f"# Game update — client {inf.get('ClientVersion')} ({inf.get('VersionDate')}) vs pre-update datamine", "",
      "Generated from the installed game files. Where this disagrees with other references, THIS is newer.", ""]

# Valve's in-game "Recent Changes" panel
notes = sorted(((k, v) for k, v in tok.items() if k.startswith("DarkCarnival_HeroSelect_RecentChanges_Notes_")),
               key=lambda kv_: [-1 if x == "Header" else int(x) for x in kv_[0].split("_Notes_")[1].split("_")])
if notes:
    md.append("## Valve patch notes (in-game Recent Changes)")
    md += [f"### {v}" if k.endswith("Header") else f"- {v}" for k, v in notes]
    md.append("")

# heroes
herolist = [h.replace("npc_dota_hero_", "") for h in K("herolist")]
base_heroes = {h["short_name"]: h for h in json.loads((B / "heroes.json").read_text())}
new_heroes = [h for h in herolist if h not in base_heroes]
md += ["## Roster", f"{len(herolist)} heroes. New: {', '.join(new_heroes) or 'none'}.", ""]

ab_over = K("npc_abilities_override")
affixes = K("npc_items_affixes")
for h in new_heroes:
    md += [f"## New hero: {h}", "Midway ability changes (vs normal Dota):"]
    for aid, a in ab_over.items():
        if isinstance(a, dict) and aid.startswith(h + "_"):
            vals = flat(a.get("AbilityValues"))
            name, desc = text(aid, vals)
            md.append(f"- **{name}** ({aid}): {desc}")
            if vals:
                md.append("  - Values: " + "; ".join(f"{k} {v}" for k, v in vals.items()))
    md.append("Skill augments:")
    for fid, f in affixes.items():
        if h + "_" in fid:
            vals = flat(f.get("AbilityValues"))
            md.append(f"- {fid.replace('item_dark_carnival_affix_', '')}: " + "; ".join(f"{k} {v}" for k, v in vals.items()))
    md.append("")

# souvenirs
relics = {k: v for k, v in K("npc_items_relics").items() if isinstance(v, dict)}
base_rel = {s["id"]: s for s in json.loads((B / "souvenirs.json").read_text())}
new_r = [r for r in relics if r not in base_rel]
gone_r = [r for r in base_rel if r not in relics]
md += [f"## Souvenirs: {len(relics)} (was {len(base_rel)})", "### New"]
for r in new_r:
    vals = flat(relics[r].get("AbilityValues"))
    name, desc = text(r, vals)
    md.append(f"- **{name}** ({r.replace('item_dark_carnival_relic_', '')}): {desc}")
md += ["### Removed"] + [f"- {base_rel[r]['name_en']}" for r in gone_r] or ["- none"]
md.append("### Value changes")
nchg = 0
for r, v in relics.items():
    if r in base_rel:
        ch = changes({k: str(x).strip() if not isinstance(x, dict) else str(x.get("value")) for k, x in (base_rel[r].get("values") or {}).items()},
                     flat(v.get("AbilityValues")))
        if ch:
            nchg += 1
            md.append(f"- **{base_rel[r]['name_en']}**: " + "; ".join(ch))
if not nchg:
    md.append("- none")
md.append("")

# augments (hero skill + general)
base_aff = {a["id"]: a for a in json.loads((B / "affixes.json").read_text())}
allaff = {**affixes, **K("npc_items_souvenir_affixes"), **K("npc_items_affixes_event_npcs")}
allaff = {k: v for k, v in allaff.items() if isinstance(v, dict) and k.startswith("item_dark_carnival_affix")}
new_a = [a for a in allaff if a not in base_aff and not any(h + "_" in a for h in new_heroes)]
md += [f"## Augments: {len(allaff)} in these files", "### New (excluding new heroes)"]
md += [f"- {a.replace('item_dark_carnival_affix_', '')}: " + "; ".join(f"{k} {v}" for k, v in flat(allaff[a].get('AbilityValues')).items()) for a in new_a] or ["- none"]
md.append("### Value changes")
nchg = 0
for a, v in allaff.items():
    if a in base_aff and base_aff[a].get("stats"):
        old = {f"{s['target']}.{s['stat_key']}" if s.get("target") else s["stat_key"]: str(s.get("raw_value")).strip() for s in base_aff[a]["stats"]}
        new = flat(v.get("AbilityValues"))
        common = {k: new[k] for k in new if k in old or k.split(".")[-1] in {o.split(".")[-1] for o in old}}
        ch = [c for c in changes({k.split(".")[-1]: x for k, x in old.items()}, {k.split(".")[-1]: x for k, x in common.items()}) if "∅" not in c]
        if ch:
            nchg += 1
            md.append(f"- {a.replace('item_dark_carnival_affix_', '')}: " + "; ".join(ch))
if not nchg:
    md.append("- none")
md.append("")

# antiques / shop items
items = {k: v for k, v in K("npc_items_custom").items() if isinstance(v, dict) and not k.startswith("item_recipe")}
base_items = {i["id"] for i in json.loads((B / "items.json").read_text())}
md.append("## New shop items / antiques")
for i in items:
    if i not in base_items and "affix" not in i and text(i, {})[1]:
        vals = flat(items[i].get("AbilityValues"))
        name, desc = text(i, vals)
        md.append(f"- **{name}** ({i}, cost {items[i].get('ItemCost', '?')}): {desc}")
md.append("")

# existing heroes' Midway ability values
md.append("## Ability value changes, existing heroes")
nchg = 0
base_ab = {ab["id"]: ab for h in base_heroes.values() for ab in h.get("abilities", [])}
for aid, a in ab_over.items():
    if not isinstance(a, dict):
        continue
    bid = aid[:-3] if aid.endswith("_dc") else aid
    old = base_ab.get(aid) or base_ab.get(bid)
    if old and old.get("values") is not None:
        ch = [c for c in changes({k: str(x.get("value") if isinstance(x, dict) else x).strip() for k, x in old["values"].items()}, flat(a.get("AbilityValues"))) if "∅" not in c]
        if ch:
            nchg += 1
            md.append(f"- **{aid}**: " + "; ".join(ch[:12]))
if not nchg:
    md.append("- none (or baseline lacks values)")
md.append("")

# Cogliacci
units = K("npc_units_custom")
c = units.get("npc_dota_boss_cogliacci", {})
md += ["## Cogliacci (true form data)",
       f"HP {c.get('StatusHealth')} · armor {c.get('ArmorPhysical')} · magic resist {c.get('MagicalResistance')} · MS {c.get('MovementSpeed')}"]
for aid, a in K("npc_abilities_cogliacci_boss").items():
    if isinstance(a, dict):
        vals = flat(a.get("AbilityValues"))
        name, desc = text(aid, vals)
        md.append(f"- **{name}** ({aid}): {desc[:300]}" + (f" | {'; '.join(f'{k} {v}' for k, v in list(vals.items())[:10])}" if vals else ""))
summons = [u for u in units if "cogliacci" in u and u != "npc_dota_boss_cogliacci"]
md.append(f"Summons/props: {', '.join(summons)}")

OUT.write_text("\n".join(md) + "\n")
print("ok", OUT, len("\n".join(md)))
