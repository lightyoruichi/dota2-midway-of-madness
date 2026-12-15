# Midway overlay (macOS)

A round 🎪 button floats on your screen. Click it (or press ⌥Space) and it takes a screenshot, adds live game data if Dota provides it, and asks Claude with the `dota2-midway` skill. A small card appears next to the button:

```
Option A
 1. Point Booster      — Agh in 2 waves
 2. Aghanim's Scepter
Option B
 1. Blink Dagger       — if you keep dying
              1 2 3 4 5   ✕
```

Sometimes a yellow **Tip** line follows: one player tip from `skill/references/community-tips.md` (collected from r/DotA2) that fits your screen. Tips never override the picks. Option A is the best line, in order. Option B appears only when there's a real alternative. The card fades after 20 s (hover keeps it), and Option A's first pick is read aloud.

It only reads your screen. It never clicks or buys anything for you.

## Run
```bash
overlay/make-cert.sh   # once: stable signature, so Screen Recording stays allowed after rebuilds
overlay/build.sh && open overlay/build/Midway.app
```
1. Paste your Anthropic API key the first time it asks (console.anthropic.com → API Keys). It's saved in your macOS Keychain.
2. Click the button once and allow **Screen Recording** for Midway in System Settings → Privacy & Security. Then quit and reopen the app.
3. In Dota: Settings → Video → **Borderless Window**.
4. Live data (optional): in Steam, right-click Dota 2 → Properties → Launch Options and add `-gamestateintegration`. The app writes its config file into Dota's `cfg/gamestate_integration/` folder on first launch. It's unconfirmed whether custom games send this data; without it, the app reads everything from the screenshot.
5. **In game: click the button or press ⌥Space.** It reads your hero, teammates, difficulty, gold and the shop from the screen. If it reads hero or difficulty wrong, set it in the 🎪 menu bar menu; your setting wins until you set it back to Auto. Run memory resets after 30 minutes without an ask; **New run** in the menu resets it now.
6. Drag the button anywhere; it remembers the spot. It's green only while Dota is sending live data from a Midway game, grey otherwise, and spins while it reads.

## After each answer / run
- **Rate 1–5** at the bottom of the card. The screenshot, your ask and the answer are saved to `data/ratings/` (gitignored). Low ratings get reviewed and turned into fixes to the skill.
- **Review this run** (menu): you get 3 lessons for next time, appended to `data/run-reviews.md`.

## 🎪 menu bar menu
- Hero and difficulty override (Auto = read from screen)
- New run, Review this run
- Model: Sonnet 5.5 (default, cheaper) or Opus 5.5 (smarter, ~2× cost)
- Read answers aloud on/off
- Reinstall the GSI config
- Set API key

## Cost
The skill files (~140k tokens) are cached for 1 hour, written on your first ask: about $0.55 on Sonnet ($1.10 on Opus). After that, each ask costs about 2¢ on Sonnet (cache read + screenshot + answer). Nothing is sent at launch.
