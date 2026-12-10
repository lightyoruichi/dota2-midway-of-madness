// Midway overlay: press ⌥Space in Dota → screenshot → Claude (with the dota2-midway skill) → advice panel.
// Build: overlay/build.sh   Self-check: Midway.app/Contents/MacOS/Midway --selftest
import AppKit
import Carbon
import Security

// MARK: - Config

let model = "claude-opus-5-5"
let skillDir: URL = {
    let link = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/skills/dota2-midway")
    return link.resolvingSymlinksInPath()
}()
// ponytail: fixed core set (~30k tokens, cached). Big lookup files (souvenirs/items/game-update) stay out; hero file carries its own patch block.
let coreFiles = ["SKILL.md", "references/heroes.md", "references/run-flow.md", "references/souvenir-ratings.md",
                 "references/team-synergy.md", "references/team-stats.md", "references/known-bugs.md",
                 "references/augments.md", "references/strange-exchange.md"]
let difficulties = ["1 Clown", "2 Joker", "3 Jester", "4 Harlequin", "5 Puppet King", "6+ Insanity"]

func read(_ rel: String) -> String { (try? String(contentsOf: skillDir.appendingPathComponent(rel), encoding: .utf8)) ?? "" }

/// Lines from a heading until the next heading of the same or higher level.
func section(_ text: String, startsWith prefix: String) -> String {
    let lines = text.components(separatedBy: "\n")
    guard let i = lines.firstIndex(where: { $0.hasPrefix(prefix) }) else { return "" }
    let level = prefix.prefix(while: { $0 == "#" }).count
    var out = [lines[i]]
    for l in lines[(i + 1)...] {
        let h = l.prefix(while: { $0 == "#" }).count
        if h > 0 && h <= level && l.dropFirst(h).hasPrefix(" ") { break }
        out.append(l)
    }
    return out.joined(separator: "\n")
}

struct Hero { let name: String; let slug: String }
func heroes() -> [Hero] {
    let rx = try! NSRegularExpression(pattern: #"\| \[([^\]]+)\]\(heroes/([a-z-]+)\.md\)"#)
    let t = read("references/heroes.md")
    return rx.matches(in: t, range: NSRange(t.startIndex..., in: t)).map {
        Hero(name: String(t[Range($0.range(at: 1), in: t)!]), slug: String(t[Range($0.range(at: 2), in: t)!]))
    }.sorted { $0.name < $1.name }
}

func coreSystem() -> String {
    coreFiles.map { "<file path=\"\($0)\">\n\(read($0))\n</file>" }.joined(separator: "\n\n")
}

func heroBlock(_ h: Hero?) -> String {
    guard let h else { return "Hero: not set. Identify the hero from the screenshot (hero portrait / abilities) and use heroes.md." }
    let wb = section(read("references/winning-builds.md"), startsWith: "## \(h.name) ")
    let ts = section(read("references/team-stats.md"), startsWith: "### \(h.name)")
    return """
    <file path="references/heroes/\(h.slug).md">
    \(read("references/heroes/\(h.slug).md"))
    </file>
    <winning-builds hero="\(h.name)">
    \(wb.isEmpty ? "No win data for this hero." : wb)
    </winning-builds>
    \(ts.isEmpty ? "" : "<team-shifts>\n\(ts)\n</team-shifts>")
    """
}

// MARK: - Keychain

let kcService = "midway-overlay.anthropic-api-key"
func keychainGet() -> String? {
    if let env = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !env.isEmpty { return env }
    let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: kcService,
                            kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
    var out: AnyObject?
    guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
    return String(data: d, encoding: .utf8)
}
func keychainSet(_ v: String) {
    let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: kcService]
    SecItemDelete(base as CFDictionary)
    var add = base; add[kSecValueData as String] = Data(v.utf8)
    SecItemAdd(add as CFDictionary, nil)
}

// MARK: - Screenshot

/// Main display → JPEG, long edge ≤1568 px (larger gets downscaled by the API anyway and costs more).
func screenshot() throws -> Data {
    let path = NSTemporaryDirectory() + "midway-shot.jpg"
    try? FileManager.default.removeItem(atPath: path)
    for (exe, args) in [("/usr/sbin/screencapture", ["-x", "-m", "-t", "jpg", path]),
                        ("/usr/bin/sips", ["-Z", "1568", "-s", "formatOptions", "70", path])] {
        let p = Process(); p.executableURL = URL(fileURLWithPath: exe); p.arguments = args
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try p.run(); p.waitUntilExit()
    }
    let d = try Data(contentsOf: URL(fileURLWithPath: path))
    guard d.count > 20_000 else { throw NSError(domain: "Midway", code: 1, userInfo: [NSLocalizedDescriptionKey:
        "Screenshot is blank. Allow Screen Recording for Midway in System Settings → Privacy & Security, then relaunch it."]) }
    return d
}

// MARK: - Claude API (raw HTTPS: no official Swift SDK)

