// Midway overlay: hotkey in Dota → screenshot (+ live GSI data) → Claude with the dota2-midway skill → streamed advice panel.
// ⌥Space full answer · ⌥1 buy · ⌥2 souvenir pick · ⌥3 reroll or save.   Build: overlay/build.sh   Check: Midway --selftest
import AppKit
import Carbon
import Network
import Security

// MARK: - Config

let models = ["claude-opus-5-5": "Opus 5.5 (smarter)", "claude-sonnet-5-5": "Sonnet 5.5 (faster, cheaper)"]
let difficulties = ["1 Clown", "2 Joker", "3 Jester", "4 Harlequin", "5 Puppet King", "6+ Insanity"]
let gsiPort: UInt16 = 3070
let maxHistory = 20   // ponytail: 10 asks per run memory, then auto-reset; add summarise-and-carry if runs feel amnesic
let skillDir = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent(".claude/skills/dota2-midway").resolvingSymlinksInPath()
let dotaCfg = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Steam/steamapps/common/dota 2 beta/game/dota/cfg")

/// Ratings + run reviews land in the project's gitignored data/ folder.
let ratingsDir = skillDir.deletingLastPathComponent().appendingPathComponent("data/ratings")

func appendFile(_ url: URL, _ text: String) {
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(Data(text.utf8)); try? h.close() }
    else { try? text.write(to: url, atomically: true, encoding: .utf8) }
}

/// Dota internal hero name (npc_dota_hero_x) → our hero file.
let gsiAlias = ["shredder": "timbersaw", "windrunner": "windranger", "bex": "bex-and-bogg"]
func heroFor(gsi: String, in list: [Hero]) -> Hero? {
    let raw = gsi.replacingOccurrences(of: "npc_dota_hero_", with: "")
    let slug = gsiAlias[raw] ?? raw.replacingOccurrences(of: "_", with: "-")
    return list.first { $0.slug == slug }
}

func log(_ s: String) {
    appendFile(ratingsDir.deletingLastPathComponent().appendingPathComponent("overlay.log"), "\(ISO8601DateFormatter().string(from: Date())) \(s)\n")
}

func read(_ rel: String) -> String { (try? String(contentsOf: skillDir.appendingPathComponent(rel), encoding: .utf8)) ?? "" }

/// Text of the "## <prefix>…" section up to the next "## " heading ("" if absent).
func section(_ t: String, _ prefix: String) -> String {
    guard let r = t.range(of: "\n## " + prefix) else { return "" }
    let rest = t[r.upperBound...]
    return "## " + prefix + (rest.range(of: "\n## ").map { String(rest[..<$0.lowerBound]) } ?? String(rest))
}

/// SKILL.md + reference files, cached for 1h. Trimmed for cost (~25% smaller):
/// ponytail: dropped community-notes (low value) and mode-guide (run-flow overrides it); other heroes'
/// exclusive souvenirs (already in each hero file) and per-hero winning-builds sections (sent with heroBlock).
let skipRefs: Set<String> = ["community-notes.md", "mode-guide.md"]
func coreSystem() -> String {
    let refs = ((try? FileManager.default.contentsOfDirectory(atPath: skillDir.appendingPathComponent("references").path)) ?? [])
        .filter { $0.hasSuffix(".md") && !skipRefs.contains($0) }.sorted().map { "references/\($0)" }
    return (["SKILL.md"] + refs).map { f -> String in
        var t = read(f)
        if f.hasSuffix("/souvenirs.md") { t = t.replacingOccurrences(of: section(t, "Exclusive"), with: "## Exclusive\nIn each hero's file (sent with the hero).") }
        if f.hasSuffix("/winning-builds.md"), let r = t.range(of: "\n## ", range: t.range(of: "## Room pool")!.upperBound..<t.endIndex) {
            t = String(t[..<r.lowerBound]) + "\n\nPer-hero sections: sent with the hero's file."
        }
        return "<file path=\"\(f)\">\n\(t)\n</file>"
    }.joined(separator: "\n\n")
}

