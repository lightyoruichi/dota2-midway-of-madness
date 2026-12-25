#!/usr/bin/env python3
"""Diff the installed game's Midway text data (data/game, copied from dota_addons/dark_carnival)
against the pre-update datamine (data/baseline, midwaywiki JSON) -> skill/references/game-update.md

  python3 scripts/gamediff.py            # uses data/game as already copied
  python3 scripts/gamediff.py --copy     # re-copy from the local Dota 2 install first

ponytail: text KV only. Souvenir pools / difficulty / encounters live in compiled .vdata_c and are not decoded.
"""
import difflib, json, re, shutil, sys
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
            desc = re.sub(r"<[^>]+>", " ", desc.replace("%%", "%").replace("\\n", " ")).replace("  ", " ").strip()
            return name, desc
    return key, ""


def norm(t):
    return re.sub(r"[^a-z ]", " ", re.sub(r"<[^>]+>|%\w+%|[\d.]+", "", (t or "").lower())).split()


def textchg(old, new):
    """New sentences only (behavior changes), or None if text is ~unchanged."""
    if difflib.SequenceMatcher(None, norm(old), norm(new)).ratio() >= 0.93:
        return None
    os_ = {" ".join(norm(x)) for x in re.split(r"(?<=[.!])\s+", re.sub(r"<[^>]+>", " ", old or ""))}
    added = [x.strip() for x in re.split(r"(?<=[.!])\s+", new) if x.strip() and " ".join(norm(x)) not in os_]
    return " ".join(added) or new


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
from collections import defaultdict
per = defaultdict(list)  # hero short_name -> change lines for heroes/<slug>.md
hero_notes = defaultdict(list)  # hero short_name -> Valve note lines

# heroes
herolist = [h.replace("npc_dota_hero_", "") for h in K("herolist")]
base_heroes = {h["short_name"]: h for h in json.loads((B / "heroes.json").read_text())}
hero_by_name = {**{h.replace("_", " "): h for h in herolist}, **{h["name_en"].lower(): hn for hn, h in base_heroes.items()}}


def note_hero(v):
    """'Axe: …' or 'Heavy Dice (Spirit Breaker): …' -> hero short_name, else None (general note)."""
    m = re.match(r"(?:[^:]*\(([^()]+)\)|([^:(]+)):", v)
    return hero_by_name.get((m.group(1) or m.group(2)).strip().lower()) if m else None


assert note_hero("Heavy Dice (Spirit Breaker): x") == "spirit_breaker" and note_hero("Axe: x") == "axe" and note_hero("Slom Whistle: x") is None
if notes:
    md += ["## Valve patch notes (in-game Recent Changes)", "General notes only; hero notes are in each hero's file."]
    date = ""
    for k, v in notes:
        if k.endswith("Header"):
            date = v
            md.append(f"### {v}")
        elif note_hero(v):
            hero_notes[note_hero(v)].append((date, v))
        else:
            md.append(f"- {v}")
    md.append("")


def notes_for(hn, body):
    """This hero's Valve notes, minus ability-augment notes whose new values body already lists.
    ponytail: matches values, not the ability name (Valve's names differ from the file ids)."""
    out, body = [], re.sub(r"[^;:\n]*→", "", body)  # drop old sides
    for date, v in hero_notes[hn]:
        m = re.search(r" to (-?[\d.]+(?:/-?[\d.]+){2,})%?$", v)
        if "(" in v.split(":")[0] or not (m and m.group(1).replace("/", " ") in body):
            out.append(f"- [{date.split(',')[0]}] {v}")
    return out

pool_of = defaultdict(set)  # souvenir id -> hero short_names
for hn, h in base_heroes.items():
    for r in h["pools"].get("souvenirs", []) + h["pools"].get("flex_souvenirs", []):
        pool_of[r].add(hn)
new_heroes = [h for h in herolist if h not in base_heroes]
md += ["## Roster", f"{len(herolist)} heroes. New: {', '.join(new_heroes) or 'none'} (abilities, souvenirs and augments in their hero files).", ""]

ab_over = K("npc_abilities_override")
affixes = K("npc_items_affixes")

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
            line = f"**{base_rel[r]['name_en']}**: " + "; ".join(ch)
            md.append("- " + line)
            for hn in pool_of[r]:
                per[hn].append("Souvenir " + line)
if not nchg:
    md.append("- none")
md.append("### Behavior/text changes (new or changed sentences)")
for r, v in relics.items():
    if r in base_rel:
        nm, d = text(r, flat(v.get("AbilityValues")))
        t = textchg(base_rel[r].get("description_en"), d)
        if t:
            md.append(f"- **{nm}**: {t}")
            for hn in pool_of[r]:
                per[hn].append(f"Souvenir **{nm}** now: {t}")
