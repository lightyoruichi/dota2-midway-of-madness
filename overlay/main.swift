// Midway overlay: floating button or ⌥Space in Dota → screenshot (+ live GSI data) → Claude with the dota2-midway skill → answer card.
// ⌥Space or the button = ask.   Build: overlay/build.sh   Check: Midway --selftest
import AppKit
import Carbon
import Network
import Security

// MARK: - Config

let models = ["claude-opus-5-6": "Opus 5.6 (smarter)", "claude-sonnet-5-6": "Sonnet 5.6 (half the cost)"]
let defaultModel = "claude-sonnet-5-6"
/// Saved model → a model this version offers: a retired pick moves to the newest of the same family.
func currentModel(_ saved: String?) -> String {
    guard let saved, models[saved] == nil else { return saved ?? defaultModel }
    return saved.contains("opus") ? "claude-opus-5-6" : defaultModel
}
let difficulties = ["1 Clown", "2 Joker", "3 Jester", "4 Harlequin", "5 Puppet King", "6+ Insanity"]
let gsiPort: UInt16 = 3070
let maxHistory = 20   // ponytail: 10 asks per run memory, then auto-reset; add summarise-and-carry if runs feel amnesic
/// Your installed skill (live edits) if present, else the copy bundled in the app.
let userSkill = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/skills/dota2-midway").resolvingSymlinksInPath()
let bundledSkill = Bundle.main.resourceURL!.appendingPathComponent("skill")
let skillDir = FileManager.default.fileExists(atPath: userSkill.appendingPathComponent("SKILL.md").path) ? userSkill : bundledSkill
let dotaCfg = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Steam/steamapps/common/dota 2 beta/game/dota/cfg")

/// Log, ratings and run reviews: the repo's gitignored data/ when running from a clone, else Application Support.
let dataDir = skillDir == bundledSkill
    ? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Midway")
    : skillDir.deletingLastPathComponent().appendingPathComponent("data")
let ratingsDir = dataDir.appendingPathComponent("ratings")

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
        if f.hasSuffix("/game-update.md") { t = t.replacingOccurrences(of: section(t, "New since client"), with: "") }   // repeats lines from the sections below it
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

/// First answer line "SEEN: hero | teammates | difficulty" → hero/team/difficulty state. Hidden from the card.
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

/// Optional "TIP: …" line (community tip) → text; nil when absent or "none".
func parseTip(_ text: String) -> String? {
    for raw in text.components(separatedBy: "\n") {
        let l = raw.replacingOccurrences(of: "*", with: "").trimmingCharacters(in: .whitespaces)
        guard l.lowercased().hasPrefix("tip:") else { continue }
        let t = l.dropFirst(4).trimmingCharacters(in: .whitespaces)
        return t.isEmpty || t.lowercased() == "none" ? nil : t
    }
    return nil
}