func buildBody(image: Data, hero: Hero?, team: String, difficulty: String, note: String) -> [String: Any] {
    let ask = """
    This is a screenshot of my Dota 2 Midway of Madness screen right now.
    Hero: \(hero?.name ?? "identify from screenshot"). Teammates: \(team.isEmpty ? "unknown" : team). Difficulty: \(difficulty).
    \(note.isEmpty ? "" : "Note: \(note)")
    Read gold, round, lives, items, souvenirs and whatever is on offer (shop / Crumpy / NPC / Sideshow) from the screenshot.
    Answer using the skill's answer shape (ROLE / PICK / NEXT BUY / SOCKET / REROLL-SAVE / SKIP), only lines that apply, max 8 lines, no preamble.
    If the screenshot doesn't show a decision (mid-fight, loading), give the one most useful tip for this hero right now.
    """
    return [
        "model": model,
        "max_tokens": 4000,
        "output_config": ["effort": "low"],   // fast; Opus 5.5 can't disable thinking, effort is the knob
        "fallbacks": "default",                // server-side refusal fallback
        "system": [
            ["type": "text", "text": "You are the dota2-midway build advisor. The user is mid-game; be terse. Skill files follow.\n\n" + coreSystem(),
             "cache_control": ["type": "ephemeral"]],
            ["type": "text", "text": heroBlock(hero), "cache_control": ["type": "ephemeral"]],
        ],
        "messages": [["role": "user", "content": [
            ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": image.base64EncodedString()]],
            ["type": "text", "text": ask],
        ]]],
    ]
}

func callClaude(key: String, body: [String: Any]) async throws -> (String, String) {
    var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!, timeoutInterval: 120)
    req.httpMethod = "POST"
    req.setValue(key, forHTTPHeaderField: "x-api-key")
    req.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
    req.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
    req.setValue("application/json", forHTTPHeaderField: "content-type")
    req.httpBody = try JSONSerialization.data(withJSONObject: body)
    let (data, resp) = try await URLSession.shared.data(for: req)
    let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    if let http = resp as? HTTPURLResponse, http.statusCode != 200 {
        let msg = (j["error"] as? [String: Any])?["message"] as? String ?? String(data: data, encoding: .utf8) ?? "?"
        throw NSError(domain: "Midway", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "API \(http.statusCode): \(msg)"])
    }
    if j["stop_reason"] as? String == "refusal" { return ("Claude declined this one. Try again or add a note.", "") }
    let text = (j["content"] as? [[String: Any]] ?? []).filter { $0["type"] as? String == "text" }
        .compactMap { $0["text"] as? String }.joined(separator: "\n")
    let u = j["usage"] as? [String: Any] ?? [:]
    let stats = "in \(u["input_tokens"] ?? 0) · cached \(u["cache_read_input_tokens"] ?? 0) · out \(u["output_tokens"] ?? 0)"
    return (text.isEmpty ? "(empty answer)" : text, stats)
}

// MARK: - UI

final class App: NSObject, NSApplicationDelegate {
    static var shared: App!
    var panel: NSPanel!
    let output = NSTextView()
    let status = NSTextField(labelWithString: "⌥Space to ask")
    let heroPop = NSPopUpButton()
    let diffPop = NSPopUpButton()
    let team = NSTextField()
    let note = NSTextField()
    var item: NSStatusItem!
    var heroList: [Hero] = []
    var busy = false
    let d = UserDefaults.standard

    func applicationDidFinishLaunching(_ n: Notification) {
        heroList = heroes()
        buildPanel()
        buildMenu()
        registerHotkey()
        if keychainGet() == nil { askForKey() }
    }

