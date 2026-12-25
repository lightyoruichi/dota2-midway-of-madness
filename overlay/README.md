# Midway for Mac

A menu-bar app with one floating button. Click it (or press ⌥Space) in Dota and it:

1. hides itself and takes a screenshot of your main display,
2. adds Dota's live game data if Game State Integration is on,
3. sends both to Claude with the advisor skill,
4. shows the answer in a small card next to the button.

```
Option A
 1. Point Booster      — Agh in 2 waves
 2. Aghanim's Scepter
Option B
 1. Blink Dagger       — if you keep dying
Tip: Skip Daedalus parts with an Eldritch slot; wait for a clean copy · Reddit
              1 2 3 4 5   ✕
```

It only reads your screen. It never clicks, types or buys anything in the game.

Install and first-run steps are in the [main README](../README.md#midway-for-mac).

## The button and the card
- **Green** button: Dota is sending live data from a Midway game. **Grey**: no live data (the screenshot still works). **Spinning**: reading.
- Drag the button anywhere; it remembers the spot. If that screen is unplugged, it comes back to the main screen.
- Option A is the best line, picks in order. Option B appears only when there's a real alternative. Each pick may have a short grey reason.
- The yellow **Tip** line is optional: one tip from `skill/references/community-tips.md` (r/DotA2 players) that fits your screen. Tips never override the picks, which come from game data and win stats.
- The card fades after 20 s. Hover keeps it, ✕ closes it. **1–5** rates the answer.
- If Claude answers in another shape, the card shows the text as it is. Errors (no key, network, API) show there as one line.

## 🎪 menu bar menu
- **Ask now** (same as the button)
- **Hero** and **Difficulty**: Auto reads them from the screen; pick one to override until you set it back to Auto. The last team read from the screen is shown too.
- **New run** clears the run memory. It also resets on its own after 30 minutes without an ask, or after 10 asks.
- **Review this run**: 3 lessons for next time, saved to `run-reviews.md`.
- **Model**: Sonnet 5.6 (default) or Opus 5.6 (smarter, about twice the cost; Anthropic keeps its requests for 30 days). Switching starts a new run.
- **Read answers aloud**: says Option A's first pick.
- **Reinstall Dota GSI config**, **Set API key…**, **Quit**.

## Live game data (optional)
In Steam, right-click Dota 2 → Properties → Launch Options and add `-gamestateintegration`. On first launch the app writes `gamestate_integration_midway.cfg` into Dota's `game/dota/cfg/gamestate_integration/` folder and listens on `127.0.0.1:3070` (local only). With it, Claude gets your exact hero, level, gold, items and stash.

## Files it writes
- `overlay.log`: one line per ask (time, tokens, errors).
- `ratings/`: when you rate an answer, its screenshot plus a line in `ratings.jsonl` with your rating, the ask and the answer.
- `run-reviews.md`: run reviews.

They go in `~/Library/Application Support/Midway`, or in the repo's gitignored `data/` folder when the skill is installed from a clone. Nothing is uploaded except the asks themselves.

## Cost
The game knowledge (about 150k tokens) is cached for an hour on your first ask: about $0.60 on Sonnet ($1.20 on Opus). After that each ask costs about 2¢ on Sonnet. Nothing is sent at launch, so restarting the app is free.

## Build from source
```bash
overlay/make-cert.sh   # once: a local signing identity, so Screen Recording stays allowed after rebuilds
overlay/build.sh       # → overlay/build/Midway.app for this Mac's chip, runs the self-test
UNIVERSAL=1 overlay/build.sh   # Apple silicon + Intel, for releases
```

Needs the Xcode command line tools. It's one Swift file (`main.swift`, AppKit, no dependencies). The build copies `skill/` into the app as a fallback; when `~/.claude/skills/dota2-midway` exists, the app uses that instead, so skill edits apply without rebuilding.

Checks: `Midway --selftest` (parsers, skill loading, request shape; runs in every build), `Midway --cardpng out.png` (draws a sample card), `Midway --apitest` (a real two-turn API call with your Keychain key).
