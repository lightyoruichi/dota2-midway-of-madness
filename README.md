# Midway of Madness advisor for Dota 2

Build advice for **Midway of Madness**, the 4-player co-op PvE roguelike in Dota 2's Dark Carnival Act II (patch 7.42a, December 2026). It comes in three forms:

- **Midway for Mac**: a small overlay app. In game, click its floating button (or press ⌥Space). It reads your screen and shows what to buy or pick next.
- **Midway for Windows** (beta): the same app for Windows 10 and 11, not yet tried on a real PC. See [overlay-windows/README.md](overlay-windows/README.md).
- **A Claude Code skill**: the same knowledge for [Claude Code](https://claude.com/claude-code). Ask in chat, or paste a screenshot.

<img src="docs/images/card.png" width="320" alt="Answer card: Option A Point Booster, Aghanim's Scepter, Blade Mail; Option B Blink Dagger, Heart; a tip line">

Option A is the best line, in order. Option B appears only when there's a real alternative. A yellow tip from experienced players appears when one fits your screen.

## Midway for Mac

### Install
1. Download `Midway-macOS.zip` from the [latest release](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest), unzip it, and move **Midway** to Applications. It needs macOS 13 or later (Apple silicon or Intel).
2. Open it. The app isn't notarized by Apple, so macOS blocks the first launch: go to System Settings → Privacy & Security, click **Open Anyway**, and open it again.
3. Paste an Anthropic API key when asked ([console.anthropic.com](https://console.anthropic.com) → API Keys). It's stored in your macOS Keychain.
4. Click the 🎪 button once and allow **Screen Recording** for Midway when macOS asks. Quit and reopen the app.
5. In Dota: Settings → Video → **Borderless Window**, so the button can sit on top of the game.

Optional: for exact gold, items and hero, add `-gamestateintegration` to Dota 2's Steam launch options. The app sets up the rest on first launch. Without it, everything is read from the screenshot.

### Use
- **Click the button or press ⌥Space** on any Midway screen (shop, souvenir pick, reroll). It spins while it reads, then the answer card opens next to it.
- The card fades after 20 seconds. Hover to keep it, ✕ to close, 1–5 to rate the answer.
- Drag the button anywhere. It's green while Dota sends live data from a Midway game, grey otherwise.
- Your hero, teammates and difficulty are read from the screen. If one is wrong, set it in the 🎪 menu bar menu. That menu also has New run, Review this run, the model choice and read-aloud.

The app only reads your screen. It never clicks, types or buys anything in the game.

### Cost and privacy
You pay Anthropic directly with your own key. With the default model (Claude Sonnet 5.6), the first ask of each hour costs about $0.60 (it caches the game knowledge for an hour), then about 2¢ per ask. Claude Opus 5.6 is in the menu at about twice the price.

Each ask sends a screenshot of your main display, plus Dota's live data if enabled, to the Anthropic API. Nothing else leaves your Mac. Ratings, run reviews and a log stay in `~/Library/Application Support/Midway`.

More detail, including building it yourself: [overlay/README.md](overlay/README.md).

## Claude Code skill

```bash
git clone https://github.com/lightyoruichi/dota2-midway-of-madness.git
ln -s "$PWD/dota2-midway-of-madness/skill" ~/.claude/skills/dota2-midway
```

Start a new Claude Code session and ask, for example: "I'm Sniper on Jester, team is LC, Lina, CM, Crumpy offers X/Y/Z". It answers in a few lines:

```
ROLE: boss DPS (Gyro clears, LC tanks)
PICK: Drum Magazine (in 20% of winning Sniper runs, second only to Training Scope)
NEXT BUY: Hyperstone (2,000) → Mjollnir with your Maelstrom
SKIP: Monkey King Bar limited offer (can't afford it, Daedalus ranks higher)
```

If this skill is installed, the Mac app uses it instead of its built-in copy, so your edits and data refreshes apply right away.

### What it knows

| Area | File(s) in `skill/references/` |
|---|---|
| All 31 heroes: stats, Midway ability values, souvenir pools, skill augments, available items, and the latest patch changes per hero | `heroes/*.md`, `heroes.md` |
| Latest game files (client 7052, Dec 23): Valve's notes for Dec 10 and Dec 17, value changes, new antiques, difficulty rules (hero-specific changes are in each hero's file) | `game-update.md` |
| 176 souvenirs and 228 souvenir augments | `souvenirs.md` |
| 27 antiques, 41 final items, every component with price and builds-into | `items.md` |
| 578 augments (socket tools, Eldritch, tarot, encounter) | `augments.md` |
| 216 replay-verified winning matches: pick rates, damage sources, winning comps | `winning-builds.md` |
| How builds shift with teammates, winning team shapes, hero pair lift | `team-stats.md`, `team-synergy.md` |
| Grades for shared souvenirs and augments, best exclusives per hero | `souvenir-ratings.md` |
| Run flow (15 rounds), gold/XP per round, shop and reroll math, vendors, enemies | `run-flow.md` |
| 41 short tips from experienced r/DotA2 players, checked against the game data | `community-tips.md` |
| Longer community notes: combos, high difficulty, Cogliacci, economy | `community-notes.md` |
| Known bugs that change picks | `known-bugs.md` |
| Bosses, tier list, Strange Exchange tree, mode rules | `bosses.md`, `tier-list.md`, `strange-exchange.md`, `mode-guide.md` |

`skill/SKILL.md` tells Claude which file to use for which question, which evidence wins when sources disagree, and how teammates change the call.

## Refresh the data

```bash
./scripts/fetch.sh
```

This re-downloads the game-data feeds, hero pages and new winning run reports into `data/` (gitignored) and rebuilds the generated references (`scripts/build.py`, `scripts/builds.py --fetch`, `scripts/team.py`).

Fan sites lag behind patches. If Dota 2 is installed (macOS Steam path), read the game's own files instead:

```bash
python3 scripts/gamediff.py --copy
```

This rewrites `game-update.md` and the per-hero patch blocks. When the client version changed since the last run, the top of `game-update.md` lists exactly what's new, which catches silent hotfixes that ship without patch notes. `data/baseline/` holds the pre-patch midwaywiki JSON it compares against.

Only Python 3's standard library and `curl` are needed. If the site's feed version changes, update `V=` in `fetch.sh`.

These files are written by hand and need re-research after big patches: `run-flow.md`, `souvenir-ratings.md`, `team-synergy.md`, `community-notes.md`, `community-tips.md`, `known-bugs.md`.

## Contributing

Issues and PRs are welcome. The mode changes every patch, and the advice is only as good as its data.

- **Patch updates**: run `gamediff.py --copy` (and `fetch.sh`) after a patch and commit the regenerated references.
- **Corrections**: if a value, recipe or interaction is wrong in game, open an issue with a screenshot or match ID.
- **Tips and ratings**: disagree with a souvenir grade or a tip? Send evidence: win data, a replay, or a link to a guide or thread.
- **Bad answers from the app**: include the screenshot (the app saves it when you rate an answer) and what the answer should have been.
- **Bugs**: Valve bugs that affect picks go in `known-bugs.md` (link the issue on [ValveSoftware/Dota2-Gameplay](https://github.com/ValveSoftware/Dota2-Gameplay)).

Rules for PRs: cite a source for every claim, mark single-source claims `(1 source)` and your own reasoning `(analysis)`, keep answers short, and don't commit `data/`.

## Sources and credit

- [midwaymadness.org](https://midwaymadness.org/): game-data feeds, hero and boss guides, tier list and replay-verified run reports. Most of the data comes from them.
- [midwaywiki.com](https://midwaywiki.com/): datamined round, economy and augment values.
- [dotacounterpick.com](https://dotacounterpick.com/midway-of-madness): win-rate statistics.
- r/DotA2 players, teamsmurf.com, Hotspawn, Fragline, TryDota, YouTube creators (thewondercow, mammrah, DotaCinema and others) and Bilibili players: guides and tips. Specific links are at the end of each reference file.
- Bug reports from [ValveSoftware/Dota2-Gameplay](https://github.com/ValveSoftware/Dota2-Gameplay).

Unofficial fan project, not affiliated with Valve or Anthropic. Dota 2 and all game content belong to Valve Corporation.
