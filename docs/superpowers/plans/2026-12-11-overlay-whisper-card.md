# Overlay whisper card Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the overlay's panel with a floating round button (+ ⌥Space) and a small answer card showing Option A / Option B with 1–3 ordered picks each.

**Architecture:** Everything stays in `overlay/main.swift` (single-file app, existing pattern). Claude answers in a fixed line format; a pure parser turns it into options; two borderless `NSPanel`s draw the button and the card. Hero/team/difficulty become plain state with menu-bar overrides.

**Tech Stack:** Swift 6 (`-swift-version 5`), AppKit, Carbon hotkeys, existing Claude streaming code.

**Spec:** `docs/superpowers/specs/2026-12-11-overlay-whisper-card-design.md`

## Global Constraints
- Build: `overlay/build.sh` (runs `Midway --selftest`; checks use `precondition`, never `assert`).
- No change to `buildBody`, caching, run memory, GSI, ratings file format, or cost settings.
- One hotkey only: ⌥Space. Button click = same action.
- Card: fades after 20 s, hover keeps it, ✕ closes, 1–5 rates. Option B only when present. Reason ≤4 words, grey.
- Read aloud: Option A pick 1 only.
- Menu bar 🎪 holds: hero override, difficulty override, new run, review run, model, read aloud, reinstall GSI, API key, quit.

## Review Focus
- Claude ignores the format (prose, markdown bullets, `**A:**`): card must show the text plainly, never blank.
- Button saved at a position on a screen that's gone (monitor unplugged): button must come back on the main screen.
- Button near a screen edge: card must stay fully on screen.
- Click/⌥Space while an ask is running: ignored, no second request.
- Error (no key, 4xx, network): one line in the card, button stops spinning.

---

### Task 1: Answer format + parser

**Files:** Modify `overlay/main.swift` (replace `enum Mode`, add parser next to `parseSeen`; selftest block).

**Interfaces:**
- Produces: `struct Pick { let name: String; let why: String }`, `func parseOptions(_ text: String) -> [[Pick]]` (index 0 = Option A, 1 = Option B; `[]` when no `A:` line), `let answerFormat: String` (prompt text).

- [ ] **Step 1: Selftest cases** (in `--selftest`):
```swift
let o = parseOptions("A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart")
precondition(o.count == 2 && o[0].count == 3 && o[1].count == 2, "options shape")
precondition(o[0][0].name == "Point Booster" && o[0][0].why == "Agh in 2 waves" && o[0][1].why == "", "pick split")
precondition(parseOptions("**A:** Sange | Yasha").first?.count == 2, "markdown-wrapped label")
precondition(parseOptions("A: Sange").count == 1, "B optional")
precondition(parseOptions("Just buy Sange.").isEmpty, "prose → empty")
precondition(parseOptions("A: a|b|c|d").first?.count == 3, "max 3 picks")
```
- [ ] **Step 2:** `overlay/build.sh` → FAIL (`parseOptions` undefined).
- [ ] **Step 3: Implement.** Line-based: strip `*`, `-`, spaces; accept lines starting `A:`/`B:`; split on `|`, then each on `—` or ` - ` into name/why; trim; cap 3. `answerFormat` replaces `Mode.ask`:
  > `After the SEEN line, answer in exactly this format and nothing else:\nA: <pick> — <reason, max 4 words> | <pick> | <pick>\nB: <alternative pick> — <reason> | <pick>\nA is the best line, picks in the order to do them (buy, pick, socket, reroll or save). 1–3 picks per line. Add B only if there is a real alternative. Reasons optional. If the screen shows no decision, give the most useful next buy as A.`
- [ ] **Step 4:** `overlay/build.sh` → `ok heroes=31 …`.
- [ ] **Step 5:** Commit `Overlay: fixed A/B answer format + parser`.

### Task 2: State without the panel

**Files:** Modify `overlay/main.swift` — `App` properties, `applySeen`, `ask`, `review`, `rate`, `tick`, `buildMenu`, `registerHotkeys`, `newRun`; delete `buildPanel`, `save`, `heroPicked/diffPicked/teamEdited`, `toggle`, `toggleHide`, popups/fields/`output`/`status`/`liveLabel`/`rateRow`, `enum Mode`, ⌥1–3.