    func buildPanel() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 440, height: 330),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel, .hudWindow],
                        backing: .buffered, defer: false)
        panel.title = "Midway"
        panel.level = .screenSaver                       // above borderless-window games
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true              // typing in fields works; Ask never steals focus from Dota
        panel.setFrameAutosaveName("MidwayPanel")

        heroPop.addItem(withTitle: "Hero: auto")
        heroPop.addItems(withTitles: heroList.map(\.name))
        heroPop.selectItem(withTitle: d.string(forKey: "hero") ?? "Hero: auto")
        diffPop.addItems(withTitles: difficulties)
        diffPop.selectItem(withTitle: d.string(forKey: "difficulty") ?? "3 Jester")
        team.placeholderString = "Teammates: LC, Largo, Sniper"
        team.stringValue = d.string(forKey: "team") ?? ""
        note.placeholderString = "Note (optional): e.g. saving for Daedalus"
        let ask = NSButton(title: "Ask ⌥Space", target: self, action: #selector(askAction))
        for c in [heroPop, diffPop] as [NSControl] { c.target = self; c.action = #selector(save) }
        team.target = self; team.action = #selector(save)

        output.isEditable = false
        output.drawsBackground = false
        output.font = .systemFont(ofSize: 13)
        output.textColor = .white
        output.string = "Set your hero, teammates and difficulty once per run.\nIn a shop / Crumpy / NPC screen, press ⌥Space."
        let scroll = NSScrollView(); scroll.documentView = output; scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        output.autoresizingMask = [.width]
        status.font = .systemFont(ofSize: 10); status.textColor = .secondaryLabelColor

        let row1 = NSStackView(views: [heroPop, diffPop, ask])
        let stack = NSStackView(views: [row1, team, note, scroll, status])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        for v in [team, note, scroll] { v.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -16).isActive = true }
        scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 150).isActive = true
        panel.contentView = stack
        if d.string(forKey: "NSWindow Frame MidwayPanel") == nil, let s = NSScreen.main?.visibleFrame {
            panel.setFrameTopLeftPoint(NSPoint(x: s.maxX - 460, y: s.maxY - 20))
        }
        panel.orderFrontRegardless()
    }

    func buildMenu() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🎪"
        let m = NSMenu()
        m.addItem(withTitle: "Ask now (⌥Space)", action: #selector(askAction), keyEquivalent: "")
        m.addItem(withTitle: "Show / hide panel", action: #selector(toggle), keyEquivalent: "")
        m.addItem(withTitle: "Set API key…", action: #selector(askForKey), keyEquivalent: "")
        m.addItem(.separator())
        m.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for i in m.items { i.target = i.action == #selector(NSApplication.terminate(_:)) ? NSApp : self }
        item.menu = m
    }

    func registerHotkey() {
        var ref: EventHotKeyRef?
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), EventHotKeyID(signature: 0x4D49_4457, id: 1),
                            GetApplicationEventTarget(), 0, &ref)
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { App.shared.askAction() }; return noErr
        }, 1, &spec, nil, nil)
    }

    @objc func save() {
        d.set(heroPop.titleOfSelectedItem, forKey: "hero")
        d.set(diffPop.titleOfSelectedItem, forKey: "difficulty")
        d.set(team.stringValue, forKey: "team")
    }

    @objc func toggle() { panel.isVisible ? panel.orderOut(nil) : panel.orderFrontRegardless() }

    @objc func askForKey() {
        let a = NSAlert()
        a.messageText = "Anthropic API key"
        a.informativeText = "Stored in your macOS Keychain. Get one at console.anthropic.com → API Keys."
        let f = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
        a.accessoryView = f
        a.addButton(withTitle: "Save"); a.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if a.runModal() == .alertFirstButtonReturn, !f.stringValue.isEmpty { keychainSet(f.stringValue.trimmingCharacters(in: .whitespaces)) }
    }

    @objc func askAction() {
        guard !busy else { return }
        guard let key = keychainGet() else { askForKey(); return }
        save()
        busy = true
        panel.orderFrontRegardless()
        status.stringValue = "📸 capturing…"
        let hero = heroList.first { $0.name == heroPop.titleOfSelectedItem }
        let (t, df, nt) = (team.stringValue, diffPop.titleOfSelectedItem ?? "", note.stringValue)
        let started = Date()
        Task.detached {
            let result: (String, String)
            do {
                // hide our own panel from the shot
                await MainActor.run { App.shared.panel.alphaValue = 0 }
                let img = try screenshot()
                await MainActor.run { App.shared.panel.alphaValue = 1; App.shared.status.stringValue = "🤔 thinking…" }
                result = try await callClaude(key: key, body: buildBody(image: img, hero: hero, team: t, difficulty: df, note: nt))
            } catch {
                result = ("⚠️ \(error.localizedDescription)", "")
            }
            await MainActor.run {
                let a = App.shared!
                a.panel.alphaValue = 1
                a.output.string = result.0
                a.status.stringValue = String(format: "%.1fs · ", Date().timeIntervalSince(started)) + result.1 + " · ⌥Space again"
                a.busy = false
            }
        }
    }
}

// MARK: - Entry

if CommandLine.arguments.contains("--selftest") {
    let hs = heroes()
    assert(hs.count >= 31, "heroes.md not parsed: \(hs.count) (skill dir \(skillDir.path))")
    let sniper = hs.first { $0.name == "Sniper" }
    assert(sniper != nil)
    let hb = heroBlock(sniper)
    assert(hb.contains("Training Scope") && hb.contains("winning-builds"), "hero block incomplete")
    let body = buildBody(image: Data([0xFF, 0xD8]), hero: sniper, team: "LC", difficulty: "3 Jester", note: "")
    let json = try! JSONSerialization.data(withJSONObject: body)
    let sys = (body["system"] as! [[String: Any]]).map { ($0["text"] as! String).count }
    assert(sys[0] > 50_000, "core system too small")
    print("ok heroes=\(hs.count) core=\(sys[0]) chars hero=\(sys[1]) chars body=\(json.count) bytes skill=\(skillDir.path)")
    exit(0)
}

let app = NSApplication.shared
App.shared = App()
app.delegate = App.shared
app.setActivationPolicy(.accessory)
app.run()