let answerFormat = """
After the SEEN line, answer in exactly this format and nothing else:
A: <pick> — <reason, max 4 words> | <pick> | <pick>
B: <alternative pick> — <reason> | <pick>
A is the best line, picks in the order to do them (buy, pick, socket, reroll or save). 1–3 picks per line. Add B only if there is a real alternative. Reasons optional. If the screen shows no decision, give the most useful next buy as A.
Optionally one last line: TIP: <one tip from community-tips.md that fits this exact screen, max 20 words>. Leave it out unless one clearly fits. Tips never override A/B, which come from game data and win stats.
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
        let yes = m.contains("dark_carnival") || m.contains("midway")
        let state = "\(yes ? "midway" : "not midway") \((j["map"] as? [String: Any])?["name"] ?? "-")"   // not the whole block: its clock changes every tick
        if state != loggedMap { loggedMap = state; log("gsi map: \(state)") }
        return yes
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

func buildBody(model: String, messages: [[String: Any]], stream: Bool, maxTokens: Int, skill: String? = nil) -> [String: Any] {
    var b: [String: Any] = [
        "model": model,
        "max_tokens": maxTokens,
        "output_config": ["effort": "low"],   // thinking stays adaptive (can't be disabled); low effort = fast
        // safety net: a thinking block whose prefix no longer matches is dropped instead of a 400
        "thinking": ["type": "adaptive", "block_binding": ["prefix_mismatch_behavior": "drop_block"]],
        "fallbacks": "default",
        "system": [
            ["type": "text", "text": "You are the dota2-midway build advisor. The user is mid-game: be terse, no preamble. This conversation is one run; remember earlier buys and picks. Skill files follow.\n\n" + (skill ?? coreSystem()),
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

enum CardContent { case options([[Pick]], tip: String?), text(String) }

/// Round floating button: click = ask, drag = move (frame autosaved as "MidwayOrb").
final class OrbView: NSView {
    var live = false { didSet { if live != oldValue { needsDisplay = true } } }
    var busy = false { didSet { spin.isHidden = !busy; busy ? spin.startAnimation(nil) : spin.stopAnimation(nil); needsDisplay = true } }
    let spin = NSProgressIndicator()
    var downAt = NSPoint.zero, moved: CGFloat = 0
    override init(frame: NSRect) {
        super.init(frame: frame)
        spin.style = .spinning; spin.controlSize = .small; spin.isHidden = true
        spin.frame = NSRect(x: (frame.width - 16) / 2, y: (frame.height - 16) / 2, width: 16, height: 16)
        addSubview(spin)
        toolTip = "Ask about my screen (⌥Space) · drag to move"
    }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ r: NSRect) {
        (live ? NSColor.systemGreen : NSColor.darkGray).withAlphaComponent(0.85).setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 2, dy: 2)).fill()
        guard !busy else { return }
        let s = NSAttributedString(string: "🎪", attributes: [.font: NSFont.systemFont(ofSize: 20)])
        s.draw(at: NSPoint(x: (bounds.width - s.size().width) / 2, y: (bounds.height - s.size().height) / 2))
    }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) { downAt = NSEvent.mouseLocation; moved = 0 }
    override func mouseDragged(with e: NSEvent) {
        guard let w = window else { return }
        let p = NSEvent.mouseLocation
        moved += abs(p.x - downAt.x) + abs(p.y - downAt.y)
        w.setFrameOrigin(NSPoint(x: w.frame.minX + p.x - downAt.x, y: w.frame.minY + p.y - downAt.y))
        downAt = p
    }
    override func mouseUp(with e: NSEvent) { if moved < 3 { App.shared.ask() } }
}

/// Card background; hovering pauses the fade.
final class CardView: NSVisualEffectView {
    override func updateTrackingAreas() {
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeAlways], owner: self))
    }
    override func mouseEntered(with e: NSEvent) { App.shared.fadeTimer?.invalidate(); window?.animator().alphaValue = 1 }
    override func mouseExited(with e: NSEvent) { App.shared.startFade() }
}

func floatingPanel(_ rect: NSRect) -> NSPanel {
    let p = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.level = .screenSaver; p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]; p.hidesOnDeactivate = false; p.isFloatingPanel = true
    return p
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static var shared: App!
    var orb: NSPanel!, orbView: OrbView!, card: NSPanel!
    var item: NSStatusItem!
    var heroList: [Hero] = []
    var heroSel: Hero?, team = "", diff = ""
    var heroManual = false, diffManual = false   // menu overrides win over screen reads
    var history: [[String: Any]] = []
    var busy = false
    var fadeTimer: Timer?
    var speech: Process?
    var last: (ctx: String, answer: String, img: Data)?   // last answered ask, for the 1-5 rating
    var lastAsk = Date.distantPast
    var sentHero: String?   // hero file already in this run's conversation
    var run = 0   // goes up on New run, so an answer still on its way isn't added to the new run's memory
    let d = UserDefaults.standard

    var model: String { currentModel(d.string(forKey: "model")) }
    var speak: Bool { d.object(forKey: "speak") as? Bool ?? true }

    func applicationDidFinishLaunching(_ n: Notification) {
        heroList = heroes()
        buildWindows()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🎪"
        item.menu = NSMenu(); item.menu!.delegate = self
        registerHotkey()
        GSI.start()
        if !FileManager.default.fileExists(atPath: dotaCfg.appendingPathComponent("gamestate_integration/gamestate_integration_midway.cfg").path) {
            log("gsi: " + GSI.installConfig())
        }
        if keychainGet() == nil { askForKey() }
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in App.shared.tick() }
    }

    func buildWindows() {
        orbView = OrbView(frame: NSRect(x: 0, y: 0, width: 44, height: 44))
        orb = floatingPanel(orbView.frame)
        orb.hasShadow = false
        orb.contentView = orbView
        let saved = d.string(forKey: "NSWindow Frame MidwayOrb") != nil
        orb.setFrameAutosaveName("MidwayOrb")
        if !saved || !NSScreen.screens.contains(where: { $0.visibleFrame.intersects(orb.frame) }), let s = NSScreen.main?.visibleFrame {
            orb.setFrameOrigin(NSPoint(x: s.maxX - 60, y: s.maxY - 60))   // first launch or its screen is gone
        }
        orb.orderFrontRegardless()
        card = floatingPanel(.zero)
        card.appearance = NSAppearance(named: .vibrantDark)
    }

    /// Menu is rebuilt each time it opens, so checkmarks are always current.
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func add(_ t: String, _ a: Selector?, to menu: NSMenu? = nil, on: Bool? = nil, obj: Any? = nil) {
            let i = (menu ?? m).addItem(withTitle: t, action: a, keyEquivalent: ""); i.target = self; i.representedObject = obj
            if let on { i.state = on ? .on : .off }
        }
        func sub(_ title: String, _ build: (NSMenu) -> Void) { let s = NSMenu(); build(s); m.setSubmenu(s, for: m.addItem(withTitle: title, action: nil, keyEquivalent: "")) }
        add("Ask now (⌥Space)", #selector(askNow))
        m.addItem(.separator())
        sub("Hero: \(heroSel?.name ?? "auto")\(heroManual ? " (set)" : "")") { s in
            add("Auto (read from screen)", #selector(pickHero(_:)), to: s, on: !heroManual)
            for h in heroList { add(h.name, #selector(pickHero(_:)), to: s, on: heroManual && heroSel?.name == h.name, obj: h.name) }
        }
        sub("Difficulty: \(diff.isEmpty ? "auto" : diff)\(diffManual ? " (set)" : "")") { s in
            add("Auto (read from screen)", #selector(pickDiff(_:)), to: s, on: !diffManual)
            for x in difficulties { add(x, #selector(pickDiff(_:)), to: s, on: diffManual && diff == x, obj: x) }
        }
        if !team.isEmpty { add("Team: \(team)", nil) }
        add("New run (clear memory)", #selector(newRun))
        add("Review this run", #selector(review))
        m.addItem(.separator())
        for (id, name) in models.sorted(by: { $0.key > $1.key }) { add(name, #selector(pickModel(_:)), on: id == model, obj: id) }
        add("Read answers aloud", #selector(toggleSpeak), on: speak)
        m.addItem(.separator())
        add("Reinstall Dota GSI config", #selector(installGSI))
        add("Set API key…", #selector(askForKey))
        m.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    func registerHotkey() {
        var ref: EventHotKeyRef?
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), EventHotKeyID(signature: 0x4D49_4457, id: 1), GetApplicationEventTarget(), 0, &ref)
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { App.shared.ask() }
            return noErr
        }, 1, &spec, nil, nil)
    }

    // MARK: actions

    @objc func askNow() { ask() }
    @objc func pickHero(_ s: NSMenuItem) {
        let name = s.representedObject as? String
        heroManual = name != nil
        if let name { heroSel = heroList.first { $0.name == name } }
    }
    @objc func pickDiff(_ s: NSMenuItem) { let x = s.representedObject as? String; diffManual = x != nil; if let x { diff = x } }
    @objc func newRun() { run += 1; history = []; sentHero = nil; show(.text("New run. Memory cleared.")) }
    @objc func installGSI() { show(.text(GSI.installConfig() + " · restart Dota")) }
    @objc func pickModel(_ s: NSMenuItem) { d.set(s.representedObject as? String, forKey: "model"); newRun() }   // thinking blocks are model-scoped
    @objc func toggleSpeak() { d.set(!speak, forKey: "speak"); if !speak { speech?.terminate() } }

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

    func say(_ text: String) {
        speech?.terminate()
        guard speak else { return }
        let clean = text.replacingOccurrences(of: #"[*#`_>|]"#, with: "", options: .regularExpression)
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/say"); p.arguments = ["-r", "210", clean]
        try? p.run(); speech = p
    }

    /// Fill non-manual state from what Claude read off the screen.
    func applySeen(_ seen: (hero: String, team: String, diff: String)) {
        let h = seen.hero.lowercased()
        if !heroManual, h.count > 1, let m = heroList.first(where: { $0.name.lowercased() == h })
            ?? heroList.first(where: { h.contains($0.name.lowercased()) || $0.name.lowercased().contains(h) }) {
            heroSel = m
        }
        if seen.team.count > 1, seen.team != "?" { team = seen.team }
        if !diffManual, let n = seen.diff.first(where: \.isNumber), let m = difficulties.first(where: { $0.hasPrefix(String(n)) }) { diff = m }
    }

    func ask() {
        guard !busy else { return }
        if history.count >= maxHistory || Date().timeIntervalSince(lastAsk) > 1800 { history = []; sentHero = nil }   // ponytail: 30 min idle = new run
        lastAsk = Date()
        let heroNow = heroSel
        let heroFile = heroNow.flatMap { $0.name == sentHero ? nil : heroBlock($0) + "\n\n" } ?? ""
        let ctx = heroFile + """
        Hero: \(heroManual && heroNow != nil ? "\(heroNow!.name) (set by me)" : "read from screenshot, bottom portrait" + (heroNow.map { " (last read: \($0.name))" } ?? "")).
        Teammates: read from the top-bar portraits\(team.isEmpty ? "" : " (last read: \(team))").
        Difficulty: \(diffManual ? "\(diff) (set by me)" : "read from screenshot, top-left" + (diff.isEmpty ? "" : " (last read: \(diff))")).
        Start your reply with one line exactly: SEEN: <my hero> | <teammate heroes, comma-separated> | <difficulty number and name>.
        \(GSI.summary().map { "Live game data (exact, trust over the screenshot): \($0)\n" } ?? "")Screenshot of my screen now. Read gold, round, lives, items, souvenirs and what's on offer.
        \(answerFormat)
        """
        var shot = Data()
        let r = run
        send(remember: true, user: {
            await MainActor.run { App.shared.orb.alphaValue = 0 }   // keep our button out of the shot
            defer { Task { @MainActor in App.shared.orb.alphaValue = 1 } }
            try await Task.sleep(nanoseconds: 60_000_000)   // let the window server hide the button first
            shot = try screenshot()
            return ["role": "user", "content": [
                ["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": shot.base64EncodedString()]],
                ["type": "text", "text": ctx]]]
        }, done: { answer in
            if !heroFile.isEmpty, r == self.run { self.sentHero = heroNow?.name }
            self.last = (ctx, answer, shot)
            let o = parseOptions(answer)
            self.show(o.isEmpty ? .text(answer) : .options(o, tip: parseTip(answer)), rating: true)
            self.say(o.first?.first?.name ?? answer.components(separatedBy: "\n").first ?? "")
        })
    }

    @objc func review() {
        guard !busy else { return }
        guard !history.isEmpty else { show(.text("Nothing to review yet: ask during a run first.")); return }
        let meta = "\(heroSel?.name ?? "?") · \(team) · \(diff)"
        let text = """
        Run over. Review this run from our conversation.
        Give 3 short lessons for next time with this hero and team: what to buy, pick or play differently, and what worked. Max 6 lines.
        """
        send(remember: false, user: { ["role": "user", "content": text] }, done: { answer in
            let f = ratingsDir.deletingLastPathComponent().appendingPathComponent("run-reviews.md")
            appendFile(f, "\n## \(ISO8601DateFormatter().string(from: Date())) · \(meta)\n\(answer)\n")
            self.show(.text(answer + "\n\nSaved to data/run-reviews.md"))
        })
    }

    @objc func rate(_ b: NSButton) {
        guard let l = last else { return }
        let id = "\(Int(Date().timeIntervalSince1970))"
        try? FileManager.default.createDirectory(at: ratingsDir, withIntermediateDirectories: true)
        try? l.img.write(to: ratingsDir.appendingPathComponent("\(id).jpg"))
        let row: [String: Any] = ["id": id, "rating": b.tag, "hero": heroSel?.name ?? "auto", "team": team,
                                  "difficulty": diff, "model": model, "ask": l.ctx, "answer": l.answer]
        if let j = try? JSONSerialization.data(withJSONObject: row) { appendFile(ratingsDir.appendingPathComponent("ratings.jsonl"), String(decoding: j, as: UTF8.self) + "\n") }
        last = nil
        closeCard()
    }

    // MARK: card

    @objc func closeCard() { fadeTimer?.invalidate(); card.orderOut(nil) }
    func startFade() {
        fadeTimer?.invalidate()
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { _ in
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.4; App.shared.card.animator().alphaValue = 0 },
                                                 completionHandler: { if App.shared.card.alphaValue == 0 { App.shared.card.orderOut(nil) } })
        }
    }

    /// Draws the card next to the button, flipped and clamped to stay on screen.
    func show(_ c: CardContent, rating: Bool = false) {
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 3
        stack.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 6, right: 12)
        let maxText: CGFloat = 300
        func label(_ s: NSAttributedString) -> NSTextField {
            let l = NSTextField(labelWithAttributedString: s)
            l.maximumNumberOfLines = 0; l.lineBreakMode = .byWordWrapping; l.preferredMaxLayoutWidth = maxText
            return l
        }
        let dim: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]
        switch c {
        case .options(let os, let tip):
            for (i, picks) in os.enumerated() {
                if i > 0, let v = stack.views.last { stack.setCustomSpacing(10, after: v) }
                stack.addArrangedSubview(label(NSAttributedString(string: i == 0 ? "Option A" : "Option B", attributes: dim)))
                for (n, p) in picks.enumerated() {
                    let s = NSMutableAttributedString(string: "\(n + 1). \(p.name)",
                                                      attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: NSColor.white])
                    if !p.why.isEmpty { s.append(NSAttributedString(string: "  — \(p.why)", attributes: dim)) }
                    stack.addArrangedSubview(label(s))
                }
            }
            if let tip, let v = stack.views.last {
                stack.setCustomSpacing(10, after: v)
                let s = NSMutableAttributedString(string: "Tip: ", attributes: [.font: NSFont.systemFont(ofSize: 11, weight: .medium), .foregroundColor: NSColor.systemYellow])
                s.append(NSAttributedString(string: tip + "  · Reddit", attributes: dim))
                stack.addArrangedSubview(label(s))
            }
        case .text(let t):
            stack.addArrangedSubview(label(NSAttributedString(string: t, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.white])))
        }
        var bottom: [NSView] = []
        if rating {
            bottom += (1...5).map { n -> NSButton in
                let b = NSButton(title: "\(n)", target: self, action: #selector(rate(_:))); b.tag = n
                b.isBordered = false; b.font = .systemFont(ofSize: 11); b.contentTintColor = .secondaryLabelColor; return b
            }
        }
        let spacer = NSView(); spacer.setContentHuggingPriority(.init(1), for: .horizontal)
        let x = NSButton(title: "✕", target: self, action: #selector(closeCard)); x.isBordered = false; x.font = .systemFont(ofSize: 11)
        let row = NSStackView(views: bottom + [spacer, x]); row.spacing = 6
        stack.addArrangedSubview(row)

        let size = stack.fittingSize
        let w = min(max(size.width, 220), maxText + 24), h = size.height   // ponytail: width from fitting size; very long single words get clipped
        row.widthAnchor.constraint(equalToConstant: w - 20).isActive = true
        let bg = CardView(frame: NSRect(x: 0, y: 0, width: w, height: h))
        bg.material = .hudWindow; bg.state = .active; bg.wantsLayer = true; bg.layer?.cornerRadius = 10; bg.layer?.masksToBounds = true
        stack.frame = bg.bounds; stack.autoresizingMask = [.width, .height]
        bg.addSubview(stack)
        card.contentView = bg

        guard let scr = (orb.screen ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { return }
        let o = orb.frame
        var px = o.midX > scr.midX ? o.minX - w - 6 : o.maxX + 6
        var py = o.maxY - h
        px = min(max(px, scr.minX), scr.maxX - w); py = min(max(py, scr.minY), scr.maxY - h)
        card.setFrame(NSRect(x: px, y: py, width: w, height: h), display: true)
        card.animator().alphaValue = 1   // animator: cancels a fade still running
        card.orderFrontRegardless()
        startFade()
    }

    // MARK: API

    /// Streams one turn. remember: append to run memory.
    func send(remember: Bool, user makeUser: @escaping () async throws -> [String: Any], done: @escaping (String) -> Void) {
        if keychainGet() == nil { askForKey() }
        guard let key = keychainGet() else { show(.text("No API key set. Use 🎪 → Set API key…")); return }
        busy = true
        orbView.busy = true
        closeCard()
        speech?.terminate()
        let model = self.model, r = run
        let started = Date()
        Task.detached {
            var acc = StreamAcc()
            var err: String?
            do {
                let user = try await makeUser()
                let msgs = await MainActor.run { App.shared.history + [user] }
                let body = buildBody(model: model, messages: msgs, stream: true, maxTokens: 4000)
                let (bytes, resp) = try await URLSession.shared.bytes(for: request(key: key, body: body))
                if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
                    var data = Data(); for try await b in bytes { data.append(b) }
                    throw apiError(h.statusCode, data)
                }
                for try await line in bytes.lines { _ = try acc.feed(line) }
                if acc.stop == "refusal" { err = "Claude declined this one. Try again." }
                else if visible(acc.text).isEmpty { err = "No answer came back (stop: \(acc.stop ?? "?")). Try again." }
                else if remember { let blocks = acc.blocks; await MainActor.run { if r == App.shared.run { App.shared.history += [user, ["role": "assistant", "content": blocks]] } } }
            } catch { err = "⚠️ \(error.localizedDescription)" }
            let u = acc.usage
            let stats = String(format: "%.1fs", Date().timeIntervalSince(started))
                + " · in \(u["input_tokens"] ?? 0) cached \(u["cache_read_input_tokens"] ?? 0) wrote \(u["cache_creation_input_tokens"] ?? 0) out \(u["output_tokens"] ?? 0)"
            log("ask \(model): " + (err ?? "ok stop=\(acc.stop ?? "?") chars=\(acc.text.count)") + " · " + stats)
            let text = acc.text
            await MainActor.run {
                let a = App.shared!
                a.busy = false
                a.orbView.busy = false
                if let err { a.show(.text(err)) } else {
                    if let seen = parseSeen(text) { a.applySeen(seen) }
                    done(visible(text))
                }
            }
        }
    }

    /// Every 2 s: button colour from live data, and the hero from live data when it changes.
    func tick() {
        let name = GSI.heroName()
        orbView.live = name != nil
        guard !busy, !heroManual, let name, let h = heroFor(gsi: name, in: heroList), h.name != heroSel?.name else { return }
        heroSel = h
    }
}

// MARK: - Entry

if CommandLine.arguments.contains("--selftest") {
    precondition(FileManager.default.fileExists(atPath: bundledSkill.appendingPathComponent("SKILL.md").path), "skill not bundled in the app")
    let hs = heroes()
    precondition(hs.count >= 31, "heroes.md not parsed: \(hs.count) (skill dir \(skillDir.path))")
    let core = coreSystem()
    precondition(core.contains("game-update.md") && core.contains("Admiral's Cutlass") && !core.contains("Shodo Sai can parry") && !core.contains("## Sniper — ") && !core.contains("community-notes.md\">") && !core.contains("\n## New since client") && core.contains("\n## Valve patch notes") && core.contains("\n## Cogliacci (true form data)") && core.count < 300_000, "core incomplete: \(core.count)")
    let o = parseOptions("A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart")
    precondition(o.count == 2 && o[0].count == 3 && o[1].count == 2, "options shape")
    precondition(o[0][0].name == "Point Booster" && o[0][0].why == "Agh in 2 waves" && o[0][1].why == "", "pick split")
    precondition(parseOptions("**A:** Sange | Yasha").first?.count == 2, "markdown-wrapped label")
    precondition(parseOptions("A: Sange").count == 1, "B optional")
    precondition(parseOptions("Just buy Sange.").isEmpty, "prose → empty")
    precondition(parseOptions("A: a|b|c|d").first?.count == 3, "max 3 picks")
    precondition(parseTip("A: Sange\nTIP: skip Eldritch Daedalus parts") == "skip Eldritch Daedalus parts", "tip line")
    precondition(parseTip("A: Sange\n**Tip:** wait for clean") == "wait for clean", "tip markdown")
    precondition(parseTip("A: Sange") == nil && parseTip("A: Sange\nTIP: none") == nil, "no tip")
    precondition(parseOptions("A: Sange\nTIP: x | y").count == 1, "tip line not an option")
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

    precondition(currentModel(nil) == defaultModel && currentModel("claude-opus-5-5") == "claude-opus-5-6" && currentModel("claude-sonnet-5-5") == defaultModel
                 && models.keys.allSatisfy { currentModel($0) == $0 }, "model upgrade")
    let body = buildBody(model: defaultModel, messages: [], stream: true, maxTokens: 1)
    precondition(JSONSerialization.isValidJSONObject(body))
    precondition((body["system"] as! [[String: Any]]).count == 1, "system must stay fixed per run (no hero block)")
    print("ok heroes=\(hs.count) core=\(core.count) chars · stream parser ok · gsi: \(s)")
    exit(0)
}

/// Real 2-turn API check of every model on the app's own path (stream + history replay + hero switch). Key stays in-process.
/// Sends one hero file instead of the whole skill, so it costs cents.
if CommandLine.arguments.contains("--apitest") {
    guard let key = keychainGet() else { print("no key"); exit(1) }
    let hs = heroes()
    func turn(_ model: String, _ msgs: [[String: Any]]) async throws -> StreamAcc {
        var acc = StreamAcc()
        let (bytes, resp) = try await URLSession.shared.bytes(for: request(key: key, body: buildBody(model: model, messages: msgs, stream: true, maxTokens: 1000, skill: read("SKILL.md"))))
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 { var d = Data(); for try await b in bytes { d.append(b) }; throw apiError(h.statusCode, d) }
        for try await line in bytes.lines { _ = try acc.feed(line) }
        return acc
    }
    Task {
        do {
          for m in models.keys.sorted() {
            let u1: [String: Any] = ["role": "user", "content": "Test 1: hero unknown. Start with: SEEN: ? | ? | ?  then reply ok1."]
            let a1 = try await turn(m, [u1])
            print("\(m) turn1 stop=\(a1.stop ?? "?") blocks=\(a1.blocks.compactMap { $0["type"] as? String }) text=\(visible(a1.text).prefix(60))")
            let u2: [String: Any] = ["role": "user", "content": heroBlock(hs.first { $0.name == "Axe" }) + "\n\nTest 2: hero is now Axe. One line: Axe's #1 item."]
            let a2 = try await turn(m, [u1, ["role": "assistant", "content": a1.blocks], u2])
            print("\(m) turn2 stop=\(a2.stop ?? "?") cached=\(a2.usage["cache_read_input_tokens"] ?? 0) text=\(a2.text.prefix(120))")
          }
          exit(0)
        } catch { print("FAIL \(error.localizedDescription)"); exit(1) }
    }
    dispatchMain()
}

let app = NSApplication.shared
App.shared = App()
app.delegate = App.shared
app.setActivationPolicy(.accessory)
if let i = CommandLine.arguments.firstIndex(of: "--cardpng") {   // layout check: draws a sample card to a PNG, no API call
    let a = App.shared!
    a.heroList = heroes(); a.buildWindows()
    if CommandLine.arguments.contains("text") { a.show(.text("Claude ignored the format and wrote a long paragraph: buy Sange now, then Yasha next wave, and save the rest for Manta because the boss round needs dispels.")) } else {
    a.show(.options(parseOptions("A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart\nTIP: Skip Daedalus parts with an Eldritch slot; wait for a clean copy"), tip: "Skip Daedalus parts with an Eldritch slot; wait for a clean copy"), rating: true) }
    let v = a.card.contentView!, rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
    v.cacheDisplay(in: v.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
    exit(0)
}
app.run()
