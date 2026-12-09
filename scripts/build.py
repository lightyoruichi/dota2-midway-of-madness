#!/usr/bin/env python3
"""Turn data/raw/*.json (midwaymadness.org feeds, patch 7.42a) into skill reference markdown.
Re-run after refreshing data/raw:  python3 scripts/build.py
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW, PAGES = ROOT / "data/raw", ROOT / "data/pages"
OUT = ROOT / "skill/references"
(OUT / "heroes").mkdir(parents=True, exist_ok=True)


def L(name):
    return json.loads((RAW / f"{name}.json").read_text())


heroes = L("heroes-detail-7004")["heroes"]
souv = {s["id"]: s for s in L("souvenirs-7004")["items"]}
souv_aug = L("souvenir-augments-7004")["byId"]
augs = L("augments-v01-7004")["items"]
dossier = L("hero-dossier-7004-p1")
meta_items = L("hero-dossier-meta-7004")["items"]
combat = {**L("hero-combat-7004-p1"), **L("hero-combat-7004-p2"), **L("hero-combat-7004-p3")}
antiques = L("antiques-7004")["items"]
finals = L("dota-final-items-7004")["items"]
mats = {m[0]: m for m in L("antiques-materials-7004")["mats"]}
up = L("upgrades-7004")

item_name = lambda i: (meta_items.get(i) or [i])[0]
def mat_name(x):
    if isinstance(x, dict):
        return f"{x['name']} ({x['cost']})"
    return f"{mats[x][1]} ({mats[x][4]})" if x in mats else x


# site labels tiers common/rare/epic/legendary; the game calls them Common/Uncommon/Rare/Legendary
RARITY = {"common": "Common", "rare": "Uncommon", "epic": "Rare", "legendary": "Legendary"}
rar = lambda a: RARITY.get(a.get("rarityTier", ""), a.get("rarityTier", ""))


def fmt_recipes(recs):
    out = []
    for r in recs or []:
        ing = " + ".join(mat_name(x) for x in r.get("ingredients", []))
        scroll = r.get("recipeCost") or 0
        out.append(f"{ing}" + (f" + scroll {scroll}" if scroll else "") + f" = {r.get('totalCost')}g")
    return "; ".join(out)


def souv_line(sid, exclusive=False):
    s = souv.get(sid)
    if not s:
        return f"- {sid}"
    cd = f" (CD {s['cooldown']}s)" if s.get("cooldown") else ""
    tag = "/".join(s.get("tags", []))
    aug = "; ".join(souv_aug[a]["effect"] for a in s.get("augmentIds", []) if a in souv_aug)
    return f"- **{s['name']}**{cd} [{tag}]: {s['description']}" + (f" _Aug: {aug}_" if aug else "")


def guide_section(slug):
    p = PAGES / f"{slug}.txt"
    if not p.exists():
        return ""
    t = p.read_text()
    m = re.search(r"Practical Run Build Guide(.*?)Questions & Mechanics", t, re.S)
    play = re.search(r"Playing [^\n]+\n(.*?)\n", t)
    g = (m.group(1) if m else "")
    g = re.sub(r"\n ?(Compare [^\n]*|Buy order|Direct components|Scroll \(gold\)|Total \(gold\))\s*(?=\n)", "", g)
    g = "\n".join(l.strip() for l in g.splitlines() if l.strip())
    return (f"**Tip:** {play.group(1).strip()}\n\n" if play else "") + g


# ---------- heroes ----------
index = ["| Hero | Attr | Role | Unlock | Paths |", "|---|---|---|---|---|"]
for h in heroes:
    hid, slug = h["id"], h["slug"]
    d = dossier.get(hid, {})
    st = d.get("stats", {})
    index.append(f"| [{h['name']}](heroes/{slug}.md) | {h['primaryAttr']} | {h['roleTag']} | {h['unlockLabel']} | {' > '.join(h['recommendedPaths'])} |")
    md = [f"# {h['name']} — Midway of Madness", "",
          f"{h['primaryAttr']} · {h['roleTag']} · Unlock: {h['unlockLabel']} · Strange Exchange path: {' > '.join(h['recommendedPaths'])}",
          "", h["blurb"], ""]
    if st:
        a = st.get("attributes", [])
        md += ["## Base stats",
               f"HP {st.get('health')} · Mana {st.get('mana')} · Armor {round(st.get('armor', 0), 1)} · Dmg {st.get('damage')} · "
               f"{'Melee' if st.get('melee') else 'Ranged'} {st.get('range')} · MS {st.get('speed')} · BAT {st.get('attackTime')}"
               + (f" · STR/AGI/INT {a[0][0]}+{a[0][1]} / {a[1][0]}+{a[1][1]} / {a[2][0]}+{a[2][1]}" if len(a) == 3 else ""), ""]
    md += ["## Abilities (Midway variants)"]
    for ab in h["abilities"]:
        md.append(f"- **{ab['slot']} {ab['name']}**: {ab['description']}")
        if ab.get("modeNotes"):
            md.append(f"  - Midway: {ab['modeNotes']}")
        c = combat.get(ab["id"])
        if c:
            vals = []
            for p in c.get("p", []):
                v = "/".join(str(x) for x in p[4])
                vals.append(f"{p[1]} {v}{p[3]}")
            md.append(f"  - Values: {'; '.join(vals)}")
    excl = [s for s in h["mainSouvenirIds"] if souv.get(s, {}).get("poolType") == "hero_exclusive"]
    md += ["", "## Exclusive souvenirs"] + [souv_line(s) for s in excl]
    md += ["", "## Main pool (shared)"] + [souv_line(s) for s in h["mainSouvenirIds"] if s not in excl]
    md += ["", "## Flex pool"] + [souv_line(s) for s in h["flexSouvenirIds"]]
    if d.get("antiques"):
        md += ["", "## Antiques available", ", ".join(item_name(i) for i in d["antiques"])]
    if d.get("equipment"):
        md += ["", "## Dota final items available", ", ".join(item_name(i) for i in d["equipment"])]
    sk = [a for a in augs if a.get("heroId") == hid and a["category"] == "hero_skill"]
    if sk:
        md += ["", "## Skill augments (values by rarity Common/Uncommon/Rare/Legendary; tag = highest tier it rolls at)"]
        md += [f"- {a['name']} ({rar(a)}): {a['description']}" for a in sk]
    g = guide_section(slug)
    if g:
        md += ["", "## Site build guide (midwaymadness.org)", g]
    (OUT / "heroes" / f"{slug}.md").write_text("\n".join(md) + "\n")

(OUT / "heroes.md").write_text("# Heroes (29)\n\nOne file per hero in heroes/. Starters are free; others 100 Cogs.\n\n" + "\n".join(index) + "\n")

# ---------- souvenirs ----------
md = ["# Souvenirs (176)", "", "Neutral-slot, permanent for the run. Exclusive = one hero; shared = several. Aug = souvenir augment rolls.", ""]
for pool, title in [("hero_exclusive", "Exclusive"), (None, "Shared")]:
    md.append(f"## {title}")
    for s in sorted(souv.values(), key=lambda s: s["name"]):
        if (s.get("poolType") == "hero_exclusive") != (pool == "hero_exclusive"):
            continue
        who = s.get("onlyHero") or ", ".join(s.get("mainHeroes", []))
        flex = ", ".join(s.get("flexHeroes", []))
        md.append(souv_line(s["id"]) + f" — main: {who}" + (f"; flex: {flex}" if flex else ""))
    md.append("")
(OUT / "souvenirs.md").write_text("\n".join(md))

# ---------- antiques + final items ----------
md = ["# Antiques (27) — mode-exclusive recipe items", ""]
for a in sorted(antiques, key=lambda a: a["name"]):
    eff = " | ".join(f"{e['name']} ({e['type']}{', CD ' + str(e['cooldown']) + 's' if e.get('cooldown') else ''}): {e['description']}".replace("\n", " ") for e in a.get("effects", []))
    pools = "all heroes" if a.get("heroPoolScope") != "specific" else ", ".join(a.get("heroPoolLabels", {}).values())
    md += [f"## {a['name']} — {a.get('itemCost')}g · {a.get('category')} · {a.get('augmentSlots')} aug slots",
           f"Stats: {', '.join(a.get('stats') or [])}", f"Effects: {eff}",
           f"Recipe: {fmt_recipes(a.get('recipes'))}", f"Heroes: {pools}"]
    if a.get("priorityNote"):
        md.append(f"Note: {a['priorityNote']}")
    md.append("")
md += ["# Dota final items (41) — available per hero pool", "", "(limited offer) = site flag: shows up in the 20%-off Limited Offer slot.", ""]
for f in sorted(finals, key=lambda f: f["name"]):
    eff = " | ".join(f"{e['name']}: {e['description']}".replace("\n", " ") for e in f.get("effects", []))
    md.append(f"- **{f['name']}** {f.get('itemCost')}g, {f.get('augmentSlots')} slots{' (limited offer)' if f.get('limitedOffer') else ''}: "
              f"{', '.join(f.get('stats') or [])}. {eff} Recipe: {fmt_recipes(f.get('recipes'))}. Heroes: {', '.join(f.get('heroPools', []))}")
# components: every shop/intermediate piece, its price, what it builds from and into
allm = {m[0]: m for m in L("dota-final-items-7004")["mats"]} | mats
into = {}
for slug, m in allm.items():
    for r in m[6] or []:
        for ing in r[0]:
            into.setdefault(ing, set()).add(m[1])
md += ["", "# Components & intermediates (price · recipe · builds into)", ""]
for slug, m in sorted(allm.items(), key=lambda kv: kv[1][1]):
    rec = "; ".join(" + ".join(allm[i][1] if i in allm else i for i in r[0]) + (f" + scroll {r[1]}" if r[1] else "") for r in (m[6] or []))
    md.append(f"- **{m[1]}** {m[4]}g" + (f" = {rec}" if rec else "") + (f" → {', '.join(sorted(into[slug]))}" if slug in into else ""))
(OUT / "items.md").write_text("\n".join(md) + "\n")

# ---------- general augments (non hero-skill) ----------
cats = L("augments-v01-7004")["categoryLabels"]
md = ["# Augments (non-hero-skill)", "", "Socketed into items. Rarity Common/Uncommon/Rare/Legendary scales the value (Ancient+ only via upgrade). Hero skill augments live in each hero file.", ""]
for c in ["socket_tool", "item_support", "eldritch", "tarot", "encounter"]:
    md.append(f"## {cats[c]}")
    md += [f"- **{a['name']}** ({rar(a)}): {a['description']}" for a in augs if a["category"] == c]
    md.append("")
(OUT / "augments.md").write_text("\n".join(md))

# ---------- strange exchange ----------
m = up["meta"]
md = ["# Strange Exchange (meta upgrade tree)", "",
      f"{m['totalNodes']} nodes, {m['totalCost']} points total. Points bought with Cogs (first {m['firstPointCogs']}, +{m['cogSlope']} each).", ""]
for b in up["branches"]:
    md.append(f"## {b['name']} ({b['totalCost']} pts) — {b['summary']}")
    md += [f"{s['step']}. {s['gain']} ({s['cost']} pt)" for s in b["stepSummary"]]
    md.append("")
(OUT / "strange-exchange.md").write_text("\n".join(md))

# ---------- bosses / tier list / mode guide (page text) ----------
for src, dst, title in [("_bosses", "bosses.md", "Bosses"), ("_best-heroes", "tier-list.md", "Tier list (midwaymadness.org)"),
                        ("_how-to-play", "mode-guide.md", "Mode rules, currencies, difficulty (midwaymadness.org)")]:
    t = (PAGES / f"{src}.txt").read_text()
    t = re.sub(r"(?s)^.*?(Suggest an improvement → |\n Retry \n)", "", t, count=1)
    t = re.sub(r"(?s)Data & Verification:.*$", "", t)
    t = "\n".join(l.strip() for l in t.splitlines() if l.strip())
    (OUT / dst).write_text(f"# {title}\n\n{t}\n")

print("ok", len(heroes), "heroes,", len(souv), "souvenirs,", len(antiques), "antiques,", len(finals), "finals,", len(augs), "augments")