struct Hero { let name: String; let slug: String }
func heroes() -> [Hero] {
    let rx = try! NSRegularExpression(pattern: #"\| \[([^\]]+)\]\(heroes/([a-z-]+)\.md\)"#)
    let t = read("references/heroes.md")
    return rx.matches(in: t, range: NSRange(t.startIndex..., in: t)).map {
        Hero(name: String(t[Range($0.range(at: 1), in: t)!]), slug: String(t[Range($0.range(at: 2), in: t)!]))
    }.sorted { $0.name < $1.name }
}

func heroBlock(_ h: Hero?) -> String {
    guard let h else { return "Hero: not set. Identify the hero from the screenshot or live data and use heroes.md." }
    let wb = section(read("references/winning-builds.md"), h.name + " — ")
    return "<file path=\"references/heroes/\(h.slug).md\">\n\(read("references/heroes/\(h.slug).md"))\n</file>"
        + (wb.isEmpty ? "" : "\n\n<file path=\"references/winning-builds.md (\(h.name) section)\">\n\(wb)\n</file>")
}

enum Mode: Int { case full = 1, buy, souvenir, reroll
    var ask: String {
        switch self {
        case .full: return "Answer in the skill's shape (ROLE / PICK / NEXT BUY / SOCKET / REROLL-SAVE / SKIP), only lines that apply, max 8 lines."
        case .buy: return "Only: what to buy next with my gold, and what to save for. Max 3 lines."
        case .souvenir: return "Only: which souvenir/augment/offer on screen to pick and why, plus the runner-up. Max 3 lines."
        case .reroll: return "Only: reroll or save gold? One line answer, one line reason."
        }
    }
}

/// First answer line "SEEN: hero | teammates | difficulty" → fields. Hidden from the panel.
func parseSeen(_ text: String) -> (hero: String, team: String, diff: String)? {
    guard let first = text.components(separatedBy: "\n").first, first.hasPrefix("SEEN:") else { return nil }
    let p = first.dropFirst(5).components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
    return p.count == 3 ? (p[0], p[1], p[2]) : nil
}
/// Answer without the SEEN line (empty while that line is still streaming).
func visible(_ text: String) -> String {
    guard text.hasPrefix("SEEN") || "SEEN:".hasPrefix(text) else { return text }
    guard let nl = text.firstIndex(of: "\n") else { return "" }
    return String(text[text.index(after: nl)...]).trimmingCharacters(in: .newlines)
}

struct Pick { let name: String; let why: String }

/// "A: pick — why | pick | pick" / "B: …" lines → [Option A picks, Option B picks]. [] when there is no A line.
func parseOptions(_ text: String) -> [[Pick]] {
    var out: [String: [Pick]] = [:]
    for raw in text.components(separatedBy: "\n") {
        let l = raw.replacingOccurrences(of: "*", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "-•# ").union(.whitespaces))
        guard l.count > 2, let label = l.first.map(String.init), label == "A" || label == "B", l.dropFirst().hasPrefix(":") else { continue }
        out[label] = l.dropFirst(2).components(separatedBy: "|").prefix(3).compactMap { part in
            let p = part.components(separatedBy: " — ").count > 1 ? part.components(separatedBy: " — ") : part.components(separatedBy: " - ")
            let name = p[0].trimmingCharacters(in: .whitespaces)
            return name.isEmpty ? nil : Pick(name: name, why: p.dropFirst().joined(separator: " — ").trimmingCharacters(in: .whitespaces))
        }
    }
    guard let a = out["A"], !a.isEmpty else { return [] }
    return [a] + (out["B"].map { $0.isEmpty ? [] : [$0] } ?? [])
}

let answerFormat = """
After the SEEN line, answer in exactly this format and nothing else:
A: <pick> — <reason, max 4 words> | <pick> | <pick>
B: <alternative pick> — <reason> | <pick>
A is the best line, picks in the order to do them (buy, pick, socket, reroll or save). 1–3 picks per line. Add B only if there is a real alternative. Reasons optional. If the screen shows no decision, give the most useful next buy as A.
"""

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

// MARK: - Dota Game State Integration (localhost only)

enum GSI {
    static let lock = NSLock()
    static var latest: [String: Any]?
    static var at = Date.distantPast
    static var listener: NWListener?

    static func installConfig() -> String {
        guard FileManager.default.fileExists(atPath: dotaCfg.path) else { return "Dota cfg folder not found" }
        let dir = dotaCfg.appendingPathComponent("gamestate_integration")
        let file = dir.appendingPathComponent("gamestate_integration_midway.cfg")
        let cfg = """
        "Midway Overlay"
        {
            "uri"       "http://127.0.0.1:\(gsiPort)/"
            "timeout"   "5.0"
            "buffer"    "0.5"
            "throttle"  "1.0"
            "heartbeat" "10.0"
            "data" { "provider" "1" "map" "1" "player" "1" "hero" "1" "abilities" "1" "items" "1" }
        }
        """
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        do { try cfg.write(to: file, atomically: true, encoding: .utf8); return "GSI config installed" }
        catch { return "GSI install failed: \(error.localizedDescription)" }
    }

    static func start() {
        let p = NWParameters.tcp
        p.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: gsiPort)!)
        guard let l = try? NWListener(using: p) else { return }
        l.newConnectionHandler = { c in c.start(queue: .global()); receive(c, Data()) }
        l.start(queue: .global())
        listener = l
    }

    static func receive(_ c: NWConnection, _ buf: Data) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { d, _, done, err in
            var b = buf; if let d { b.append(d) }
            if let r = b.range(of: Data("\r\n\r\n".utf8)) {
                let head = String(decoding: b[..<r.lowerBound], as: UTF8.self).lowercased()
                let len = head.components(separatedBy: "\r\n").first { $0.hasPrefix("content-length:") }
                    .flatMap { Int($0.dropFirst(15).trimmingCharacters(in: .whitespaces)) } ?? 0
                let body = b[r.upperBound...]
                if body.count >= len {
                    if let j = try? JSONSerialization.jsonObject(with: body.prefix(len)) as? [String: Any] {
                        lock.lock(); latest = j; at = Date(); lock.unlock()
                    }
                    c.send(content: Data("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8),
                           completion: .contentProcessed { _ in c.cancel() })
                    return
                }
            }
            if done || err != nil || b.count > 4 << 20 { c.cancel(); return }
            receive(c, b)
        }
    }

    static var loggedMap = ""
    /// Hero internal name, only while Dota is sending fresh data from a Midway (dark_carnival) game; else nil.
    static func heroName() -> String? {
        lock.lock(); defer { lock.unlock() }
        guard let j = latest, Date().timeIntervalSince(at) < 20, isMidway(j) else { return nil }
        return (j["hero"] as? [String: Any])?["name"] as? String ?? "?"
    }
    /// Is the GSI payload from Midway? Checks the map block (name / customgamename) for the addon name.
    static func isMidway(_ j: [String: Any]) -> Bool {
        let m = String(describing: j["map"] ?? "").lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
        if m != loggedMap { loggedMap = m; log("gsi map: \(m.prefix(300))") }   // learn real field values from a live game
        return m.contains("dark_carnival") || m.contains("midway")
    }

    /// Fresh (<20 s) live data as one line, or nil.
    static func summary() -> String? {
        lock.lock(); defer { lock.unlock() }
        guard let j = latest, Date().timeIntervalSince(at) < 20 else { return nil }
        return summarize(j)
    }
}

