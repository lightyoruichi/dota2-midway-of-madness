# Midway of Madness advisor for Dota 2

Tells you what to buy and pick in **Midway of Madness**, the 4-player co-op roguelike in Dota 2's Dark Carnival Act II. Press a key in game: it reads your screen and shows the best option next to it.

<img src="docs/images/card.png" width="320" alt="Answer card: Option A Point Booster, Aghanim's Scepter, Blade Mail; Option B Blink Dagger, Heart; a tip line">

| Get it | For | |
|---|---|---|
| **[Midway for Mac](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest/download/Midway-macOS.zip)** | macOS 13 or later, Apple silicon or Intel | [Set up](#mac) |
| **[Midway for Windows](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest/download/Midway.exe)** (beta) | Windows 10 (1903 or later) and 11 | [Set up](#windows) |
| **Claude Code skill** | Asking in chat, or pasting screenshots | [Set up](#claude-code-skill) |

Up to date with Dota client 7052 (December 17 patch). Win rates come from matches played before the December 10 patch.

## Set up the app

Both apps need your own Anthropic API key: get one at [console.anthropic.com](https://console.anthropic.com) → API Keys. See [what it costs](#cost).

### Mac
1. [Download](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest/download/Midway-macOS.zip), unzip, and move **Midway** to Applications.
2. Open it. The app isn't notarized by Apple, so macOS blocks the first launch: go to System Settings → Privacy & Security, click **Open Anyway**, and open it again.
3. Paste your API key when asked. It's stored in your macOS Keychain.
4. Click the 🎪 button once and allow **Screen Recording** when macOS asks. Quit and reopen the app.
5. In Dota: Settings → Video → **Borderless Window**.

### Windows
1. [Download](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest/download/Midway.exe) and run `Midway.exe`. There's nothing to install.
2. The app isn't code-signed, so Windows shows a warning: click **More info → Run anyway**.
3. Paste your API key when asked. It's stored encrypted for your Windows account.
4. In Dota: Settings → Video → **Borderless Window**. In exclusive full screen the button can't show and the screenshot is black.

The Windows app is a beta: it's tested on real Windows machines against a stand-in for the game, but not yet with Dota itself. [Tell us](https://github.com/lightyoruichi/dota2-midway-of-madness/issues) how it goes.

### Optional: exact gold and items
In Steam, right-click Dota 2 → Properties → Launch Options, add `-gamestateintegration`, and restart Dota. Midway then gets your exact hero, gold and items from the game. Without it, everything is read from the screenshot.

## Use it
- **Ask:** press **⌥Space** (Mac) or **Alt+Space** (Windows), or click the button, on any shop, souvenir pick or reroll screen. If another Windows app already uses Alt+Space, it's **Ctrl+Shift+Space**.
- **Read the card:** Option A is the best line, in order. Option B appears only when there's a real alternative. Sometimes there's a tip from experienced players.
- **Keep or close it:** the card fades after 20 seconds. Hover to keep it, ✕ to close, 1–5 to rate the answer.
- **The button:** drag it anywhere. Green means Dota is sending live data from a Midway game. Grey means it isn't; asking still works.
- **Fix a wrong hero or difficulty:** use the 🎪 menu in the menu bar (Mac), or right-click the button (Windows). New run, run review and the model choice are there too.

The app only reads your screen. It never clicks, types or buys anything in the game.

## Cost
You pay Anthropic directly. With the default model, Claude Sonnet 5.6, the first ask costs about $0.60 because it loads all the game knowledge. After that it's about 2¢ per ask, as long as you ask at least once an hour. Claude Opus 5.6, in the menu, costs about twice as much.

## Privacy
Each ask sends a screenshot to the Anthropic API, plus live game data if you turned it on. On Mac it's your main display; on Windows, the display Dota is on. With Opus 5.6, Anthropic keeps requests for 30 days.

Nothing else leaves your computer. Logs, ratings and run reviews stay in `~/Library/Application Support/Midway` (Mac) or `%LOCALAPPDATA%\Midway` (Windows).

More detail and building from source: [Mac](overlay/README.md), [Windows](overlay-windows/README.md).

## Claude Code skill

The same knowledge for [Claude Code](https://claude.com/claude-code). On Mac or Linux:

```bash
git clone https://github.com/lightyoruichi/dota2-midway-of-madness.git
mkdir -p ~/.claude/skills
ln -s "$PWD/dota2-midway-of-madness/skill" ~/.claude/skills/dota2-midway
```

On Windows, clone it, then copy the `skill` folder to `%USERPROFILE%\.claude\skills\dota2-midway`.

Start a new session and ask, for example: "I'm Sniper on Jester, team is LC, Lina, CM, Crumpy offers X/Y/Z". It answers in a few lines:

```
ROLE: boss DPS (Gyro clears, LC tanks)
PICK: Drum Magazine (in 20% of winning Sniper runs, second only to Training Scope)
NEXT BUY: Hyperstone (2,000) → Mjollnir with your Maelstrom
SKIP: Monkey King Bar limited offer (can't afford it, Daedalus ranks higher)
```

If the skill is installed, both apps use it instead of their built-in copy, so your edits apply right away.

### What it knows

| Area | File(s) in `skill/references/` |
|---|---|
| All 31 heroes: stats, Midway ability values, souvenir pools, skill augments, available items, and the latest patch changes per hero | `heroes/*.md`, `heroes.md` |
| Latest game files (client 7052, Dec 23): Valve's notes for Dec 10 and Dec 17, value changes, new antiques, difficulty rules (hero-specific changes are in each hero's file) | `game-update.md` |
| 176 souvenirs and 228 souvenir augments | `souvenirs.md` |
| 27 antiques, 41 final items, every component with price and builds-into | `items.md` |
| Augments that aren't hero skills: socket tools, Eldritch, tarot, encounter | `augments.md` |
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

After a Dota patch, on a Mac with Dota 2 installed:

```bash
python3 scripts/gamediff.py --copy
```

It reads the game's own files and rewrites `game-update.md` and the patch notes at the end of each hero, item and boss file. When the client version has changed, the top of `game-update.md` lists what's new, which catches hotfixes that ship without patch notes.

It compares against game data from before December 10, in `data/baseline/`. That folder isn't in the repo, so a fresh clone can't run this yet: open an issue if you want to help with patch updates.

`scripts/fetch.sh` rebuilds the hero pages and win rates from midwaymadness.org. The site currently blocks automated downloads, so it doesn't work, and the win rates stay as they are.

These files are written by hand and need new research after big patches: `run-flow.md`, `souvenir-ratings.md`, `team-synergy.md`, `community-notes.md`, `community-tips.md`, `known-bugs.md`.

## Contributing

Issues and PRs are welcome. The mode changes every patch, and the advice is only as good as its data.

- **Windows**: tell us whether it works in Dota. If it doesn't, attach `overlay.log` (right-click the button → Open log and ratings folder).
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