**Interfaces:**
- Produces on `App`: `var heroSel: Hero?`, `var team = ""`, `var diff = ""`, existing `heroManual/diffManual` (team is screen-only now), `func ask()`, `func show(_ c: CardContent)` (stub until Task 4: `log` it).
- `enum CardContent { case options([[Pick]]), text(String) }`.

- [ ] **Step 1:** Menu: submenus "Hero" (`Auto` + heroes, checkmark on current) and "Difficulty" (`Auto` + `difficulties`); picking sets value + manual flag (`Auto` clears flag). Keep the other items from the spec list; drop "Show / hide panel" and "Auto-hide".
- [ ] **Step 2:** `ask()` builds the same context as today using `heroSel/team/diff` (no note line) and `answerFormat`; `applySeen` writes the vars; `tick` sets `heroSel` from GSI (skip if `heroManual`).
- [ ] **Step 3:** `send` done path: `show(.options(o))` when `parseOptions(visible)` non-empty, else `show(.text(visible))`; errors → `show(.text(err))`; `say(o[0][0].name)` instead of the full text. Status/stats go to `log` only.
- [ ] **Step 4:** `overlay/build.sh` passes; launch, ⌥Space in front of any screen, `data/overlay.log` shows `ask … ok`.
- [ ] **Step 5:** Commit `Overlay: drop panel state, menu-bar overrides, single hotkey`.

### Task 3: Floating button

**Files:** Modify `overlay/main.swift` — new `final class OrbView: NSView` + `App.buildButton()`.

**Interfaces:**
- Produces: `App.orb: NSPanel`, `OrbView.live: Bool`, `OrbView.busy: Bool` (setters redraw), click → `App.shared.ask()`.

- [ ] **Step 1:** 44×44 borderless non-activating `NSPanel`, `.screenSaver` level, clear background, `canJoinAllSpaces/fullScreenAuxiliary`, frame autosave `MidwayOrb`. On launch, if its frame isn't inside any `NSScreen.screens` visible frame, place it at main screen top-right minus 60 pt.
- [ ] **Step 2:** `OrbView` draws a filled circle (green `live`, grey otherwise, 85% alpha) with 🎪 centred; `busy` adds a spinning `NSProgressIndicator` (`.spinning`, small) on top. `mouseDown/mouseDragged/mouseUp`: moved < 3 pt total = click, else move the window.
- [ ] **Step 3:** `tick` sets `live`; `send` sets `busy` true/false; screenshot hides orb and card (`alphaValue = 0`) and restores after.
- [ ] **Step 4:** `overlay/build.sh`; launch; drag button, relaunch → same spot; click → spinner then log `ask … ok`.
- [ ] **Step 5:** Commit `Overlay: floating draggable button`.

### Task 4: Answer card

**Files:** Modify `overlay/main.swift` — `App.card: NSPanel`, real `show(_ c: CardContent)`.

**Interfaces:** Consumes `CardContent`, `Pick`, `App.orb`, `rate(_:)` (tag 1–5, now reads `heroSel/team/diff`).

- [ ] **Step 1:** Borderless non-activating `NSPanel` with `NSVisualEffectView` (`.hudWindow`, corner radius 10). Content = vertical `NSStackView`: per option a 11 pt secondary label `Option A`/`Option B`, then rows `1. Name` (13 pt medium, white) + ` — why` (11 pt secondary). `.text` case: one wrapping label, max width 300. Bottom row: `1 2 3 4 5` mini buttons + `✕`. Width fits content, 220–320 pt.
- [ ] **Step 2:** Position: to the left of the orb if the orb is in the right half of its screen, else right; top aligned with orb; clamp to `visibleFrame`.
- [ ] **Step 3:** 20 s timer → `animator().alphaValue = 0` then `orderOut`; `NSTrackingArea` mouseEntered invalidates the timer, mouseExited restarts it; ✕ and a rating close it. While busy, card hidden.
- [ ] **Step 4:** `overlay/build.sh`; launch; ask on a shop screen → card shows A/B picks; move orb to each screen edge → card stays on screen; rate 4 → `ratings.jsonl` gains a row.
- [ ] **Step 5:** Update `overlay/README.md` (button, single hotkey, card, menu); install to `/Applications`; commit `Overlay: answer card`.