func summarize(_ j: [String: Any]) -> String? {
    var parts: [String] = []
    let hero = j["hero"] as? [String: Any] ?? [:]
    if let n = hero["name"] as? String { parts.append("hero \(n.replacingOccurrences(of: "npc_dota_hero_", with: "")) L\(hero["level"] ?? "?")") }
    if let p = j["player"] as? [String: Any], let g = p["gold"] { parts.append("gold \(g)") }
    if let items = j["items"] as? [String: Any] {
        let names = items.keys.sorted().compactMap { k -> String? in
            guard let n = (items[k] as? [String: Any])?["name"] as? String, n != "empty" else { return nil }
            return (k.hasPrefix("stash") ? "stash:" : "") + n.replacingOccurrences(of: "item_", with: "")
        }
        if !names.isEmpty { parts.append("items " + names.joined(separator: ", ")) }
    }
    if let a = j["abilities"] as? [String: Any] {
        let ab = a.keys.sorted().compactMap { k -> String? in
            guard let d = a[k] as? [String: Any], let n = d["name"] as? String else { return nil }
            return "\(n) \(d["level"] ?? 0)"
        }
        if !ab.isEmpty { parts.append("abilities " + ab.joined(separator: ", ")) }
    }
    if let m = j["map"] as? [String: Any], let t = m["clock_time"] as? Int { parts.append("clock \(t / 60):\(String(format: "%02d", abs(t % 60)))") }
    return parts.isEmpty ? nil : parts.joined(separator: " · ")
}

// MARK: - Screenshot

/// Main display → JPEG, long edge ≤1568 px.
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

func buildBody(model: String, messages: [[String: Any]], stream: Bool, maxTokens: Int) -> [String: Any] {
    var b: [String: Any] = [
        "model": model,
        "max_tokens": maxTokens,
        "output_config": ["effort": "low"],   // thinking stays adaptive (can't be disabled); low effort = fast
        // safety net: a thinking block whose prefix no longer matches is dropped instead of a 400
        "thinking": ["type": "adaptive", "block_binding": ["prefix_mismatch_behavior": "drop_block"]],
        "fallbacks": "default",
        "system": [
            ["type": "text", "text": "You are the dota2-midway build advisor. The user is mid-game: be terse, no preamble. This conversation is one run; remember earlier buys and picks. Skill files follow.\n\n" + coreSystem(),
             "cache_control": ["type": "ephemeral", "ttl": "1h"]],
        ],
        "messages": messages,
    ]
    if stream { b["stream"] = true; b["cache_control"] = ["type": "ephemeral"] }   // auto breakpoint walks with the run
    return b
}

func request(key: String, body: [String: Any]) throws -> URLRequest {
    var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!, timeoutInterval: 120)
    req.httpMethod = "POST"
    req.setValue(key, forHTTPHeaderField: "x-api-key")
    req.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
    req.setValue("server-side-fallback-2026-07-01,thinking-binding-controls-2026-08-01", forHTTPHeaderField: "anthropic-beta")
    req.setValue("application/json", forHTTPHeaderField: "content-type")
    req.httpBody = try JSONSerialization.data(withJSONObject: body)
    return req
}

func apiError(_ code: Int, _ data: Data) -> NSError {
    let j = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    let msg = (j?["error"] as? [String: Any])?["message"] as? String ?? String(decoding: data, as: UTF8.self)
    return NSError(domain: "Midway", code: code, userInfo: [NSLocalizedDescriptionKey: "API \(code): \(msg)"])
}

/// Rebuilds the assistant message from SSE events, keeping thinking blocks + signatures intact for replay.
struct StreamAcc {
    var blocks: [[String: Any]] = []
    var usage: [String: Any] = [:]
    var stop: String?
    var text: String { blocks.filter { $0["type"] as? String == "text" }.compactMap { $0["text"] as? String }.joined() }