md.append("")

# augments (hero skill + general)
base_aff = {a["id"]: a for a in json.loads((B / "affixes.json").read_text())}
allaff = {**affixes, **K("npc_items_souvenir_affixes"), **K("npc_items_affixes_event_npcs")}
allaff = {k: v for k, v in allaff.items() if isinstance(v, dict) and k.startswith("item_dark_carnival_affix")}


def owners(a):
    """(relic id or None, heroes that can use this augment)."""
    rel = next((r for r in pool_of if a.startswith(r.replace("item_dark_carnival_relic_", "item_dark_carnival_affix_relic_") + "_")), None)
    return rel, (pool_of[rel] if rel else [hn for hn in base_heroes if f"affix_{hn}_" in a])


hero_changed = defaultdict(list)  # hero short_name -> ability-augment lines, for "New since"


def add_aug(a, line, tag=""):
    rel, hns = owners(a)
    if rel or not hns:
        md.append("- " + line)
    for hn in hns:
        per[hn].append(("Souvenir augment " if rel else "Augment ") + tag + line)
        if not rel:
            hero_changed[hn].append(per[hn][-1])


new_a = [a for a in allaff if a not in base_aff and not any(h + "_" in a for h in new_heroes)]
md += [f"## Augments: {len(allaff)} in these files", "Hero ability augments: see each hero's file.", "### New (excluding new heroes)"]
for a in new_a:
    add_aug(a, f"{a.replace('item_dark_carnival_affix_', '')}: " + "; ".join(f"{k} {v}" for k, v in flat(allaff[a].get("AbilityValues")).items()), "NEW ")
md.append("### Removed")
gone_a = [a for a in base_aff if a not in allaff]
for a in gone_a:
    add_aug(a, f"{a.replace('item_dark_carnival_affix_', '')} (no longer drops)", "REMOVED ")
if not gone_a:
    md.append("- none")
md.append("### Value changes")
nchg = 0
for a, v in allaff.items():
    if a in base_aff and base_aff[a].get("stats"):
        old = {f"{s['target']}.{s['stat_key']}" if s.get("target") else s["stat_key"]: str(s.get("raw_value")).strip() for s in base_aff[a]["stats"]}
        new = flat(v.get("AbilityValues"))
        last = lambda d: {k.split(".")[-1]: x for k, x in d.items()}
        ch = [re.sub(r"^(\S+) ∅ → (.*)", r"NEW stat \1 \2", re.sub(r"^(\S+) (.*) → ∅$", r"REMOVED stat \1 (was \2)", c)) for c in changes(last(old), last(new))]
        if ch:
            nchg += 1
            add_aug(a, f"{a.replace('item_dark_carnival_affix_', '')}: " + "; ".join(ch))
if not nchg:
    md.append("- none")
md.append("")

# antiques / shop items
items = {k: v for k, v in K("npc_items_custom").items() if isinstance(v, dict) and not k.startswith("item_recipe")}
base_items = {i["id"] for i in json.loads((B / "items.json").read_text())}
base_iv = {i["id"]: i for i in json.loads((B / "items.json").read_text())}
allitems = {k: v for k, v in K("npc_items_custom").items() if isinstance(v, dict)}
recipe = {v.get("ItemResult"): (v.get("ItemRequirements") or {}).get("01", "") for v in allitems.values() if v.get("ItemResult")}
iname = lambda i: text(i, {})[0] if text(i, {})[0] != i else (base_iv.get(i, {}).get("name_en") or i.replace("item_dc_", "").replace("item_", ""))
abname = {hn: [a["name_en"] for a in h["abilities"] if a.get("name_en") and not a.get("is_talent")] for hn, h in base_heroes.items()}
md += ["## New shop items / antiques", "Not in any pre-patch data. Shop pool unknown (compiled data): treat as possible, confirm in game."]
for i in items:
    if i not in base_items and "affix" not in i and text(i, {})[1]:
        vals = flat(items[i].get("AbilityValues"))
        name, desc = text(i, vals)
        rec = " + ".join(iname(c) for c in recipe.get(i, "").split(";") if c)
        line = f"**{name}** (cost {items[i].get('ItemCost', '?')}{'; = ' + rec if rec else ''}): {desc.replace(chr(92) + 'n', ' ')}"
        md.append("- " + line)
        for hn, names in abname.items():
            if any(n in desc for n in names if len(n) > 4):
                per[hn].append("New item " + line)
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
            for hn in base_heroes:
                if aid.startswith(hn + "_"):
                    per[hn].append(f"Ability **{aid}**: " + "; ".join(ch[:12]))
