# Midway overlay (macOS)

A hotkey in Dota takes a screenshot, adds live game data if Dota provides it, and sends both to Claude along with the `dota2-midway` skill. The advice streams into a small panel on top of the game and is read aloud.

It only reads your screen. It never clicks or buys anything for you.

| Key | Asks |
|---|---|
| ⌥Space | full answer: role, pick, next buy, socket, reroll/save, skip |
| ⌥1 | what to buy next |
| ⌥2 | which souvenir or offer to pick |
| ⌥3 | reroll or save? |

## Run
```bash
overlay/make-cert.sh   # once: stable signature, so Screen Recording stays allowed after rebuilds
overlay/build.sh && open overlay/build/Midway.app
```
1. Paste your Anthropic API key the first time it asks (console.anthropic.com → API Keys). It's saved in your macOS Keychain.
2. Press ⌥Space once and allow **Screen Recording** for Midway in System Settings → Privacy & Security. Then quit and reopen the app.
3. In Dota: Settings → Video → **Borderless Window**.
4. Live data (optional): in Steam, right-click Dota 2 → Properties → Launch Options and add `-gamestateintegration`. The app writes its config file into Dota's `cfg/gamestate_integration/` folder on first launch. It's unconfirmed whether custom games send this data; without it, the app reads everything from the screenshot.
5. **In game: press ⌥Space or Advise me.** That's all. It reads your hero, teammates, difficulty, gold and the shop from the screen and fills those fields in the panel, so you can see what it read. If one is wrong, change it: your setting wins from the next press. Run memory resets on its own after 30 minutes without an ask; **New run** resets it now.
6. The light is green ("● Midway live") only while Dota is sending live data from a Midway game. Otherwise it's red.

## After each answer / run
- **Rate 1–5** under an answer. The screenshot, your ask and the answer are saved to `data/ratings/` (gitignored). Low ratings get reviewed and turned into fixes to the skill.
- **Review run**: put the result in the Note field ("lost at Cogliacci R14"), then press it. You get 3 lessons for next time, appended to `data/run-reviews.md`.

## 🎪 menu
- Model: Opus 5.5 (smarter) or Sonnet 5.5 (faster, cheaper)
- Read answers aloud on/off
- Auto-hide the panel after 25 s on/off
- Reinstall the GSI config
- Set API key

## Cost
All skill files (~95k tokens) are cached for 1 hour. The cache is loaded once at launch and again when you change hero or model: about $0.75 on Opus, less on Sonnet. After that, each ask costs about 2¢ for the cache read, plus the screenshot and the answer.
