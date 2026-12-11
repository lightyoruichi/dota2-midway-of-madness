# Overlay redesign: floating button + answer card (concept A)

## Why
The current panel (big button, hero/team/difficulty/note fields, light, review, rating row, long text) is cluttered and blocks the game. The user wants a glanceable answer: press, look, play.

## Goals
- One floating round button + ⌥Space. Both do the same thing: screenshot → advice.
- Answer card shows Option A (best line) and optional Option B (alternative), each 1–3 ordered picks.
- Nothing else on screen.

## Non-goals / anti-goals
- No fields or panels in view. No paragraphs of text on the card.
- No separate buy/souvenir/reroll hotkeys (the screenshot tells which screen it is).
- No change to run memory, caching, cost setup, GSI or ratings storage.

## Approaches
- A. Whisper card (picked): smallest footprint, fastest to read.
- B. Run coach sidebar: run timeline, but always covers part of the game.
- C. Pins on the game: fastest to read but unreliable outside fixed-layout screens; possible later add-on for souvenir picks.

## Design (user-approved)
- **Button**: ~44px round, floating, draggable, remembers position. Green while GSI reports a live Midway game, gray otherwise. Click = ⌥Space. Spins while reading.
- **Card** next to the button:
  ```
  Option A
   1. Point Booster      — Agh in 2 waves
   2. Aghanim's Scepter
  Option B
   1. Blink Dagger       — if you keep dying
                 1 2 3 4 5   ✕
  ```
  Optional grey reason ≤4 words per pick. Option B only if a real alternative exists. Fades after 20s; hover keeps it; ✕ closes; 1–5 = rating.
- **Read aloud**: Option A pick 1 only.
- **Menu bar 🎪**: hero/difficulty override, review run, model, read aloud, API key, reinstall GSI, quit.
- **Answer format** (prompt): first line `SEEN: hero | team | difficulty` (hidden), then `A: pick — reason | pick | pick` and optional `B: …`. Unparseable answers show as plain text.

## Builder's calls
- Card position flips left/right/up/down to stay on screen relative to the button.
- Errors (no key, API error) show in the card as one line.