if not nchg:
    md.append("- none (or baseline lacks values)")
md.append("### Ability text changes (new or changed sentences)")
for aid, a in ab_over.items():
    if isinstance(a, dict) and not aid.startswith("item_"):
        old = base_ab.get(aid) or base_ab.get(aid[:-3] if aid.endswith("_dc") else aid)
        if old and old.get("description_en"):
            nm, d = text(aid, flat(a.get("AbilityValues")))
            t = textchg(old["description_en"], d) if d else None
            if t:
                md.append(f"- **{nm}** ({aid}): {t}")
                for hn in base_heroes:
                    if aid.startswith(hn + "_"):
                        per[hn].append(f"Ability **{nm}** now: {t}")
md.append("")

# item value changes (Midway overrides of normal items + Midway-only items)
md.append("## Item value changes")
nchg = 0
for i, v in {**{k: v for k, v in ab_over.items() if k.startswith("item_")}, **items}.items():
    if isinstance(v, dict) and i in base_iv and base_iv[i].get("values"):
        old = {k: str(x.get("value") if isinstance(x, dict) else x).strip() for k, x in base_iv[i]["values"].items()}
        ch = [c for c in changes(old, flat(v.get("AbilityValues"))) if "∅" not in c]
        if v.get("ItemCost") and base_iv[i].get("cost") and str(base_iv[i]["cost"]) != v["ItemCost"]:
            ch.insert(0, f"cost {base_iv[i]['cost']} → {v['ItemCost']}")
        if ch:
            nchg += 1
            md.append(f"- **{base_iv[i].get('name_en') or i}**: " + "; ".join(ch[:10]))
    if isinstance(v, dict) and i in base_iv and base_iv[i].get("description_en"):
        nm, d = text(i, flat(v.get("AbilityValues")))
        t = textchg(base_iv[i]["description_en"], d) if d else None
        if t:
            nchg += 1
            md.append(f"- **{nm}** text now: {t}")
if not nchg:
    md.append("- none")
md.append("")

# bosses
units = K("npc_units_custom")
md.append("## Boss stat changes (base, before difficulty scaling)")
for b in json.loads((B / "run_data.json").read_text())["bosses"]:
    u, st = units.get(b["unit_id"], {}), b.get("stats") or {}
    new = {"hp": u.get("StatusHealth"), "armor": u.get("ArmorPhysical"), "magic_resist": u.get("MagicalResistance"), "move_speed": u.get("MovementSpeed")}
    ch = [f"{k} {st.get(k)} → {n}" for k, n in new.items() if n is not None and st.get(k) is not None and str(st.get(k)) != str(n).split(".")[0]]
    gain, hp = next((x["HPGain"] for x in u.values() if isinstance(x, dict) and "HPGain" in x), u.get("HPGain")), u.get("StatusHealth")
    md.append(f"- **{b['name_en']}**: " + ("; ".join(ch) if ch else "no base change")
              + (f"; +{gain} HP per difficulty step ({100 * float(gain) / float(hp):.0f}%)" if gain and hp and float(gain) else ""))
bab = {}
for f in ("npc_abilities_pugna_boss", "npc_abilities_morphling_boss", "npc_abilities_axe_automaton", "npc_abilities_cogliacci_boss", "npc_abilities_event_rounds", "npc_abilities_custom"):
    if (G / "npc" / f"{f}.txt").exists():
        bab.update({k: v for k, v in K(f).items() if isinstance(v, dict)})
md.append("### Boss ability value changes")
nb = 0
for b in json.loads((B / "run_data.json").read_text())["bosses"]:
    for a in b.get("abilities", []):
        new = flat((bab.get(a["id"]) or {}).get("AbilityValues"))
        for stt in a.get("stats") or []:
            o = re.sub(r"\s*/\s*", " ", str(stt.get("value"))).replace("%", "").strip()
            n = new.get(stt.get("key"))
            if n is not None and o.replace(".0", "") != n.strip().replace(".0", ""):
                nb += 1
                md.append(f"- **{b['name_en']}** {a['name_en']}: {stt['key']} {o} → {n}")
if not nb:
    md.append("- none")
md.append("")

# difficulty rules (in-game text)
md.append("## Difficulties (in-game text)")
for n in range(5):
    md.append(f"- {n + 1} {tok.get(f'DOTA_DarkCarnivalGameMode_AscensionName_{n}')}: {tok.get(f'DOTA_DarkCarnivalGameMode_AscensionModifier_{n}')}")
