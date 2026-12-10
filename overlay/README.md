# Midway overlay (macOS)

Press **⌥Space** in Dota. It takes a screenshot, sends it to Claude along with the `dota2-midway` skill, and shows what to buy, pick or skip in a small panel that floats on top of the game.

It only reads your screen. It never clicks or buys anything for you.

## Run
```bash
overlay/build.sh && open overlay/build/Midway.app
```
1. Paste your Anthropic API key the first time it asks (console.anthropic.com → API Keys). It's saved in your macOS Keychain. Change it later from the 🎪 menu-bar icon → Set API key.
2. Press ⌥Space once. macOS will ask for **Screen Recording** permission. Allow Midway in System Settings → Privacy & Security, then quit and reopen the app.
3. In Dota: Settings → Video → Display Mode → **Borderless Window**. The panel can't draw over exclusive fullscreen.
4. Once per run, set your hero, teammates and difficulty in the panel. Then press ⌥Space at any shop, Crumpy or NPC screen.

It uses `claude-opus-5-5` at low effort. The skill files are cached between calls, so each call after the first is cheaper. The skill is read from `~/.claude/skills/dota2-midway`.
