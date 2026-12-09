#!/usr/bin/env python3
"""Aggregate winning run reports (data/builds/*.json from midwaymadness.org/api/publications/<id>)
into skill/references/winning-builds.md.
  python3 scripts/builds.py           # aggregate only
  python3 scripts/builds.py --fetch   # also pull new publication ids from /builds pages first
"""
import json, re, sys, time, urllib.request
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW, BUILDS = ROOT / "data/raw", ROOT / "data/builds"
OUT = ROOT / "skill/references/winning-builds.md"
BASE, UA = "https://midwaymadness.org", {"User-Agent": "Mozilla/5.0"}


def get(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read().decode()


if "--fetch" in sys.argv:
    BUILDS.mkdir(parents=True, exist_ok=True)
    ids = set()
    for page in range(1, 60):  # ponytail: fixed page cap, raise if the site passes ~1000 builds
        found = set(re.findall(r"/en/publications/([0-9a-f]{32})", get(f"{BASE}/builds?page={page}")))
        if not found - ids:
            break
        ids |= found
    for i in sorted(ids):
        f = BUILDS / f"{i}.json"
        if not f.exists():
            f.write_text(get(f"{BASE}/api/publications/{i}?lang=en"))
            time.sleep(0.3)

L = lambda n: json.loads((RAW / f"{n}.json").read_text())
names = {k: v[0] for k, v in L("hero-dossier-meta-7004")["items"].items()}
names |= {s["id"]: s["name"] for s in L("souvenirs-7004")["items"]}
names |= {a["id"]: a["name"] for a in L("antiques-7004")["items"]}
names |= {i["itemId"]: i["name"] for i in L("dota-final-items-7004")["items"]}
names |= {a["id"]: a["name"] for a in L("augments-v01-7004")["items"]}
names |= {k: v["name"] for k, v in L("souvenir-augments-7004")["byId"].items()}
heroes = {h["id"]: h for h in L("heroes-detail-7004")["heroes"]}
excl = {s["id"] for s in L("souvenirs-7004")["items"] if s.get("poolType") == "hero_exclusive"}


def nm(i):
    if i in names:
        return names[i]
    return re.sub(r"^(item_dark_carnival_|item_dc_|item_)", "", i).replace("_", " ").title()


# dedupe by match id (same match can be published by several players)
matches = {}
for f in BUILDS.glob("*.json"):
    d = json.loads(f.read_text())
    if d.get("won"):
        matches[d["id"]] = d
ms = list(matches.values())

H = defaultdict(lambda: defaultdict(Counter))
runs, d3, pts, boss_share, comps, enc = Counter(), Counter(), defaultdict(list), defaultdict(list), Counter(), defaultdict(Counter)
souv_all, souv_heroes = Counter(), defaultdict(set)
for d in ms:
    comps[tuple(sorted(heroes.get(p["hero"], {"name": p["hero"]})["name"] for p in d["players"]))] += 1
    for r in d.get("rounds", []):
        enc[r["round"]][r["encounter"]] += 1
    for p in d["players"]:
        h = p["hero"]
        runs[h] += 1
        d3[h] += d["difficulty"] >= 3
        pts[h].append(p.get("points") or 0)
        boss_share[h].append((p.get("cogliacci") or {}).get("share") or 0)
        up = p.get("upgrades") or {}
        H[h]["flags"]["Scepter"] += bool(up.get("scepter"))
        H[h]["flags"]["Shard"] += bool(up.get("shard"))
        for it in p["items"]:
            if it["souvenir"]:
                H[h]["souv"][it["name"]] += 1
                if it["name"] not in excl:
                    souv_all[it["name"]] += 1
                    souv_heroes[it["name"]].add(h)
            else:
                H[h]["item"][it["name"]] += 1
                for a in it["affixes"] or []:
                    H[h]["aug"][a["name"]] += 1
        dmg = Counter({x["ability"]: x["damage"] for x in p["output"].get("damage", [])})
        tot = sum(dmg.values()) or 1
        for k, v in dmg.items():
            H[h]["dmg"][k] += v / tot
        for s in p.get("skills", []):
            H[h]["skill"][s["name"]] += s["level"]


def short(h):
    pre = heroes.get(h, {"name": h})["name"] + " "
    return lambda k: re.sub(r" Dc$", "", nm(k).replace(h.replace("_", " ").title() + " ", "").replace(pre, ""))


def top(c, n, total, fmt=nm):
    return ", ".join(f"{fmt(k)} {round(100 * v / total)}%" for k, v in c.most_common(n))


md = [f"# Winning builds — {len(ms)} verified winning matches ({sum(d['difficulty'] >= 3 for d in ms)} at Difficulty 3+)", "",
      "From replay-verified run reports on midwaymadness.org. % = share of that hero's winning runs that had it.",
      "Augment % = sockets per run (can exceed 100% when stacked). Damage % = avg share of the hero's damage.", "",
      "## Hero presence in winning runs",
      ", ".join(f"{heroes.get(h, {'name': h})['name']} {n} ({d3[h]} D3)" for h, n in runs.most_common()), "",
      "## Most common winning comps"]
md += [f"- {' + '.join(c)} ×{n}" for c, n in comps.most_common(12)]
md += ["", "## Shared souvenirs by pick count (all heroes)"]
md += [f"- {nm(s)} ×{n} ({len(souv_heroes[s])} heroes)" for s, n in souv_all.most_common(30)]
md += ["", "## Room pool by round (encounter ×count)"]
for r in sorted(enc):
    md.append(f"- R{r}: " + ", ".join(f"{e} ×{n}" for e, n in enc[r].most_common(6)))

for h, n in runs.most_common():
    c = H[h]
    md += ["", f"## {heroes.get(h, {'name': h})['name']} — {n} runs ({d3[h]} D3)",
           f"Avg Strange Exchange pts {round(sum(pts[h]) / n)} · Final boss dmg share {round(100 * sum(boss_share[h]) / n)}% · "
           f"Scepter {round(100 * c['flags']['Scepter'] / n)}% · Shard {round(100 * c['flags']['Shard'] / n)}%",
           f"- Souvenirs: {top(c['souv'], 12, n)}",
           f"- Items: {top(c['item'], 12, n)}",
           f"- Augments: {top(c['aug'], 10, n)}",
           f"- Damage from: {top(c['dmg'], 6, n, short(h))}",
           f"- Avg skill levels: " + ", ".join(f"{short(h)(k)} {v / n:.1f}" for k, v in c["skill"].most_common())]

OUT.write_text("\n".join(md) + "\n")
print("ok", len(ms), "matches,", sum(runs.values()), "hero runs")