md.append(f"- 6+ Insanity: {tok.get('DOTA_DarkCarnivalGameMode_AscensionModifier_Infinite')} {tok.get('DOTA_DarkCarnivalGameMode_Ascension_Infinite_PartyDifficulty_Tooltip')}")
md.append("Each difficulty's modifier carries over to the next ones. " + re.sub(r"<[^>]+>|\{[^}]+\}", "X", tok.get("DOTA_DarkCarnivalBlessings_CurrencyPostgame_Tooltip_Footer", "")))
md.append("")

# Cogliacci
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

# What changed since the previous generated file: silent hotfixes ship without patch notes.
NEW = "## New since client "
old = OUT.read_text() if OUT.exists() else ""
oldver = re.search(r"client (\d+)", old.split("\n", 1)[0])
if oldver and oldver.group(1) != inf.get("ClientVersion"):
    old = re.sub(rf"(?ms)^{re.escape(NEW)}.*?(?=^## )", "", old)  # its own ‹was› lines are not data
    vn = {f"- {v}" for _, v in notes}
    seen, fresh, parent = set(old.splitlines()) | vn, [], None
    for l in md:
        if l.startswith("- "): parent = l
        if l.strip().startswith("- ") and l not in seen:
            if l.startswith("  ") and parent and parent not in fresh: fresh.append(parent)
            prev = next((o for o in old.splitlines() if ":" in l and o.startswith(l.split(":", 1)[0] + ":") and ("→" in o) == ("→" in l)), None)
            fresh.append(l + (f"  ‹was in {oldver.group(1)}: {prev.split(':', 1)[1].strip()}›" if prev and l.startswith("- ") and len(prev) < 300 else ""))
    for hn, ls in hero_changed.items():
        f = OUT.parent / "heroes" / f"{base_heroes[hn]['name_en'].lower().replace(' ', '-')}.md"
        was = f.read_text() if f.exists() else ""
        names = [re.sub(r"^Augment (?:NEW |REMOVED )?", "", l).split(":")[0].split(" (")[0].replace(hn + "_", "", 1) for l in ls if f"- {l}\n" not in was]
        if names:
            fresh.append(f"- {base_heroes[hn]['name_en']} ability augments (values in the hero file): " + ", ".join(names))
    latest = [f"{NEW}{oldver.group(1)} (read from the game files; Valve's own notes are in the next section. → arrows compare to the pre-Dec 10 datamine; ‹was› gives the previous client's line)"] + (fresh or ["- none"]) + [""]
else:  # same client as last run: keep that section
    m = re.search(rf"^{re.escape(NEW)}.*?\n\n", old, re.S | re.M)
    latest = m.group(0).rstrip("\n").split("\n") + [""] if m else []
md[4:4] = latest
OUT.write_text("\n".join(md) + "\n")

# per-hero blocks + files for new heroes
HD = OUT.parent / "heroes"
MARK = "\n## Patch changes since Dec 10 (game files)"
slug = lambda hn: base_heroes[hn]["name_en"].lower().replace(" ", "-") if hn in base_heroes else hn
for hn in base_heroes:
    f = HD / f"{slug(hn)}.md"
    if f.exists():
        body = f.read_text().split(MARK)[0].rstrip("\n")
        lines = per[hn] or ["No value changes found for this hero's abilities, souvenirs or augments."]
        lines = ["- " + l for l in lines]
        lines += notes_for(hn, "\n".join(lines))
        f.write_text(body + "\n" + MARK + f"\nCurrent as of client {inf.get('ClientVersion')} ({inf.get('VersionDate')}). Overrides values above. [Dated] lines are Valve's notes. Win data in winning-builds.md is pre-patch.\n" + "\n".join(lines) + "\n")

