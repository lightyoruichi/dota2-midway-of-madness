#!/usr/bin/env bash
# Refresh raw feeds + page text from midwaymadness.org, then rebuild references.
# ponytail: feed version suffix (7004) is hardcoded; bump it when the site's patch data changes (check browser network tab for /_d/midway/*).
set -euo pipefail
cd "$(dirname "$0")/.."
V=7004; UA="Mozilla/5.0"; B=https://midwaymadness.org
for n in heroes-detail souvenirs souvenir-augments antiques antiques-materials dota-final-items augments-v01 upgrades \
         hero-combat-$V-p1 hero-combat-$V-p2 hero-combat-$V-p3 hero-dossier-$V-p1 hero-dossier-meta augments-art-$V-p1 augments-art-$V-p2; do
  [[ $n == *-$V-* ]] && f=$n || f=$n-$V
  curl -fsSL -A "$UA" -H "Referer: $B/" "$B/_d/midway/$f" -o "data/raw/$f.json"
done
totxt() { python3 -I -c '
import sys,re,html
s=sys.stdin.read()
s=re.sub(r"(?is)<(script|style|svg|noscript|header|nav|footer)[^>]*>.*?</\1>"," ",s)
s=re.sub(r"(?i)<(br|/p|/div|/li|/tr|/h\d|/td|/th)[^>]*>","\n",s)
s=re.sub(r"<[^>]+>"," ",s); s=html.unescape(s)
s=re.sub(r"[ \t]+"," ",s); print(re.sub(r"\n\s*\n+","\n",s))'; }
for p in bosses best-heroes how-to-play; do curl -fsSL -A "$UA" "$B/$p" | totxt > "data/pages/_$p.txt"; done
for slug in $(python3 -I -c 'import json;[print(h["slug"]) for h in json.load(open("data/raw/heroes-detail-7004.json"))["heroes"]]'); do
  curl -fsSL -A "$UA" "$B/heroes/$slug" | totxt > "data/pages/$slug.txt"
done
python3 scripts/build.py
python3 scripts/builds.py --fetch
python3 scripts/team.py
# game-file patch layer (must run after build.py; it appends to hero files). --copy needs Dota 2 installed.
[ -d data/baseline ] && python3 scripts/gamediff.py --copy || echo "skip gamediff: needs data/baseline + Dota 2 install"
