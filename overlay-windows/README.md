# Midway for Windows (beta)

The Windows version of [Midway for Mac](../overlay/README.md): the same floating button, the same answers, the same game knowledge. One file, `Midway.exe`, for Windows 10 (1903 or later) and 11. Nothing else to install.

<img src="../docs/images/windows.png" width="480" alt="The green button and an answer card over a full-screen test window on Windows">

> **Beta: not tried with Dota itself yet.** Every change is tested on real Windows machines against a stand-in full-screen game: button, shortcut, screenshot, card, live data, menu and key storage. If something breaks in Dota, open an issue and attach `overlay.log` (see below).

## Set up
1. Download `Midway.exe` from the [latest release](https://github.com/lightyoruichi/dota2-midway-of-madness/releases/latest) and run it. It isn't code-signed, so Windows shows "Windows protected your PC": choose **More info → Run anyway**.
2. Paste your Anthropic API key when asked. It's stored encrypted for your Windows account. To look around first without a key, run `Midway.exe --demo`: it shows a sample answer and sends nothing.
3. In Dota: Settings → Video → Display Mode → **Borderless Window**. In exclusive full screen, the button can't show over the game and the screenshot comes out black.
4. Optional, for live game data: in Steam, right-click Dota 2 → Properties → Launch Options, add `-gamestateintegration`, and restart Dota.

## Use it
- Press **Alt+Space** or click the button. If another app already uses Alt+Space (PowerToys Run does), Midway uses **Ctrl+Shift+Space** and tells you.
- **Green** button: live data from a Midway game. **Grey**: no live data; the screenshot still works.
- Drag the button to move it. **Right-click** it (or the tray icon) for the menu: hero, difficulty, new run, review, model, read aloud, API key, quit.
- The card fades after 20 s. Hover keeps it, ✕ closes it, **1–5** rates the answer.

It screenshots the display Dota is on. It only reads your screen: it never clicks, types or buys anything in the game.

## Differences from the Mac app
- Reading answers aloud is off until you turn it on in the menu.
- Log, ratings and run reviews go in `%LOCALAPPDATA%\Midway` (menu → Open log and ratings folder).

Cost and models are the same: see [Cost](../README.md#cost) and [Privacy](../README.md#privacy) in the main README.

## Build from source
Needs the .NET SDK, on Windows, macOS or Linux:

```bash
dotnet build overlay-windows -c Release   # → overlay-windows/build/Midway.exe
```

It's one C# file (`Midway.cs`, Windows Forms on .NET Framework 4.8, which Windows already includes). The build puts `skill/` inside the exe; if `%USERPROFILE%\.claude\skills\dota2-midway` exists, the app uses that instead.

Checks, on Windows: `Midway.exe --selftest` (parsers, skill, request), `Midway.exe --cardpng card.png` (draws a sample card), and `test.ps1` (the whole app against a fake full-screen game; no real key needed). `.github/workflows/windows.yml` runs all three on GitHub when this folder or the skill is pushed.