DOTA_PAK = DOTA / "dota/pak01_dir.vpk"
NAMES = {"bex": "Bex & Bogg"}
index = (OUT.parent / "heroes.md").read_text()
for hn in new_heroes:
    name = NAMES.get(hn, hn.replace("_", " ").title())
    hslug = name.lower().replace(" & ", "-and-").replace(" ", "-")
    hd = (G / f"npc_dota_hero_{hn}.txt")
    if DOTA_PAK.exists():
        import vpk
        e = vpk.index(str(DOTA_PAK)); hd.write_bytes(vpk.get(str(DOTA_PAK), e, f"scripts/npc/heroes/npc_dota_hero_{hn}.txt"))
    base = top(kv.load(hd)) if hd.exists() else {}
    hero = base.get(f"npc_dota_hero_{hn}", base)
    abil = {k: v for k, v in hero.get("AbilityDefinitions", {}).items() if isinstance(v, dict)} if isinstance(hero, dict) else {}
    st = {k: hero.get(k) for k in ("AttributePrimary", "AttributeBaseStrength", "AttributeStrengthGain", "AttributeBaseAgility", "AttributeAgilityGain",
                                   "AttributeBaseIntelligence", "AttributeIntelligenceGain", "ArmorPhysical", "AttackCapabilities", "AttackRange", "MovementSpeed")} if isinstance(hero, dict) else {}
    out = [f"# {name} (new Dec 10 2026)", "", "No fan-site guide or win data yet. Pool/item lists unknown (compiled data). Advice = analysis from game files.", "",
           "## Base stats", " · ".join(f"{k.replace('Attribute', '')} {v}" for k, v in st.items() if v), "", "## Abilities (Midway values override base)"]
    for aid in dict.fromkeys(list(abil) + [k for k in ab_over if isinstance(ab_over[k], dict) and k.startswith(hn + "_")]):
        vals = {**flat(abil.get(aid, {}).get("AbilityValues")), **flat(ab_over.get(aid, {}).get("AbilityValues") if isinstance(ab_over.get(aid), dict) else {})}
        for k in ("AbilityCooldown", "AbilityManaCost"):
            if k not in vals and abil.get(aid, {}).get(k):
                vals[k] = abil[aid][k]
        nm, desc = text(aid, vals)
        if (nm == aid and not vals) or aid.startswith("special_bonus"):
            continue
        out.append(f"- **{nm}** ({aid}){' [Midway-changed]' if aid in ab_over else ''}: {desc}")
        if vals:
            out.append("  - " + "; ".join(f"{k} {v}" for k, v in vals.items() if not k.startswith(("special_bonus", "is_", "Ability")) or k in ("AbilityCooldown", "AbilityManaCost")))
    names = [text(a, {})[0] for a in list(abil) + [k for k in ab_over if k.startswith(hn + "_")]] + [name.split(" ")[0]]
    names = [n for n in names if not n.startswith(hn)]
    out += ["", "## Souvenirs (exclusive)"]
    for r in new_r:
        nm, desc = text(r, flat(relics[r].get("AbilityValues")))
        if any(n and n in desc for n in names):
            aug = [a for a in allaff if a.startswith(r.replace("relic_", "affix_relic_") + "_")]
            out.append(f"- **{nm}**: {desc}" + (f" Augments: {', '.join(a.split(r.split('relic_')[1] + '_')[-1] for a in aug)}" if aug else ""))
    out += ["", "## Skill augments (Common/Uncommon/Rare/Legendary)"]
    for fid, fv in affixes.items():
        if f"affix_{hn}_" in fid:
            out.append(f"- {fid.split(f'affix_{hn}_')[1]}: " + "; ".join(f"{k.split('.')[-1]} {v}" for k, v in flat(fv.get("AbilityValues")).items()))
    vnotes = notes_for(hn, "\n".join(out))
    out += (["", "## Valve patch notes (values above are already current)"] + vnotes) if vnotes else []
    (HD / f"{hslug}.md").write_text("\n".join(out) + "\n")
    if f"heroes/{hslug}.md" not in index:
        ROLE = {"dawnbreaker": "Melee frontline + sustain (analysis)", "bex": "Ranged control + wave clear (analysis)"}
        attr = {"DOTA_ATTRIBUTE_STRENGTH": "str", "DOTA_ATTRIBUTE_AGILITY": "agi", "DOTA_ATTRIBUTE_INTELLECT": "int", "DOTA_ATTRIBUTE_ALL": "universal"}.get(st.get("AttributePrimary"), "?")
        index += f"| [{name}](heroes/{hslug}.md) | {attr} | {ROLE.get(hn, 'new Dec 10')} | unlockable (Dec 10) | — |\n"
(OUT.parent / "heroes.md").write_text(index.replace("# Heroes (29)", f"# Heroes ({len(herolist)})"))
print("ok", OUT, len("\n".join(md)))

# Dec 10 blocks for the generated boss/item references
def section(title):
    m = re.search(r"^## " + re.escape(title) + r".*?(?=^## |\Z)", "\n".join(md), re.S | re.M)
    return m.group(0).strip() if m else ""
for fn, secs in (("bosses.md", ["Boss stat changes", "Cogliacci (true form data)", "Difficulties (in-game text)"]),
                 ("items.md", ["Item value changes", "New shop items / antiques"])):
    f = OUT.parent / fn
    if f.exists():
        body = f.read_text().split(MARK)[0].rstrip("\n")
        f.write_text(body + "\n" + MARK + "\nOverrides everything above.\n\n" + "\n\n".join(section(t).replace("## ", "### ", 1) for t in secs) + "\n")
