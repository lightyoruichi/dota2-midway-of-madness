#!/usr/bin/env python3
"""Teammate-conditional stats from winning run reports -> skill/references/team-stats.md
How a hero's build shifts depending on who else is on the team.
ponytail: wins only (no loss baseline) and ~200 matches; small cells (<8 runs) are dropped, not modelled.
"""
import json, re
from collections import Counter, defaultdict
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RAW, BUILDS = ROOT / "data/raw", ROOT / "data/builds"
OUT = ROOT / "skill/references/team-stats.md"
L = lambda n: json.loads((RAW / f"{n}.json").read_text())

names = {k: v[0] for k, v in L("hero-dossier-meta-7004")["items"].items()}
names |= {s["id"]: s["name"] for s in L("souvenirs-7004")["items"]}
names |= {a["id"]: a["name"] for a in L("antiques-7004")["items"]}
names |= {i["itemId"]: i["name"] for i in L("dota-final-items-7004")["items"]}
hname = {h["id"]: h["name"] for h in L("heroes-detail-7004")["heroes"]}
excl = {s["id"] for s in L("souvenirs-7004")["items"] if s.get("poolType") == "hero_exclusive"}
nm = lambda i: names.get(i) or re.sub(r"^(item_dark_carnival_relic_|item_dc_|item_)", "", i).replace("_", " ").title()

# roles from team-synergy.md (core members only)
FRONT = {"legion_commander", "shredder", "axe", "mars", "spirit_breaker", "ursa", "marci", "largo"}
SUSTAIN = {"largo", "crystal_maiden", "venomancer", "dazzle", "oracle", "keeper_of_the_light", "legion_commander"}
CARRY = {"sniper", "muerta", "gyrocopter", "troll_warlord", "kez", "lina", "hoodwink", "snapfire"}
TEAM_ITEMS = {"item_guardian_greaves", "item_pipe", "item_crimson_guard", "item_vladmir", "item_boots_of_bearing",
              "item_lotus_orb", "item_holy_locket", "item_spirit_vessel", "item_solar_crest", "item_assault", "item_mekansm",
              "item_glimmer_cape", "item_force_staff", "item_wraith_pact", "item_pavise", "item_ancient_janggo"}

ms = {}
for f in BUILDS.glob("*.json"):
    d = json.loads(f.read_text())
    if d.get("won"):
        ms[d["id"]] = d
ms = list(ms.values())

runs = Counter()
pair = Counter()
cond = defaultdict(lambda: defaultdict(Counter))  # (hero, condition) -> kind -> Counter
condn = Counter()
dup_shared, team_items_by_front = Counter(), {True: Counter(), False: Counter()}
nteam = {True: 0, False: 0}
boss_rank = Counter()

for d in ms:
    hs = [p["hero"] for p in d["players"]]
    for a, b in combinations(sorted(set(hs)), 2):
        pair[(a, b)] += 1
    has_front = sum(h in FRONT for h in hs)
    has_sus = any(h in SUSTAIN for h in hs)
    ncarry = sum(h in CARRY for h in hs)
    nteam[has_front > 0] += 1
    shared_seen = Counter()
    top = max(d["players"], key=lambda p: (p.get("cogliacci") or {}).get("damage") or 0)
    boss_rank[top["hero"]] += 1
    for p in d["players"]:
        h = p["hero"]
        runs[h] += 1
        others = [x for x in hs if x != h]
        conds = ["no frontline teammate" if not any(o in FRONT for o in others) else "has frontline teammate",
                 "no sustain teammate" if not any(o in SUSTAIN for o in others) else "has sustain teammate",
                 "2+ other carries" if sum(o in CARRY for o in others) >= 2 else "0-1 other carries"]
        for c in conds:
            condn[(h, c)] += 1
            for it in p["items"]:
                if it["souvenir"]:
                    cond[(h, c)]["souv"][it["name"]] += 1
                else:
                    cond[(h, c)]["item"][it["name"]] += 1
        for it in p["items"]:
            if it["souvenir"] and it["name"] not in excl:
                shared_seen[it["name"]] += 1
            if not it["souvenir"] and it["name"] in TEAM_ITEMS:
                team_items_by_front[has_front > 0][it["name"]] += 1
    for s, n in shared_seen.items():
        if n > 1:
            dup_shared[s] += 1