    /// Feed one SSE line; returns visible text added.
    mutating func feed(_ line: String) throws -> String {
        guard line.hasPrefix("data:"), let d = line.dropFirst(5).trimmingCharacters(in: .whitespaces).data(using: .utf8),
              let e = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return "" }
        switch e["type"] as? String {
        case "message_start":
            usage = ((e["message"] as? [String: Any])?["usage"] as? [String: Any]) ?? [:]
        case "content_block_start":
            if let b = e["content_block"] as? [String: Any] { blocks.append(b) }
        case "content_block_delta":
            guard let i = e["index"] as? Int, i < blocks.count, let dl = e["delta"] as? [String: Any] else { return "" }
            switch dl["type"] as? String {
            case "text_delta": let t = dl["text"] as? String ?? ""; blocks[i]["text"] = (blocks[i]["text"] as? String ?? "") + t; return t
            case "thinking_delta": blocks[i]["thinking"] = (blocks[i]["thinking"] as? String ?? "") + (dl["thinking"] as? String ?? "")
            case "signature_delta": blocks[i]["signature"] = dl["signature"]
            default: break
            }
        case "message_delta":
            stop = (e["delta"] as? [String: Any])?["stop_reason"] as? String ?? stop
            for (k, v) in (e["usage"] as? [String: Any]) ?? [:] { usage[k] = v }
        case "error":
            let m = (e["error"] as? [String: Any])?["message"] as? String ?? "stream error"
            throw NSError(domain: "Midway", code: 2, userInfo: [NSLocalizedDescriptionKey: m])
        default: break
        }
        return ""
    }
}

// MARK: - UI

final class App: NSObject, NSApplicationDelegate {
    static var shared: App!
    var panel: NSPanel!
    var output: NSTextView!
    let status = NSTextField(labelWithString: "⌥Space ask · ⌥1 buy · ⌥2 pick · ⌥3 reroll")
    let heroPop = NSPopUpButton()
    let diffPop = NSPopUpButton()
    let team = NSTextField()
    let note = NSTextField()
    let liveLabel = NSTextField(labelWithString: "● not in Midway")
    var rateRow = NSStackView()
    var item: NSStatusItem!
    var heroList: [Hero] = []
    var history: [[String: Any]] = []
    var busy = false
    var hideTimer: Timer?
    var speech: Process?
    let d = UserDefaults.standard

    var model: String { d.string(forKey: "model") ?? "claude-sonnet-5-5" }
    var speak: Bool { d.object(forKey: "speak") as? Bool ?? true }
    var autoHide: Bool { d.object(forKey: "autoHide") as? Bool ?? true }
    var hero: Hero? { heroList.first { $0.name == heroPop.titleOfSelectedItem } }

