# Dota 2 Midway of Madness: Claude build advisor skill

A [Claude Code](https://claude.com/claude-code) skill for **Midway of Madness**, the 4-player co-op PvE roguelike in Dota 2's Dark Carnival Act II (patch 7.42a, December 2026).

Tell it your hero, your teammates and what's on offer, or send a screenshot. It answers in a few lines: what to pick, buy, socket, reroll or skip, and why.

```
ROLE: boss DPS (Gyro clears, LC tanks)
PICK: Drum Magazine (in 20% of winning Sniper runs, second only to Training Scope)
NEXT BUY: Hyperstone (2,000) → Mjollnir with your Maelstrom
SKIP: Monkey King Bar limited offer (can't afford it, Daedalus ranks higher)
```

## What it knows

| Area | File(s) in `skill/references/` |
|---|---|
| All 31 heroes: stats, Midway ability values, souvenir pools, skill augments, items available, plus a "Dec 10 patch changes" block per hero (Dawnbreaker and Bex & Bogg from game files only) | `heroes/*.md`, `heroes.md` |
| Dec 10 patch from the game files: Valve notes, souvenir/augment/ability/item/boss value and behavior changes, new antiques, difficulty rules | `game-update.md` |
| 176 souvenirs + 228 souvenir augments | `souvenirs.md` |
| 27 antiques, 41 final items, every component with price and builds-into | `items.md` |
| 578 augments (socket tools, eldritch, tarot, encounter) | `augments.md` |
| Stats from 216 replay-verified winning matches: pick rates, damage sources, winning comps | `winning-builds.md` |
| How builds shift with teammates, role shape of winning teams, hero pair lift | `team-stats.md` |
| Grades for shared souvenirs and augments, best exclusives per hero | `souvenir-ratings.md` |
| Roles, squads, synergies, how to cover a missing role | `team-synergy.md` |
| Run flow (15 rounds), gold/XP per round, shop and reroll math, vendors, enemies | `run-flow.md` |
| Community tips: combos, high difficulty, Cogliacci, economy habits | `community-notes.md` |
| Known bugs that change picks (crashes, broken souvenirs) | `known-bugs.md` |
| Bosses, tier list, Strange Exchange tree, mode rules | `bosses.md`, `tier-list.md`, `strange-exchange.md`, `mode-guide.md` |

`skill/SKILL.md` tells Claude how to use all this: which file to load for which question, which evidence wins when sources disagree, and how teammates change the call.

## Install

```bash
git clone https://github.com/lightyoruichi/dota2-midway-of-madness.git
ln -s "$PWD/dota2-midway-of-madness/skill" ~/.claude/skills/dota2-midway
```

Start a new Claude Code session and ask anything about Midway ("I'm Sniper on Jester, team is LC, Lina, CM, Crumpy offers X/Y/Z").

## Refresh the data

```bash
./scripts/fetch.sh
```

This re-downloads the game-data feeds, hero pages and new winning run reports into `data/` (gitignored), then rebuilds the generated references:

- `scripts/build.py`: heroes, souvenirs, items, augments, Strange Exchange, bosses, tier list, mode guide
- `scripts/builds.py`: `winning-builds.md` (run with `--fetch` to pull new run reports)
- `scripts/team.py`: `team-stats.md`

Fan sites lag behind patches. If Dota 2 is installed (macOS Steam path), diff the game's own files against the pre-patch datamine:

```bash
python3 scripts/gamediff.py --copy
```

This writes `skill/references/game-update.md`: Valve's in-game patch notes, new heroes, souvenirs, augments, antiques and value changes. `data/baseline/` holds the pre-patch midwaywiki JSON (download it from midwaywiki.com/data/*.json before a patch lands).

Only Python 3 standard library and `curl` are needed. If the feed version changes after a patch, update `V=` in `fetch.sh` (look for `/_d/midway/*` requests in the browser network tab on midwaymadness.org).

These files are written by hand and need re-research after big patches: `run-flow.md`, `souvenir-ratings.md`, `team-synergy.md`, `community-notes.md`, `known-bugs.md`.

## Contributing

PRs and issues are welcome. This mode changes every patch, and the skill is only as good as its data.

Useful contributions:
- **Patch updates**: run `fetch.sh` and `gamediff.py --copy` after a patch and commit the regenerated references.
- **Corrections**: if a value, recipe or interaction is wrong in game, open an issue with a screenshot or match ID.
- **Ratings and tips**: disagree with a souvenir grade or comp? Send evidence: win data, a replay, or a link to a guide or thread.
- **Bugs**: new or fixed Valve bugs that affect picks go in `known-bugs.md` (link the issue on [ValveSoftware/Dota2-Gameplay](https://github.com/ValveSoftware/Dota2-Gameplay)).
- **Chapter 2 heroes**: Arc Warden, Dazzle, Invoker, Keeper of the Light, Mars, Oracle, Spirit Breaker, Ursa and Windranger have no usage data yet. Real builds for them are very welcome.
- **SKILL.md**: if the advisor gave a bad answer, include the prompt and what it should have said.

Rules for PRs:
- Cite a source for every claim. Mark single-source claims `(1 source)` and your own reasoning `(analysis)`.
- Keep answers terse; the skill is meant for mid-game decisions.
- Don't commit `data/raw`, `data/pages` or `data/builds`. They're regenerable and contain other people's run reports.

## Sources and credit

- [midwaymadness.org](https://midwaymadness.org/): game-data feeds, hero guides, boss guide, tier list and replay-verified player run reports. Most of the data comes from them.
- [midwaywiki.com](https://midwaywiki.com/): datamined round, economy and augment values.
- [dotacounterpick.com](https://dotacounterpick.com/midway-of-madness): win-rate statistics.
- teamsmurf.com, Hotspawn, Fragline, TryDota, YouTube creators (thewondercow, mammrah, DotaCinema and others), r/DotA2 and Bilibili players: guides and tips. Specific links are at the end of each reference file.
- Bug reports from [ValveSoftware/Dota2-Gameplay](https://github.com/ValveSoftware/Dota2-Gameplay).

Unofficial fan project, not affiliated with Valve. Dota 2 and all game content belong to Valve Corporation.