N = len(ms)
md = [f"# Team stats - {N} winning matches", "",
      "Wins only: shows what winning teams did, not proven cause. Cells under 8 runs omitted.", ""]

# role structure
fr = Counter(sum(p["hero"] in FRONT for p in d["players"]) for d in ms)
su = Counter(sum(p["hero"] in SUSTAIN for p in d["players"]) for d in ms)
ca = Counter(sum(p["hero"] in CARRY for p in d["players"]) for d in ms)
md += ["## Winning team shape (count of heroes per role in the 4)",
       f"- Frontline: " + ", ".join(f"{k}:{round(100*v/N)}%" for k, v in sorted(fr.items())),
       f"- Sustain: " + ", ".join(f"{k}:{round(100*v/N)}%" for k, v in sorted(su.items())),
       f"- Carry/DPS: " + ", ".join(f"{k}:{round(100*v/N)}%" for k, v in sorted(ca.items())),
       f"- Frontline set: {', '.join(sorted(hname.get(h, h) for h in FRONT))}. Sustain set: {', '.join(sorted(hname.get(h, h) for h in SUSTAIN))}. Carry set: {', '.join(sorted(hname.get(h, h) for h in CARRY))}.",
       "", "## Top final-boss damage dealer in winning team (count)",
       ", ".join(f"{hname.get(h, h)} {n}" for h, n in boss_rank.most_common()), ""]

# pairs with lift
md += ["## Hero pairs in winning teams (lift = how much more often than chance; >1.2 = favoured pairing)"]
tot = sum(runs.values())
rows = []
for (a, b), n in pair.items():
    if n < 6:
        continue
    exp = N * (runs[a] / N) * (runs[b] / N)
    rows.append((n / exp, n, a, b))
for lift, n, a, b in sorted(rows, reverse=True)[:25]:
    md.append(f"- {hname.get(a, a)} + {hname.get(b, b)}: ×{n}, lift {lift:.2f}")
md += ["", "Least favoured common pairs:"]
for lift, n, a, b in sorted(rows)[:8]:
    md.append(f"- {hname.get(a, a)} + {hname.get(b, b)}: ×{n}, lift {lift:.2f}")

md += ["", "## Same shared souvenir on 2+ teammates (matches)",
       ", ".join(f"{nm(s)} {n}" for s, n in dup_shared.most_common(15)) or "rare", ""]

md += ["## Team/utility items: teams WITH vs WITHOUT a frontline (per team)"]
for k in sorted(set(team_items_by_front[True]) | set(team_items_by_front[False]), key=lambda k: -(team_items_by_front[False][k] / max(nteam[False], 1))):
    a = team_items_by_front[True][k] / max(nteam[True], 1)
    b = team_items_by_front[False][k] / max(nteam[False], 1)
    md.append(f"- {nm(k)}: with {round(100*a)}% / without {round(100*b)}%")
md.append(f"(teams with frontline {nteam[True]}, without {nteam[False]})")

# per hero shifts
md += ["", "## Build shifts by teammates (per hero; pick % in each team context, biggest differences)"]
for h, n in runs.most_common():
    lines = []
    for a, b in [("no frontline teammate", "has frontline teammate"), ("no sustain teammate", "has sustain teammate"),
                 ("2+ other carries", "0-1 other carries")]:
        na, nb = condn[(h, a)], condn[(h, b)]
        if na < 8 or nb < 8:
            continue
        diffs = []
        for kind in ("souv", "item"):
            ks = set(cond[(h, a)][kind]) | set(cond[(h, b)][kind])
            for k in ks:
                pa, pb = cond[(h, a)][kind][k] / na, cond[(h, b)][kind][k] / nb
                if max(cond[(h, a)][kind][k], cond[(h, b)][kind][k]) >= 4:
                    diffs.append((pa - pb, k, pa, pb))
        diffs.sort()
        up = [f"{nm(k)} {round(100*pa)}% vs {round(100*pb)}%" for d_, k, pa, pb in diffs[::-1][:3] if d_ >= 0.12]
        if up:
            lines.append(f"- {a} ({na}) vs {b} ({nb}): more " + "; ".join(up))
    if lines:
        md += [f"### {hname.get(h, h)}"] + lines

OUT.write_text("\n".join(md) + "\n")
print("ok", N)