    func applicationDidFinishLaunching(_ n: Notification) {
        heroList = heroes()
        buildPanel()
        buildMenu()
        registerHotkeys()
        GSI.start()
        if !FileManager.default.fileExists(atPath: dotaCfg.appendingPathComponent("gamestate_integration/gamestate_integration_midway.cfg").path) {
            status.stringValue = GSI.installConfig()
        }
        if keychainGet() == nil { askForKey() }
        status.stringValue = "ready · ⌥Space ask · ⌥1 buy · ⌥2 pick · ⌥3 reroll"
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in App.shared.tick() }
    }

    func buildPanel() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 380, height: 300),
                        styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel, .hudWindow],
                        backing: .buffered, defer: false)
        panel.title = "Midway"
        panel.level = .screenSaver
        panel.alphaValue = 0.88
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.setFrameAutosaveName("MidwayPanel")

        heroPop.addItem(withTitle: "Hero: auto")
        heroPop.addItems(withTitles: heroList.map(\.name))
        diffPop.addItem(withTitle: "Difficulty: auto")
        diffPop.addItems(withTitles: difficulties)
        team.placeholderString = "Teammates: auto (read from screen)"
        note.placeholderString = "Note (optional): saving for Daedalus"
        heroPop.target = self; heroPop.action = #selector(heroPicked)
        diffPop.target = self; diffPop.action = #selector(diffPicked)
        team.target = self; team.action = #selector(teamEdited)
        let big = NSButton(title: "Advise me", target: self, action: #selector(askFull))
        big.toolTip = "⌥Space"; big.controlSize = .large; big.font = .boldSystemFont(ofSize: 14); big.bezelColor = .systemGreen
        let fresh = NSButton(title: "New run", target: self, action: #selector(newRun))
        for c in [heroPop, diffPop, fresh] as [NSControl] { c.controlSize = .small; c.font = .systemFont(ofSize: 11) }
        for f in [team, note] { f.controlSize = .small; f.font = .systemFont(ofSize: 11) }

        let scroll = NSTextView.scrollableTextView()   // sized text view; a bare NSTextView() has zero width
        scroll.drawsBackground = false
        output = scroll.documentView as? NSTextView
        output.isEditable = false
        output.drawsBackground = false
        output.font = .systemFont(ofSize: 12)
        output.textColor = .white
        output.string = "In game, press ⌥Space (or Advise me). It reads your screen and tells you what to do.\nHero, team and difficulty are read from the screen; set them only to override."
        status.font = .systemFont(ofSize: 9); status.textColor = .secondaryLabelColor

        let reviewB = NSButton(title: "Review run", target: self, action: #selector(review))
        reviewB.controlSize = .small; reviewB.font = .systemFont(ofSize: 11)
        liveLabel.font = .systemFont(ofSize: 10); liveLabel.textColor = .systemRed
        let rateL = NSTextField(labelWithString: "Rate:"); rateL.font = .systemFont(ofSize: 10)
        let stars = (1...5).map { n -> NSButton in
            let b = NSButton(title: "\(n)", target: self, action: #selector(rate(_:))); b.tag = n
            b.controlSize = .mini; b.font = .systemFont(ofSize: 10); return b
        }
        rateRow = NSStackView(views: [rateL] + stars); rateRow.spacing = 2; rateRow.isHidden = true
        let row1 = NSStackView(views: [heroPop, diffPop, fresh]); row1.spacing = 4
        let row2 = NSStackView(views: [liveLabel, reviewB]); row2.spacing = 6
        let stack = NSStackView(views: [big, row1, row2, team, note, scroll, rateRow, status])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 4
        stack.edgeInsets = NSEdgeInsets(top: 6, left: 6, bottom: 6, right: 6)
        for v in [big, team, note, scroll] { v.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -12).isActive = true }
        scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 130).isActive = true
        panel.contentView = stack
        if d.string(forKey: "NSWindow Frame MidwayPanel") == nil, let s = NSScreen.main?.visibleFrame {
            panel.setFrameTopLeftPoint(NSPoint(x: s.maxX - 400, y: s.maxY - 20))
        }
        panel.orderFrontRegardless()
    }

    func buildMenu() {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🎪"
        let m = NSMenu()
        func add(_ t: String, _ a: Selector, _ on: Bool? = nil, _ obj: Any? = nil) {
            let i = m.addItem(withTitle: t, action: a, keyEquivalent: ""); i.target = self; i.representedObject = obj
            if let on { i.state = on ? .on : .off }
        }
        add("Ask now (⌥Space)", #selector(askFull))
        add("New run (clear memory)", #selector(newRun))
        add("Review this run", #selector(review))
        add("Show / hide panel", #selector(toggle))
        m.addItem(.separator())
        for (id, name) in models.sorted(by: { $0.key < $1.key }) { add(name, #selector(pickModel(_:)), id == model, id) }
        m.addItem(.separator())
        add("Read answers aloud", #selector(toggleSpeak(_:)), speak)
        add("Auto-hide panel after 25 s", #selector(toggleHide(_:)), autoHide)
        m.addItem(.separator())
        add("Reinstall Dota GSI config", #selector(installGSI))
        add("Set API key…", #selector(askForKey))
        m.addItem(.separator())
        m.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = m
    }

    func registerHotkeys() {
        for (id, key) in [(1, kVK_Space), (2, kVK_ANSI_1), (3, kVK_ANSI_2), (4, kVK_ANSI_3)] {
            var ref: EventHotKeyRef?
            RegisterEventHotKey(UInt32(key), UInt32(optionKey), EventHotKeyID(signature: 0x4D49_4457, id: UInt32(id)),
                                GetApplicationEventTarget(), 0, &ref)
        }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, ev, _ in
            var hk = EventHotKeyID()
            GetEventParameter(ev, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hk)
            let mode = Mode(rawValue: Int(hk.id)) ?? .full
            DispatchQueue.main.async { App.shared.ask(mode) }
            return noErr
        }, 1, &spec, nil, nil)
    }

    // MARK: actions

    @objc func save() {
        d.set(heroPop.titleOfSelectedItem, forKey: "hero")
        d.set(diffPop.titleOfSelectedItem, forKey: "difficulty")
        d.set(team.stringValue, forKey: "team")
    }
    @objc func heroChanged() { save() }   // hero file is appended to the conversation on the next ask
    @objc func newRun() { history = []; sentHero = nil; output.string = "New run. Memory cleared."; status.stringValue = "⌥Space ask · ⌥1 buy · ⌥2 pick · ⌥3 reroll" }
    @objc func toggle() { panel.isVisible ? panel.orderOut(nil) : show() }
    @objc func askFull() { ask(.full) }
    @objc func installGSI() { status.stringValue = GSI.installConfig() + " · restart Dota" }
    @objc func pickModel(_ s: NSMenuItem) {
        d.set(s.representedObject as? String, forKey: "model")
        s.menu?.items.forEach { if $0.action == #selector(pickModel(_:)) { $0.state = $0 === s ? .on : .off } }
        newRun()   // thinking blocks are model-scoped
    }
    @objc func toggleSpeak(_ s: NSMenuItem) { d.set(!speak, forKey: "speak"); s.state = speak ? .on : .off; if !speak { speech?.terminate() } }
    @objc func toggleHide(_ s: NSMenuItem) { d.set(!autoHide, forKey: "autoHide"); s.state = autoHide ? .on : .off }

    @objc func askForKey() {
        let a = NSAlert()
        a.messageText = "Anthropic API key"
        a.informativeText = "Stored in your macOS Keychain. Get one at console.anthropic.com → API Keys."
        let f = NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 320, height: 24))
        a.accessoryView = f
        a.addButton(withTitle: "Save"); a.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        if a.runModal() == .alertFirstButtonReturn, !f.stringValue.isEmpty {
            keychainSet(f.stringValue.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    func show() { hideTimer?.invalidate(); panel.orderFrontRegardless() }

    func say(_ text: String) {
        speech?.terminate()
        guard speak else { return }
        let clean = text.replacingOccurrences(of: #"[*#`_>|]"#, with: "", options: .regularExpression)
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/say"); p.arguments = ["-r", "210", clean]
        try? p.run(); speech = p
    }

    /// Last answered ask, kept for the 1-5 rating.
    var last: (ctx: String, answer: String, img: Data)?
    var lastAsk = Date.distantPast
    var sentHero: String?   // hero file already in this run's conversation
    var heroManual = false, teamManual = false, diffManual = false   // user-set fields win over screen reads

    @objc func heroPicked() { heroManual = heroPop.indexOfSelectedItem != 0; heroChanged() }
    @objc func diffPicked() { diffManual = diffPop.indexOfSelectedItem != 0; save() }
    @objc func teamEdited() { teamManual = !team.stringValue.isEmpty; save() }

    /// Fill non-manual fields from what Claude read off the screen.
    func applySeen(_ seen: (hero: String, team: String, diff: String)) {
        let h = seen.hero.lowercased()
        if !heroManual, h.count > 1, let m = heroList.first(where: { $0.name.lowercased() == h })
            ?? heroList.first(where: { h.contains($0.name.lowercased()) || $0.name.lowercased().contains(h) }) {
            heroPop.selectItem(withTitle: m.name)
        }
        if !teamManual, seen.team.count > 1, seen.team != "?" { team.stringValue = seen.team }
        if !diffManual, let n = seen.diff.first(where: \.isNumber), let m = difficulties.first(where: { $0.hasPrefix(String(n)) }) {
            diffPop.selectItem(withTitle: m)
        }
        save()
    }

    func ask(_ mode: Mode) {
        guard !busy else { return }
        save()
        if history.count >= maxHistory || Date().timeIntervalSince(lastAsk) > 1800 { history = []; sentHero = nil }   // ponytail: 30 min idle = new run
        lastAsk = Date()
        let heroNow = hero
        let heroFile = heroNow.flatMap { $0.name == sentHero ? nil : heroBlock($0) + "\n\n" } ?? ""
        let ctx = heroFile + """
        Hero: \(heroManual ? "\(hero!.name) (set by me)" : "read from screenshot, bottom portrait" + (hero.map { " (last read: \($0.name))" } ?? "")).
        Teammates: \(teamManual ? "\(team.stringValue) (set by me)" : "read from the top-bar portraits" + (team.stringValue.isEmpty ? "" : " (last read: \(team.stringValue))")).
        Difficulty: \(diffManual ? "\(diffPop.titleOfSelectedItem!) (set by me)" : "read from screenshot, top-left" + (diffPop.indexOfSelectedItem > 0 ? " (last read: \(diffPop.titleOfSelectedItem!))" : "")).
        Start your reply with one line exactly: SEEN: <my hero> | <teammate heroes, comma-separated> | <difficulty number and name>. Then the answer.
        \(note.stringValue.isEmpty ? "" : "Note: \(note.stringValue)\n")\(GSI.summary().map { "Live game data (exact, trust over the screenshot): \($0)\n" } ?? "")
        Screenshot of my screen now. Read gold, round, lives, items, souvenirs and what's on offer.
        \(mode.ask) If the screen shows no decision, give the one most useful tip right now.
        """
        var shot = Data()
        send(remember: true, user: {
            await MainActor.run { App.shared.panel.alphaValue = 0 }   // keep our panel out of the shot
            defer { Task { @MainActor in App.shared.panel.alphaValue = 0.88 } }
            shot = try screenshot()
            return ["role": "user", "content": [
                ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": shot.base64EncodedString()]],
                ["type": "text", "text": ctx]]]
        }, done: { answer in
            if !heroFile.isEmpty { self.sentHero = heroNow?.name }
            self.last = (ctx, answer, shot); self.rateRow.isHidden = false
        })
    }

    @objc func review() {
        guard !busy else { return }
        guard !history.isEmpty else { output.string = "Nothing to review yet: ask during a run first."; show(); return }
        let meta = "\(hero?.name ?? "?") · \(team.stringValue) · \(diffPop.titleOfSelectedItem ?? "?")"
        let text = """
        Run over. \(note.stringValue.isEmpty ? "" : "Result/notes: \(note.stringValue). ")Review this run from our conversation.
        Give 3 short lessons for next time with this hero and team: what to buy, pick or play differently, and what worked. Max 6 lines.
        """
        send(remember: false, user: { ["role": "user", "content": text] }, done: { answer in
            let f = ratingsDir.deletingLastPathComponent().appendingPathComponent("run-reviews.md")
            let entry = "\n## \(ISO8601DateFormatter().string(from: Date())) · \(meta)\n\(answer)\n"
            appendFile(f, entry)
            self.status.stringValue = "review saved to data/run-reviews.md"
        })
    }

    @objc func rate(_ b: NSButton) {
        guard let l = last else { return }
        let id = "\(Int(Date().timeIntervalSince1970))"
        try? FileManager.default.createDirectory(at: ratingsDir, withIntermediateDirectories: true)
        try? l.img.write(to: ratingsDir.appendingPathComponent("\(id).jpg"))
        let row: [String: Any] = ["id": id, "rating": b.tag, "hero": hero?.name ?? "auto", "team": team.stringValue,
                                  "difficulty": diffPop.titleOfSelectedItem ?? "", "model": model, "ask": l.ctx, "answer": l.answer]
        if let j = try? JSONSerialization.data(withJSONObject: row) { appendFile(ratingsDir.appendingPathComponent("ratings.jsonl"), String(decoding: j, as: UTF8.self) + "\n") }
        status.stringValue = "rated \(b.tag)/5 · saved"
        rateRow.isHidden = true
    }

    /// Streams one turn into the panel. remember: append to run memory.
    func send(remember: Bool, user makeUser: @escaping () async throws -> [String: Any], done: @escaping (String) -> Void) {
        guard let key = keychainGet() else { askForKey(); return }
        busy = true
        show()
        speech?.terminate()
        rateRow.isHidden = true
        status.stringValue = "📸 / 🤔 working…"
        let (hero, model) = (self.hero, self.model)
        let started = Date()
        Task.detached {
            var acc = StreamAcc()
            var err: String?
            do {
                let user = try await makeUser()
                let msgs = await MainActor.run { () -> [[String: Any]] in
                    let a = App.shared!
                    a.output.string = ""; a.status.stringValue = "🤔 thinking…"
                    return a.history + [user]
                }
                let body = buildBody(model: model, messages: msgs, stream: true, maxTokens: 4000)
                let (bytes, resp) = try await URLSession.shared.bytes(for: request(key: key, body: body))
                if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
                    var data = Data(); for try await b in bytes { data.append(b) }
                    throw apiError(h.statusCode, data)
                }
                for try await line in bytes.lines {
                    let t = try acc.feed(line)
                    if !t.isEmpty { let full = acc.text; await MainActor.run { App.shared.output.string = visible(full) } }
                }
                if acc.stop == "refusal" { err = "Claude declined this one. Try again or add a note." }
                else if remember { await MainActor.run { App.shared.history += [user, ["role": "assistant", "content": acc.blocks]] } }
            } catch { err = "⚠️ \(error.localizedDescription)" }
            let u = acc.usage
            let stats = String(format: "%.1fs", Date().timeIntervalSince(started))
                + " · in \(u["input_tokens"] ?? 0) cached \(u["cache_read_input_tokens"] ?? 0) out \(u["output_tokens"] ?? 0)"
            log("ask \(model): " + (err ?? "ok stop=\(acc.stop ?? "?") chars=\(acc.text.count)") + " · " + stats)
            await MainActor.run {
                let a = App.shared!
                a.panel.alphaValue = 0.88
                a.status.stringValue = stats + " · run \(a.history.count / 2)/\(maxHistory / 2)"
                if let err { a.output.string = err } else {
                    if let seen = parseSeen(acc.text) { a.applySeen(seen) }
                    a.output.string = visible(acc.text); a.say(visible(acc.text)); done(visible(acc.text))
                }
                a.busy = false
                if a.autoHide { a.hideTimer = Timer.scheduledTimer(withTimeInterval: 25, repeats: false) { _ in a.panel.orderOut(nil) } }
            }
        }
    }

    /// Every 2 s: live-data light, and pick the hero from live data when it changes.
    func tick() {
        let name = GSI.heroName()
        liveLabel.stringValue = name == nil ? "● not in Midway" : "● Midway live"
        liveLabel.textColor = name == nil ? .systemRed : .systemGreen
        guard !busy, let name, let h = heroFor(gsi: name, in: heroList), h.name != heroPop.titleOfSelectedItem else { return }
        heroPop.selectItem(withTitle: h.name)
        heroChanged()
        status.stringValue = "hero set from game: \(h.name)"
    }
}

// MARK: - Entry

if CommandLine.arguments.contains("--selftest") {
    let hs = heroes()
    precondition(hs.count >= 31, "heroes.md not parsed: \(hs.count) (skill dir \(skillDir.path))")
    let core = coreSystem()
    precondition(core.contains("game-update.md") && core.contains("Admiral's Cutlass") && !core.contains("Shodo Sai can parry") && !core.contains("## Sniper — ") && !core.contains("community-notes.md\">") && core.count < 320_000, "core incomplete: \(core.count)")
    let o = parseOptions("A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart")
    precondition(o.count == 2 && o[0].count == 3 && o[1].count == 2, "options shape")
    precondition(o[0][0].name == "Point Booster" && o[0][0].why == "Agh in 2 waves" && o[0][1].why == "", "pick split")
    precondition(parseOptions("**A:** Sange | Yasha").first?.count == 2, "markdown-wrapped label")
    precondition(parseOptions("A: Sange").count == 1, "B optional")
    precondition(parseOptions("Just buy Sange.").isEmpty, "prose → empty")
    precondition(parseOptions("A: a|b|c|d").first?.count == 3, "max 3 picks")
    precondition(heroBlock(hs.first { $0.name == "Sniper" }).contains("Training Scope") && heroBlock(hs.first { $0.name == "Sniper" }).contains("## Sniper — "), "hero block incomplete")

    var acc = StreamAcc()
    for l in [#"data: {"type":"message_start","message":{"usage":{"input_tokens":5,"cache_read_input_tokens":90000}}}"#,
              #"data: {"type":"content_block_start","index":0,"content_block":{"type":"thinking","thinking":"","signature":""}}"#,
              #"data: {"type":"content_block_delta","index":0,"delta":{"type":"thinking_delta","thinking":"hm"}}"#,
              #"data: {"type":"content_block_delta","index":0,"delta":{"type":"signature_delta","signature":"SIG"}}"#,
              #"data: {"type":"content_block_start","index":1,"content_block":{"type":"text","text":""}}"#,
              #"data: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"BUY: "}}"#,
              #"data: {"type":"content_block_delta","index":1,"delta":{"type":"text_delta","text":"Daedalus"}}"#,
              #"data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":12}}"#, "event: ping"] {
        _ = try! acc.feed(l)
    }
    precondition(acc.text == "BUY: Daedalus" && acc.stop == "end_turn" && acc.usage["output_tokens"] as? Int == 12)
    precondition(acc.blocks[0]["signature"] as? String == "SIG" && acc.blocks[0]["thinking"] as? String == "hm")

    let gsi: [String: Any] = ["hero": ["name": "npc_dota_hero_sniper", "level": 12], "player": ["gold": 1340],
                              "items": ["slot0": ["name": "item_blades_of_attack"], "slot1": ["name": "empty"], "stash0": ["name": "item_sange"]],
                              "map": ["clock_time": 503]]
    let s = summarize(gsi)!
    precondition(s.contains("hero sniper L12") && s.contains("gold 1340") && s.contains("blades_of_attack") && s.contains("stash:sange")
           && !s.contains("empty") && s.contains("clock 8:23"), s)

    for (g, want) in [("npc_dota_hero_shredder", "timbersaw"), ("npc_dota_hero_windrunner", "windranger"), ("npc_dota_hero_bex", "bex-and-bogg"),
                      ("npc_dota_hero_legion_commander", "legion-commander"), ("npc_dota_hero_keeper_of_the_light", "keeper-of-the-light")] {
        precondition(heroFor(gsi: g, in: hs)?.slug == want, "gsi hero map: \(g)")
    }
    precondition(heroFor(gsi: "npc_dota_hero_pudge", in: hs) == nil)
    let seen = parseSeen("SEEN: Axe | Legion Commander, Muerta, Sniper | 1 Clown\nBUY: Point Booster")
    precondition(seen?.hero == "Axe" && seen?.team == "Legion Commander, Muerta, Sniper" && seen?.diff == "1 Clown")
    precondition(visible("SEEN: Axe | a | 1 Clown\nBUY: x") == "BUY: x" && visible("SEE") == "" && visible("SEEN: Axe | a") == ""
                 && visible("BUY: x") == "BUY: x" && parseSeen("BUY: x") == nil)
    precondition(GSI.isMidway(["map": ["name": "start", "customgamename": "/Steam/steamapps/common/dota 2 beta/game/dota_addons/dark_carnival"]]))
    precondition(!GSI.isMidway(["map": ["name": "dota", "customgamename": ""]]) && !GSI.isMidway([:]))

    let body = buildBody(model: "claude-opus-5-5", messages: [], stream: true, maxTokens: 1)
    precondition(JSONSerialization.isValidJSONObject(body))
    precondition((body["system"] as! [[String: Any]]).count == 1, "system must stay fixed per run (no hero block)")
    print("ok heroes=\(hs.count) core=\(core.count) chars · stream parser ok · gsi: \(s)")
    exit(0)
}

/// Real 2-turn API check on the app's own path (stream + history replay + hero switch). Key stays in-process.
if CommandLine.arguments.contains("--apitest") {
    guard let key = keychainGet() else { print("no key"); exit(1) }
    let hs = heroes()
    func turn(_ msgs: [[String: Any]]) async throws -> StreamAcc {
        var acc = StreamAcc()
        let (bytes, resp) = try await URLSession.shared.bytes(for: request(key: key, body: buildBody(model: "claude-sonnet-5-5", messages: msgs, stream: true, maxTokens: 300)))
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 { var d = Data(); for try await b in bytes { d.append(b) }; throw apiError(h.statusCode, d) }
        for try await line in bytes.lines { _ = try acc.feed(line) }
        return acc
    }
    Task {
        do {
            let u1: [String: Any] = ["role": "user", "content": "Test 1: hero unknown. Start with: SEEN: ? | ? | ?  then reply ok1."]
            let a1 = try await turn([u1])
            print("turn1 stop=\(a1.stop ?? "?") blocks=\(a1.blocks.compactMap { $0["type"] as? String }) text=\(visible(a1.text).prefix(60))")
            let u2: [String: Any] = ["role": "user", "content": heroBlock(hs.first { $0.name == "Axe" }) + "\n\nTest 2: hero is now Axe. One line: Axe's #1 item."]
            let a2 = try await turn([u1, ["role": "assistant", "content": a1.blocks], u2])
            print("turn2 stop=\(a2.stop ?? "?") cached=\(a2.usage["cache_read_input_tokens"] ?? 0) text=\(a2.text.prefix(120))")
            exit(0)
        } catch { print("FAIL \(error.localizedDescription)"); exit(1) }
    }
    dispatchMain()
}

let app = NSApplication.shared
App.shared = App()
app.delegate = App.shared
app.setActivationPolicy(.accessory)
app.run()
