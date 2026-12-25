// Midway for Windows: floating button or Alt+Space in Dota → screenshot (+ live GSI data) → Claude with the dota2-midway skill → answer card.
// A port of overlay/main.swift: keep the prompt, parsers and request in step with it.
// Build: dotnet build -c Release   Check: Midway.exe --selftest   Try without a key: Midway.exe --demo
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Sockets;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Win32;
using Obj = System.Collections.Generic.Dictionary<string, object>;

// ---------------------------------------------------------------- config, files, JSON

static class Cfg
{
    public static readonly Dictionary<string, string> Models = new Dictionary<string, string>
    {
        ["claude-sonnet-5-6"] = "Sonnet 5.6 (half the cost)",
        ["claude-opus-5-6"] = "Opus 5.6 (smarter)",
    };
    public const string DefaultModel = "claude-sonnet-5-6";
    /// Saved model → a model this version offers: a retired pick moves to the newest of the same family.
    public static string CurrentModel(string saved) =>
        saved == null ? DefaultModel : Models.ContainsKey(saved) ? saved : saved.Contains("opus") ? "claude-opus-5-6" : DefaultModel;

    public static readonly string[] Difficulties = { "1 Clown", "2 Joker", "3 Jester", "4 Harlequin", "5 Puppet King", "6+ Insanity" };
    public const int GsiPort = 3070;
    public const int MaxHistory = 20;   // 10 asks per run memory, then auto-reset (same as the Mac app)
    public static bool Demo;            // --demo: canned answer, no key, no network

    public static readonly string DataDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Midway");
    const string Reg = @"HKEY_CURRENT_USER\Software\Midway";
    public static string Get(string name) => Registry.GetValue(Reg, name, null) as string;
    public static void Set(string name, string value) => Registry.SetValue(Reg, name, value);

    // API key: encrypted for this Windows user (DPAPI), never in plain text on disk.
    static string KeyFile => Path.Combine(DataDir, "key.bin");
    public static string Key
    {
        get
        {
            if (Demo) return "demo";
            try { return Encoding.UTF8.GetString(ProtectedData.Unprotect(File.ReadAllBytes(KeyFile), null, DataProtectionScope.CurrentUser)); }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException || e is CryptographicException) { }   // no key yet, or saved by another user
            var env = Environment.GetEnvironmentVariable("ANTHROPIC_API_KEY");   // after the saved key: Windows gives this variable to every app
            return string.IsNullOrEmpty(env) ? null : env;
        }
        set
        {
            Directory.CreateDirectory(DataDir);
            File.WriteAllBytes(KeyFile, ProtectedData.Protect(Encoding.UTF8.GetBytes(value), null, DataProtectionScope.CurrentUser));
        }
    }

    static readonly object logLock = new object();
    public static void Append(string file, string text)
    {
        try { lock (logLock) { Directory.CreateDirectory(DataDir); File.AppendAllText(Path.Combine(DataDir, file), text); } }
        catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { }   // a log line is never worth a crash
    }
    public static string Now => DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ");
    public static void Log(string s) => Append("overlay.log", Now + " " + s + "\n");
}

static class Json
{
    static JavaScriptSerializer S => new JavaScriptSerializer { MaxJsonLength = int.MaxValue };
    public static string Write(object o) => S.Serialize(o);
    /// null when the text isn't a JSON object.
    public static Obj Read(string s) { try { return S.DeserializeObject(s) as Obj; } catch (Exception e) when (e is ArgumentException || e is InvalidOperationException) { return null; } }
    /// Walks nested objects; null if any step is missing.
    public static object Get(object o, params string[] path)
    {
        foreach (var p in path) o = o is Obj d && d.TryGetValue(p, out var v) ? v : null;
        return o;
    }
    public static string Str(object o, params string[] path) => Get(o, path) as string;
}

// ---------------------------------------------------------------- skill files

class Hero { public string Name, Slug; }

static class Skill
{
    /// Your installed skill (live edits) if present, else the copy built into the exe.
    static readonly string UserDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".claude", "skills", "dota2-midway");
    static readonly bool OnDisk = File.Exists(Path.Combine(UserDir, "SKILL.md"));
    static readonly Assembly Exe = Assembly.GetExecutingAssembly();
    /// "skill/references/x.md" → resource name (MSBuild writes Windows separators into some names).
    static readonly Dictionary<string, string> Bundled = Exe.GetManifestResourceNames().Where(n => n.StartsWith("skill/")).ToDictionary(n => n.Replace('\\', '/').Substring(6));

    public static bool HasBundle => Bundled.ContainsKey("SKILL.md");
    public static string Read(string rel, bool bundledOnly = false)
    {
        string t = "";
        if (OnDisk && !bundledOnly) { var p = Path.Combine(UserDir, rel.Replace('/', '\\')); if (File.Exists(p)) t = File.ReadAllText(p); }
        else if (Bundled.TryGetValue(rel, out var res)) using (var r = new StreamReader(Exe.GetManifestResourceStream(res), Encoding.UTF8)) t = r.ReadToEnd();
        return t.Replace("\r\n", "\n");   // a Windows git checkout may add \r
    }
    static IEnumerable<string> Refs() => (OnDisk
            ? Directory.GetFiles(Path.Combine(UserDir, "references"), "*.md").Select(Path.GetFileName)
            : Bundled.Keys.Where(k => k.StartsWith("references/") && k.IndexOf('/', 11) < 0).Select(k => k.Substring(11)))
        .Where(f => f != "community-notes.md" && f != "mode-guide.md")   // low value; run-flow overrides mode-guide
        .OrderBy(f => f, StringComparer.Ordinal).Select(f => "references/" + f);

    /// Text of the "## <prefix>…" section up to the next "## " heading ("" if absent).
    public static string Section(string t, string prefix)
    {
        int i = t.IndexOf("\n## " + prefix, StringComparison.Ordinal);
        if (i < 0) return "";
        int end = t.IndexOf("\n## ", i + 4 + prefix.Length, StringComparison.Ordinal);
        return end < 0 ? t.Substring(i + 1) : t.Substring(i + 1, end - i - 1);
    }

    /// SKILL.md + reference files, cached for 1h, trimmed like the Mac app.
    public static string Core() => string.Join("\n\n", new[] { "SKILL.md" }.Concat(Refs()).Select(f =>
    {
        var t = Read(f);
        if (f.EndsWith("/game-update.md")) t = Cut(t, "New since client", "");   // repeats lines from the sections below it
        if (f.EndsWith("/souvenirs.md")) t = Cut(t, "Exclusive", "## Exclusive\nIn each hero's file (sent with the hero).");
        if (f.EndsWith("/winning-builds.md"))
        {
            int pool = t.IndexOf("## Room pool", StringComparison.Ordinal), next = pool < 0 ? -1 : t.IndexOf("\n## ", pool + 12, StringComparison.Ordinal);
            if (next >= 0) t = t.Substring(0, next) + "\n\nPer-hero sections: sent with the hero's file.";
        }
        return "<file path=\"" + f + "\">\n" + t + "\n</file>";
    }));
    static string Cut(string t, string prefix, string with) { var s = Section(t, prefix); return s == "" ? t : t.Replace(s, with); }

    public static List<Hero> Heroes() => Regex.Matches(Read("references/heroes.md"), @"\| \[([^\]]+)\]\(heroes/([a-z-]+)\.md\)").Cast<Match>()
        .Select(m => new Hero { Name = m.Groups[1].Value, Slug = m.Groups[2].Value }).OrderBy(h => h.Name, StringComparer.Ordinal).ToList();

    public static string HeroBlock(Hero h)
    {
        if (h == null) return "Hero: not set. Identify the hero from the screenshot or live data and use heroes.md.";
        var wb = Section(Read("references/winning-builds.md"), h.Name + " — ");
        return "<file path=\"references/heroes/" + h.Slug + ".md\">\n" + Read("references/heroes/" + h.Slug + ".md") + "\n</file>"
            + (wb == "" ? "" : "\n\n<file path=\"references/winning-builds.md (" + h.Name + " section)\">\n" + wb + "\n</file>");
    }

    /// Dota internal hero name (npc_dota_hero_x) → our hero file.
    public static Hero FromGsi(string gsi, List<Hero> list)
    {
        var raw = gsi.Replace("npc_dota_hero_", "");
        var slug = raw == "shredder" ? "timbersaw" : raw == "windrunner" ? "windranger" : raw == "bex" ? "bex-and-bogg" : raw.Replace('_', '-');
        return list.FirstOrDefault(h => h.Slug == slug);
    }
}

// ---------------------------------------------------------------- answer parsing

class Pick { public string Name, Why; }

static class Answer
{
    public const string Format = """
        After the SEEN line, answer in exactly this format and nothing else:
        A: <pick> — <reason, max 4 words> | <pick> | <pick>
        B: <alternative pick> — <reason> | <pick>
        A is the best line, picks in the order to do them (buy, pick, socket, reroll or save). 1–3 picks per line. Add B only if there is a real alternative. Reasons optional. If the screen shows no decision, give the most useful next buy as A.
        Optionally one last line: TIP: <one tip from community-tips.md that fits this exact screen, max 20 words>. Leave it out unless one clearly fits. Tips never override A/B, which come from game data and win stats.
        """;

    /// First line "SEEN: hero | teammates | difficulty" → those three, else null. Hidden from the card.
    public static string[] Seen(string text)
    {
        var first = text.Split('\n')[0];
        if (!first.StartsWith("SEEN:")) return null;
        var p = first.Substring(5).Split('|').Select(x => x.Trim()).ToArray();
        return p.Length == 3 ? p : null;
    }
    /// Answer without the SEEN line.
    public static string Visible(string text)
    {
        if (!text.StartsWith("SEEN") && !"SEEN:".StartsWith(text)) return text;
        int nl = text.IndexOf('\n');
        return nl < 0 ? "" : text.Substring(nl + 1).Trim('\r', '\n');
    }
    /// "A: pick — why | pick" / "B: …" lines → [A picks, B picks]. Empty when there is no A line.
    public static List<List<Pick>> Options(string text)
    {
        var found = new Dictionary<char, List<Pick>>();
        foreach (var raw in text.Split('\n'))
        {
            var l = raw.Replace("*", "").Trim('-', '•', '#', ' ', '\t', '\r');
            if (l.Length < 3 || (l[0] != 'A' && l[0] != 'B') || l[1] != ':') continue;
            found[l[0]] = l.Substring(2).Split('|').Take(3).Select(part =>
            {
                int i = part.IndexOf(" — ", StringComparison.Ordinal); if (i < 0) i = part.IndexOf(" - ", StringComparison.Ordinal);
                return i < 0 ? new Pick { Name = part.Trim(), Why = "" } : new Pick { Name = part.Substring(0, i).Trim(), Why = part.Substring(i + 3).Trim() };
            }).Where(p => p.Name != "").ToList();
        }
        var o = new List<List<Pick>>();
        if (!found.TryGetValue('A', out var a) || a.Count == 0) return o;
        o.Add(a);
        if (found.TryGetValue('B', out var b) && b.Count > 0) o.Add(b);
        return o;
    }
    /// Optional "TIP: …" line; null when absent or "none".
    public static string Tip(string text)
    {
        foreach (var raw in text.Split('\n'))
        {
            var l = raw.Replace("*", "").Trim();
            if (!l.StartsWith("tip:", StringComparison.OrdinalIgnoreCase)) continue;
            var t = l.Substring(4).Trim();
            return t == "" || t.Equals("none", StringComparison.OrdinalIgnoreCase) ? null : t;
        }
        return null;
    }
}

// ---------------------------------------------------------------- Dota Game State Integration (localhost only)

static class Gsi
{
    static readonly object gate = new object();
    static Obj latest; static DateTime at; static string loggedMap = "";

    /// Dota's cfg folder in any Steam library, or null.
    public static string DotaCfg()
    {
        var steam = (Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamPath", null) as string ?? @"C:\Program Files (x86)\Steam").Replace('/', '\\');
        var libs = new List<string> { steam };
        try { libs.AddRange(Libraries(File.ReadAllText(Path.Combine(steam, "steamapps", "libraryfolders.vdf")))); } catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { }
        return libs.OrderByDescending(l => File.Exists(Path.Combine(l, "steamapps", "appmanifest_570.acf")))   // where Steam says Dota is, not a leftover folder
            .Select(l => Path.Combine(l, @"steamapps\common\dota 2 beta\game\dota\cfg")).FirstOrDefault(Directory.Exists);
    }
    public static IEnumerable<string> Libraries(string vdf) => Regex.Matches(vdf, "\"path\"\\s+\"([^\"]+)\"").Cast<Match>().Select(m => m.Groups[1].Value.Replace(@"\\", @"\"));

    static string CfgFile(string dota) => Path.Combine(dota, "gamestate_integration", "gamestate_integration_midway.cfg");
    public static bool Installed { get { var d = DotaCfg(); return d != null && File.Exists(CfgFile(d)); } }
    public static string Install()
    {
        var dota = DotaCfg();
        if (dota == null) return "Dota folder not found";
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(CfgFile(dota)));
            File.WriteAllText(CfgFile(dota), $$"""
                "Midway Overlay"
                {
                    "uri"       "http://127.0.0.1:{{Cfg.GsiPort}}/"
                    "timeout"   "5.0"
                    "buffer"    "0.5"
                    "throttle"  "1.0"
                    "heartbeat" "10.0"
                    "data" { "provider" "1" "map" "1" "player" "1" "hero" "1" "abilities" "1" "items" "1" }
                }
                """);
            return "GSI config installed";
        }
        catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { return "GSI install failed: " + e.Message; }
    }

    public static void Start()
    {
        var l = new TcpListener(IPAddress.Loopback, Cfg.GsiPort);
        try { l.Start(); } catch (SocketException e) { Cfg.Log("gsi: port " + Cfg.GsiPort + " unavailable: " + e.Message); return; }
        Task.Run(async () =>
        {
            while (true)
                try { var c = await l.AcceptTcpClientAsync(); _ = Task.Run(() => Receive(c)); }
                catch (SocketException) { await Task.Delay(200); }   // that caller gave up; keep listening
        });
    }
    static void Receive(TcpClient c)
    {
        try
        {
            using (c)
            {
                c.ReceiveTimeout = 5000;
                var s = c.GetStream(); var buf = new MemoryStream(); var chunk = new byte[65536]; int n;
                while (buf.Length < 4 << 20 && (n = s.Read(chunk, 0, chunk.Length)) > 0)
                {
                    buf.Write(chunk, 0, n);
                    var all = Encoding.GetEncoding(28591).GetString(buf.GetBuffer(), 0, (int)buf.Length);   // latin1: 1 char = 1 byte
                    int head = all.IndexOf("\r\n\r\n", StringComparison.Ordinal);
                    if (head < 0) continue;
                    var m = Regex.Match(all.Substring(0, head), @"content-length:\s*(\d{1,8})", RegexOptions.IgnoreCase);
                    int len = m.Success ? int.Parse(m.Groups[1].Value) : 0;
                    if (buf.Length - head - 4 < len) continue;
                    var j = Json.Read(Encoding.UTF8.GetString(buf.GetBuffer(), head + 4, len));
                    if (j != null) lock (gate) { latest = j; at = DateTime.UtcNow; }
                    var ok = Encoding.ASCII.GetBytes("HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");
                    s.Write(ok, 0, ok.Length);
                    return;
                }
            }
        }
        catch (Exception e) when (e is IOException || e is SocketException || e is ObjectDisposedException) { }   // Dota hung up; the next tick resends
    }

    static Obj Fresh() { lock (gate) return latest != null && (DateTime.UtcNow - at).TotalSeconds < 20 ? latest : null; }
    /// Hero internal name, only while Dota is sending fresh data from a Midway game; else null.
    public static string HeroName() { var j = Fresh(); return j != null && IsMidway(j) ? Json.Str(j, "hero", "name") ?? "?" : null; }
    public static string Summary() { var j = Fresh(); return j == null ? null : Summarize(j); }

    public static bool IsMidway(Obj j)
    {
        var m = Json.Write(Json.Get(j, "map")).ToLowerInvariant();
        bool yes = m.Contains("dark_carnival") || m.Contains("midway");
        var state = (yes ? "midway " : "not midway ") + (Json.Str(j, "map", "name") ?? "-");
        if (state != loggedMap) { loggedMap = state; Cfg.Log("gsi map: " + state); }
        return yes;
    }

    public static string Summarize(Obj j)
    {
        var parts = new List<string>();
        var name = Json.Str(j, "hero", "name");
        if (name != null) parts.Add("hero " + name.Replace("npc_dota_hero_", "") + " L" + (Json.Get(j, "hero", "level") ?? "?"));
        if (Json.Get(j, "player", "gold") is object g) parts.Add("gold " + g);
        if (Json.Get(j, "items") is Obj items)
        {
            var names = items.OrderBy(k => k.Key, StringComparer.Ordinal).Select(k => new { k.Key, N = Json.Str(k.Value, "name") }).Where(x => x.N != null && x.N != "empty")
                .Select(x => (x.Key.StartsWith("stash") ? "stash:" : "") + x.N.Replace("item_", "")).ToList();
            if (names.Count > 0) parts.Add("items " + string.Join(", ", names));
        }
        if (Json.Get(j, "abilities") is Obj abs)
        {
            var ab = abs.OrderBy(k => k.Key, StringComparer.Ordinal).Where(k => Json.Str(k.Value, "name") != null).Select(k => Json.Str(k.Value, "name") + " " + (Json.Get(k.Value, "level") ?? 0)).ToList();
            if (ab.Count > 0) parts.Add("abilities " + string.Join(", ", ab));
        }
        if (Json.Get(j, "map", "clock_time") is int t) parts.Add("clock " + t / 60 + ":" + Math.Abs(t % 60).ToString("00"));
        return parts.Count == 0 ? null : string.Join(" · ", parts);
    }
}

// ---------------------------------------------------------------- Claude API
// Raw HTTPS, not the Anthropic NuGet package: its DLLs would end the single-exe download, and this is the exact request the Mac app sends.

/// Rebuilds the assistant message from SSE events, keeping thinking blocks + signatures intact for replay.
class StreamAcc
{
    public readonly List<Obj> Blocks = new List<Obj>();
    public Obj Usage = new Obj();
    public string Stop;
    public string Text => string.Concat(Blocks.Where(b => Json.Str(b, "type") == "text").Select(b => Json.Str(b, "text")));
    public object Use(string k) => Json.Get(Usage, k) ?? 0;

    public void Feed(string line)
    {
        if (!line.StartsWith("data:")) return;
        var e = Json.Read(line.Substring(5).Trim());
        switch (Json.Str(e, "type"))
        {
            case "message_start": Usage = Json.Get(e, "message", "usage") as Obj ?? Usage; break;
            case "content_block_start": if (Json.Get(e, "content_block") is Obj nb) Blocks.Add(nb); break;
            case "content_block_delta":
                if (!(Json.Get(e, "index") is int i) || i >= Blocks.Count) break;
                var b = Blocks[i];
                switch (Json.Str(e, "delta", "type"))
                {
                    case "text_delta": b["text"] = Json.Str(b, "text") + Json.Str(e, "delta", "text"); break;
                    case "thinking_delta": b["thinking"] = Json.Str(b, "thinking") + Json.Str(e, "delta", "thinking"); break;
                    case "signature_delta": b["signature"] = Json.Str(e, "delta", "signature"); break;
                }
                break;
            case "message_delta":
                Stop = Json.Str(e, "delta", "stop_reason") ?? Stop;
                if (Json.Get(e, "usage") is Obj u) foreach (var kv in u) Usage[kv.Key] = kv.Value;
                break;
            case "error": throw new Exception(Json.Str(e, "error", "message") ?? "stream error");
        }
    }
}

static class Claude
{
    public static Obj Body(string model, IEnumerable<Obj> messages, int maxTokens) => new Obj
    {
        ["model"] = model,
        ["max_tokens"] = maxTokens,
        ["output_config"] = new Obj { ["effort"] = "low" },   // low effort = fast; thinking stays adaptive
        // safety net: a thinking block whose prefix no longer matches is dropped instead of a 400
        ["thinking"] = new Obj { ["type"] = "adaptive", ["block_binding"] = new Obj { ["prefix_mismatch_behavior"] = "drop_block" } },
        ["fallbacks"] = "default",
        ["system"] = new object[] { new Obj {
            ["type"] = "text",
            ["text"] = "You are the dota2-midway build advisor. The user is mid-game: be terse, no preamble. This conversation is one run; remember earlier buys and picks. Skill files follow.\n\n" + Skill.Core(),
            ["cache_control"] = new Obj { ["type"] = "ephemeral", ["ttl"] = "1h" } } },
        ["messages"] = messages.ToArray(),
        ["stream"] = true,
        ["cache_control"] = new Obj { ["type"] = "ephemeral" },   // auto breakpoint walks with the run
    };

    static readonly Lazy<HttpClient> http = new Lazy<HttpClient>(() => new HttpClient(Cfg.Demo ? (HttpMessageHandler)new DemoApi() : new HttpClientHandler()) { Timeout = TimeSpan.FromSeconds(120) });

    /// One streamed turn. The whole call is capped at 3 minutes so a dead connection can't leave the button spinning.
    public static async Task Turn(string key, Obj body, StreamAcc acc)
    {
        using (var req = new HttpRequestMessage(HttpMethod.Post, "https://api.anthropic.com/v1/messages"))
        using (var cap = new CancellationTokenSource(TimeSpan.FromMinutes(3)))
        {
            req.Headers.Add("x-api-key", key);
            req.Headers.Add("anthropic-version", "2026-10-21");
            req.Headers.Add("anthropic-beta", "server-side-fallback-2026-07-01,thinking-binding-controls-2026-08-01");
            req.Content = new StringContent(Json.Write(body), Encoding.UTF8, "application/json");
            try
            {
                using (var resp = await http.Value.SendAsync(req, HttpCompletionOption.ResponseHeadersRead, cap.Token).ConfigureAwait(false))
                using (cap.Token.Register(resp.Dispose))
                {
                    if (!resp.IsSuccessStatusCode)
                    {
                        var t = await resp.Content.ReadAsStringAsync().ConfigureAwait(false);
                        throw new Exception("API " + (int)resp.StatusCode + ": " + (Json.Str(Json.Read(t), "error", "message") ?? t));
                    }
                    using (var r = new StreamReader(await resp.Content.ReadAsStreamAsync().ConfigureAwait(false), Encoding.UTF8))
                    {
                        string line;
                        while ((line = await r.ReadLineAsync().ConfigureAwait(false)) != null) acc.Feed(line);
                    }
                }
            }
            catch (Exception) when (cap.IsCancellationRequested) { throw new Exception("Claude took too long. Try again."); }
            catch (OperationCanceledException) { throw new Exception("No reply from Claude. Check your connection and try again."); }
        }
    }
}

/// --demo: answers from a canned stream and logs what the app would have sent, so the whole app can be tried and tested without a key.
class DemoApi : HttpMessageHandler
{
    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage req, CancellationToken ct)
    {
        var body = Json.Read(await req.Content.ReadAsStringAsync());
        var msgs = (object[])body["messages"];
        var content = Json.Get(msgs.Last(), "content") as object[];
        var img = content == null ? null : Json.Str(content[0], "source", "data");
        var text = content == null ? "" : Json.Str(content[1], "text");
        if (img != null) File.WriteAllBytes(Path.Combine(Cfg.DataDir, "demo-shot.jpg"), Convert.FromBase64String(img));
        Cfg.Log("demo request: messages=" + msgs.Length + " image=" + (img == null ? 0 : img.Length) + " live=" + (Regex.Match(text, "Live game data[^\n]*").Value));
        await Task.Delay(1500, ct);
        var answer = "SEEN: Axe | Lina, Sniper, Oracle | 3 Jester\nA: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart\nTIP: Skip Daedalus parts with an Eldritch slot; wait for a clean copy";
        var sse = new StringBuilder("data: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":4}}}\n\ndata: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n");
        foreach (var part in answer.Split(' '))
            sse.Append("data: " + Json.Write(new Obj { ["type"] = "content_block_delta", ["index"] = 0, ["delta"] = new Obj { ["type"] = "text_delta", ["text"] = part + " " } }) + "\n\n");
        sse.Append("data: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\"},\"usage\":{\"output_tokens\":60}}\n\n");
        return new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(sse.ToString(), Encoding.UTF8, "text/event-stream") };
    }
}

// ---------------------------------------------------------------- windows

static class Win
{
    [DllImport("user32.dll", SetLastError = true)] public static extern bool RegisterHotKey(IntPtr h, int id, uint mods, uint vk);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int ht, uint flags);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool DestroyIcon(IntPtr h);
    [DllImport("user32.dll", SetLastError = true)] static extern bool UpdateLayeredWindow(IntPtr h, IntPtr dst, IntPtr pos, ref Size size, IntPtr src, ref Point srcPos, int key, ref Blend blend, int flags);
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr h);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr h, IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
    [DllImport("dwmapi.dll")] public static extern int DwmFlush();
    [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int value, int size);
    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct Blend { public byte Op, Flags, Alpha, Format; }

    /// Display scale (1 = 100%).
    public static readonly float S = Scale();
    static float Scale() { using (var g = Graphics.FromHwnd(IntPtr.Zero)) return g.DpiX / 96f; }   // ponytail: main display's scale everywhere; per-monitor if a mixed-DPI user complains
    public static int Px(float v) => (int)Math.Round(v * S);

    /// Smooth-edged window from a bitmap with transparency.
    public static void Paint(IntPtr h, Bitmap b, byte alpha)
    {
        IntPtr screen = GetDC(IntPtr.Zero), mem = CreateCompatibleDC(screen), bmp = b.GetHbitmap(Color.FromArgb(0)), old = SelectObject(mem, bmp);
        try
        {
            var size = b.Size; var zero = Point.Empty; var blend = new Blend { Alpha = alpha, Format = 1 };
            UpdateLayeredWindow(h, screen, IntPtr.Zero, ref size, mem, ref zero, 0, ref blend, 2);
        }
        finally { SelectObject(mem, old); DeleteObject(bmp); DeleteDC(mem); ReleaseDC(IntPtr.Zero, screen); }
    }
    public static Icon ToIcon(Bitmap b)
    {
        var h = b.GetHicon();
        try { using (var i = Icon.FromHandle(h)) return (Icon)i.Clone(); } finally { DestroyIcon(h); }
    }
}

/// Topmost window that never takes focus from the game.
class Overlay : Form
{
    readonly bool layered;
    public Overlay(bool layered)
    {
        this.layered = layered;
        FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; AutoScaleMode = AutoScaleMode.None;
    }
    protected override bool ShowWithoutActivation => true;
    protected override CreateParams CreateParams
    {
        get { var p = base.CreateParams; p.ExStyle |= 0x08000088 | (layered ? 0x80000 : 0); return p; }   // no-activate, tool window, topmost
    }
    protected override void WndProc(ref Message m)
    {
        if (m.Msg == 0x21) { m.Result = (IntPtr)3; return; }   // WM_MOUSEACTIVATE → click without activating
        base.WndProc(ref m);
    }
    public void Raise() => Win.SetWindowPos(Handle, (IntPtr)(-1), 0, 0, 0, 0, 0x13);   // topmost, keep size/position, no activate
}

/// Round floating button: click = ask, drag = move, right-click = menu.
class Orb : Overlay
{
    public Action Clicked = () => { }, Hotkey = () => { };
    bool live, busy, hidden, down; Point grab; int moved, angle;
    readonly System.Windows.Forms.Timer spin = new System.Windows.Forms.Timer { Interval = 60 };
    static readonly int D = Win.Px(44);
    public bool Live { set { if (live != value) { live = value; Render(); } } }
    public bool Busy { set { busy = value; spin.Enabled = value; Render(); } }
    /// Invisible but still there: keeps the button out of the screenshot.
    public bool Out { set { hidden = value; Render(); } }

    public Orb() : base(true)
    {
        Size = new Size(D, D);
        spin.Tick += (s, e) => { angle = (angle + 24) % 360; Render(); };
        var saved = (Cfg.Get("orb") ?? "").Split(',');
        if (saved.Length == 2 && int.TryParse(saved[0], out var x) && int.TryParse(saved[1], out var y)) Location = new Point(x, y);
        if (saved.Length != 2 || !Screen.AllScreens.Any(s => s.WorkingArea.IntersectsWith(Bounds)))   // first launch, or its screen is gone
        {
            var a = Screen.PrimaryScreen.WorkingArea; Location = new Point(a.Right - Win.Px(60), a.Top + Win.Px(16));
        }
    }
    protected override void OnShown(EventArgs e) { base.OnShown(e); Render(); }
    protected override void WndProc(ref Message m) { if (m.Msg == 0x312) Hotkey(); base.WndProc(ref m); }

    void Render() { if (IsHandleCreated) using (var b = Draw(D, live, busy ? angle : -1)) Win.Paint(Handle, b, (byte)(hidden ? 0 : 255)); }

    /// The button picture: a white circus tent on green (live) or grey, or a spinner. Also the tray icon.
    public static Bitmap Draw(int d, bool live, int angle)
    {
        var b = new Bitmap(d, d, PixelFormat.Format32bppPArgb);
        using (var g = Graphics.FromImage(b))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality;
            float u = d / 44f; g.ScaleTransform(u, u);
            var back = live ? Color.FromArgb(225, 40, 190, 80) : Color.FromArgb(225, 85, 85, 88);
            using (var f = new SolidBrush(back)) g.FillEllipse(f, 2, 2, 40, 40);
            if (angle >= 0) { using (var p = new Pen(Color.White, 3) { StartCap = LineCap.Round, EndCap = LineCap.Round }) g.DrawArc(p, 14, 14, 16, 16, angle, 260); return b; }
            using (var stripe = new SolidBrush(back))
            {
                g.FillPolygon(Brushes.White, new[] { new PointF(22, 13), new PointF(34, 23), new PointF(10, 23) });   // roof
                g.FillRectangle(Brushes.White, 12, 24, 20, 8);                                                        // walls
                g.FillPolygon(Brushes.White, new[] { new PointF(22, 8), new PointF(28, 10), new PointF(22, 12) });    // flag
                g.FillPolygon(stripe, new[] { new PointF(22, 24.5f), new PointF(25.5f, 32), new PointF(18.5f, 32) }); // door
                g.FillRectangle(stripe, 15.5f, 24, 1.2f, 8); g.FillRectangle(stripe, 27.3f, 24, 1.2f, 8);
            }
        }
        return b;
    }

    protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { down = true; grab = Cursor.Position; moved = 0; } }
    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (!down) return;
        var p = Cursor.Position; moved += Math.Abs(p.X - grab.X) + Math.Abs(p.Y - grab.Y);
        Location = new Point(Left + p.X - grab.X, Top + p.Y - grab.Y); grab = p;
    }
    protected override void OnMouseUp(MouseEventArgs e)
    {
        if (!down || e.Button != MouseButtons.Left) return;
        down = false;
        if (moved < Win.Px(4)) Clicked(); else Cfg.Set("orb", Left + "," + Top);
    }
}

/// The answer card. Fades 20 s after the mouse leaves it.
class Card : Overlay
{
    static readonly Color Dim = Color.FromArgb(165, 165, 170), Back = Color.FromArgb(30, 30, 33);
    static Font F(float px, FontStyle s = FontStyle.Regular) => new Font("Segoe UI", px * Win.S, s, GraphicsUnit.Pixel);
    static readonly Font Big = F(14, FontStyle.Bold), Text13 = F(13), Small = F(12), SmallBold = F(12, FontStyle.Bold);
    readonly System.Windows.Forms.Timer fade = new System.Windows.Forms.Timer { Interval = 50 };
    DateTime until;
    public Action<int> Rated = n => { };

    public Card() : base(false)
    {
        BackColor = Back; Opacity = 0.96;
        fade.Tick += (s, e) =>
        {
            if (Bounds.Contains(Cursor.Position)) { until = DateTime.UtcNow.AddSeconds(20); if (Opacity < 0.96) Opacity = 0.96; }
            else if (DateTime.UtcNow > until) { if (Opacity > 0.12) Opacity -= 0.12; else Dismiss(); }
        };
    }
    protected override void OnHandleCreated(EventArgs e) { base.OnHandleCreated(e); int round = 2; try { Win.DwmSetWindowAttribute(Handle, 33, ref round, 4); } catch (DllNotFoundException) { } }   // rounded on Windows 11, square on 10
    public void Dismiss() { fade.Stop(); Hide(); }

    static Label L(string t, Font f, Color c, int top = 0) => new Label
    {
        Text = t, Font = f, ForeColor = c, AutoSize = true, UseMnemonic = false, MaximumSize = new Size(Win.Px(300), 0), Margin = new Padding(0, Win.Px(top), Win.Px(4), Win.Px(2)),
    };
    static FlowLayoutPanel Flow(FlowDirection d, params Control[] c)
    {
        var p = new FlowLayoutPanel { FlowDirection = d, AutoSize = true, AutoSizeMode = AutoSizeMode.GrowAndShrink, WrapContents = d == FlowDirection.LeftToRight, Margin = Padding.Empty };
        if (d == FlowDirection.LeftToRight) p.MaximumSize = new Size(Win.Px(310), 0);
        p.Controls.AddRange(c);
        return p;
    }
    Label Button(string t, Action click)
    {
        var l = L(t, Small, Dim); l.Padding = new Padding(Win.Px(5), Win.Px(2), Win.Px(5), Win.Px(2)); l.Margin = Padding.Empty; l.Cursor = Cursors.Hand;
        l.Click += (s, e) => click(); l.MouseEnter += (s, e) => l.ForeColor = Color.White; l.MouseLeave += (s, e) => l.ForeColor = Dim;
        return l;
    }

    /// Fills the card and puts it next to the button, flipped and clamped to stay on screen. options null/empty → plain text.
    public void Show(Rectangle orb, List<List<Pick>> options, string tip, string text, bool rating)
    {
        SuspendLayout();
        foreach (var old in Controls.Cast<Control>().ToList()) old.Dispose();
        var root = Flow(FlowDirection.TopDown); root.Location = new Point(Win.Px(12), Win.Px(10));
        if (options != null && options.Count > 0)
        {
            for (int i = 0; i < options.Count; i++)
            {
                root.Controls.Add(L(i == 0 ? "Option A" : "Option B", Small, Dim, i == 0 ? 0 : 8));
                for (int n = 0; n < options[i].Count; n++)
                {
                    var p = options[i][n]; var name = L((n + 1) + ". " + p.Name, Big, Color.White);
                    root.Controls.Add(p.Why == "" ? (Control)name : Flow(FlowDirection.LeftToRight, name, L("— " + p.Why, Small, Dim, 2)));
                }
            }
            if (tip != null) { root.Controls.Add(L("Tip · Reddit", SmallBold, Color.FromArgb(255, 214, 10), 8)); root.Controls.Add(L(tip, Small, Dim)); }
        }
        else root.Controls.Add(L(text, Text13, Color.White));
        Controls.Add(root);

        int w = Math.Max(Win.Px(220), root.PreferredSize.Width + Win.Px(20)), y = root.Top + root.PreferredSize.Height + Win.Px(4), x = Win.Px(8);
        if (rating) for (int n = 1; n <= 5; n++) { int v = n; var b = Button(n.ToString(), () => Rated(v)); b.Location = new Point(x, y); Controls.Add(b); x += b.PreferredSize.Width; }
        var close = Button("✕", Dismiss); close.Location = new Point(w - close.PreferredSize.Width - Win.Px(6), y); Controls.Add(close);
        ClientSize = new Size(w, y + close.PreferredSize.Height + Win.Px(6));
        ResumeLayout(true);

        var a = Screen.FromRectangle(orb).WorkingArea; int gap = Win.Px(6);
        int px = orb.Left + orb.Width / 2 > a.Left + a.Width / 2 ? orb.Left - Width - gap : orb.Right + gap;
        Location = new Point(Math.Max(a.Left, Math.Min(px, a.Right - Width)), Math.Max(a.Top, Math.Min(orb.Top, a.Bottom - Height)));
        Opacity = 0.96; until = DateTime.UtcNow.AddSeconds(20); fade.Start();
        if (!Visible) Show();
        Raise();
    }
}

// ---------------------------------------------------------------- app

class App : ApplicationContext
{
    readonly Orb orb = new Orb(); readonly Card card = new Card();
    readonly NotifyIcon tray; readonly ContextMenuStrip menu = new ContextMenuStrip();
    readonly List<Hero> heroes = Skill.Heroes();
    readonly System.Windows.Forms.Timer tick = new System.Windows.Forms.Timer { Interval = 2000 };
    Hero hero; string team = "", diff = "", sentHero, hotkey;
    bool heroManual, diffManual, busy, asking;   // menu overrides win over screen reads; asking = key dialog open
    int run;   // goes up on New run, so an answer still on its way isn't added to the new run's memory
    readonly ToolTip tip = new ToolTip { ShowAlways = true };
    readonly List<Obj> history = new List<Obj>();
    DateTime lastAsk; Tuple<string, string, byte[]> last;   // ask, answer, screenshot: for the 1-5 rating
    System.Speech.Synthesis.SpeechSynthesizer voice;

    string Model => Cfg.CurrentModel(Cfg.Get("model"));
    bool Speak => Cfg.Get("speak") == "1";

    public App()
    {
        menu.Opening += (s, e) => { BuildMenu(); e.Cancel = false; };
        menu.Opened += (s, e) => Win.SetForegroundWindow(menu.Handle);   // so a click elsewhere closes it
        using (var b = Orb.Draw(32, true, -1)) tray = new NotifyIcon { Icon = Win.ToIcon(b), Text = "Midway", ContextMenuStrip = menu, Visible = true };
        orb.ContextMenuStrip = menu;
        orb.Clicked = orb.Hotkey = Ask; card.Rated = Rate;
        orb.Show(); orb.Raise();
        // Alt+Space, else Ctrl+Shift+Space (PowerToys Run and some chat apps take the first)
        hotkey = Win.RegisterHotKey(orb.Handle, 1, 0x4001, 0x20) ? "Alt+Space" : Win.RegisterHotKey(orb.Handle, 1, 0x4006, 0x20) ? "Ctrl+Shift+Space" : null;
        Cfg.Log("start " + Application.ProductVersion + " hotkey=" + (hotkey ?? "none") + " scale=" + Win.S);
        tip.SetToolTip(orb, "Ask about my screen" + (hotkey == null ? "" : " (" + hotkey + ")") + " · drag to move · right-click for menu");
        Gsi.Start();
        if (!Cfg.Demo && !Gsi.Installed) Cfg.Log("gsi: " + Gsi.Install());
        tick.Tick += (s, e) => Tick(); tick.Start();
        orb.BeginInvoke((Action)(() =>   // once the app loop runs, so Quit works while the key dialog is open
        {
            if (Cfg.Key == null) AskForKey();
            if (hotkey != "Alt+Space") Say(hotkey == null ? "No free shortcut. Click the button instead." : "Alt+Space is taken by another app. Use " + hotkey + ".");
        }));
    }

    void Say(string text) => card.Show(orb.Bounds, null, null, text, false);

    void Tick()
    {
        if (!menu.Visible) orb.Raise();   // the game may have come up over us; never cover our own menu
        var name = Gsi.HeroName();
        orb.Live = name != null;
        if (!busy && !heroManual && name != null && Skill.FromGsi(name, heroes) is Hero h) hero = h;
    }

    void BuildMenu()
    {
        menu.Items.Clear();
        ToolStripMenuItem Add(ToolStripItemCollection to, string t, Action a, bool on = false)
        {
            var i = new ToolStripMenuItem(t.Replace("&", "&&")) { Checked = on, Enabled = a != null }; if (a != null) i.Click += (s, e) => a(); to.Add(i); return i;
        }
        var m = menu.Items;
        Add(m, "Ask now" + (hotkey == null ? "" : " (" + hotkey + ")"), Ask);
        m.Add(new ToolStripSeparator());
        var hs = Add(m, "Hero: " + (hero?.Name ?? "auto") + (heroManual ? " (set)" : ""), () => { }).DropDownItems;
        Add(hs, "Auto (read from screen)", () => heroManual = false, !heroManual);
        foreach (var h in heroes) Add(hs, h.Name, () => { hero = h; heroManual = true; }, heroManual && hero == h);
        var ds = Add(m, "Difficulty: " + (diff == "" ? "auto" : diff) + (diffManual ? " (set)" : ""), () => { }).DropDownItems;
        Add(ds, "Auto (read from screen)", () => diffManual = false, !diffManual);
        foreach (var d in Cfg.Difficulties) Add(ds, d, () => { diff = d; diffManual = true; }, diffManual && diff == d);
        if (team != "") Add(m, "Team: " + team, null);
        Add(m, "New run (clear memory)", NewRun);
        Add(m, "Review this run", Review);
        m.Add(new ToolStripSeparator());
        foreach (var kv in Cfg.Models) Add(m, kv.Value, () => { Cfg.Set("model", kv.Key); NewRun(); }, kv.Key == Model);   // thinking blocks are model-scoped
        Add(m, "Read answers aloud", () => { Cfg.Set("speak", Speak ? "0" : "1"); if (!Speak) voice?.SpeakAsyncCancelAll(); }, Speak);
        m.Add(new ToolStripSeparator());
        Add(m, "Reinstall Dota GSI config", () => Say(Gsi.Install() + " · restart Dota"));
        Add(m, "Open log and ratings folder", () => { Directory.CreateDirectory(Cfg.DataDir); Process.Start("explorer.exe", "\"" + Cfg.DataDir + "\""); });
        Add(m, "Set API key…", AskForKey);
        Add(m, "Quit", () => { tray.Visible = false; ExitThread(); });
    }

    void NewRun() { run++; history.Clear(); sentHero = null; Say("New run. Memory cleared."); }

    void AskForKey()
    {
        if (asking) return;
        asking = true;
        try { KeyDialog(); } finally { asking = false; }
    }
    void KeyDialog()
    {
        using (var f = new Form { Text = "Midway: Anthropic API key", ClientSize = new Size(Win.Px(380), Win.Px(120)), FormBorderStyle = FormBorderStyle.FixedDialog, MaximizeBox = false, MinimizeBox = false, StartPosition = FormStartPosition.CenterScreen, TopMost = true, AutoScaleMode = AutoScaleMode.None, Font = new Font("Segoe UI", 13 * Win.S, GraphicsUnit.Pixel) })
        {
            var box = new TextBox { UseSystemPasswordChar = true, Location = new Point(Win.Px(14), Win.Px(48)), Width = Win.Px(352) };
            var save = new Button { Text = "Save", DialogResult = DialogResult.OK, Location = new Point(Win.Px(196), Win.Px(82)), Size = new Size(Win.Px(82), Win.Px(28)) };
            var cancel = new Button { Text = "Cancel", DialogResult = DialogResult.Cancel, Location = new Point(Win.Px(284), Win.Px(82)), Size = new Size(Win.Px(82), Win.Px(28)) };
            f.Controls.AddRange(new Control[] { new Label { Text = "Stored encrypted for your Windows account.\nGet one at console.anthropic.com → API Keys.", AutoSize = true, Location = new Point(Win.Px(12), Win.Px(8)) }, box, save, cancel });
            f.AcceptButton = save; f.CancelButton = cancel;
            f.Shown += (s, e) => f.Activate();
            if (f.ShowDialog() == DialogResult.OK && box.Text.Trim() != "") Cfg.Key = box.Text.Trim();
        }
    }

    /// The display Dota is on (else the main one) → JPEG, long edge ≤1568 px.
    static byte[] Screenshot()
    {
        var dota = Process.GetProcessesByName("dota2").Select(p => p.MainWindowHandle).FirstOrDefault(h => h != IntPtr.Zero);
        var r = (dota == IntPtr.Zero ? Screen.PrimaryScreen : Screen.FromHandle(dota)).Bounds;
        float k = Math.Min(1f, 1568f / Math.Max(r.Width, r.Height));
        using (var full = new Bitmap(r.Width, r.Height, PixelFormat.Format24bppRgb))
        using (var small = new Bitmap((int)(r.Width * k), (int)(r.Height * k), PixelFormat.Format24bppRgb))
        {
            using (var g = Graphics.FromImage(full)) g.CopyFromScreen(r.Location, Point.Empty, r.Size);
            using (var g = Graphics.FromImage(small)) { g.InterpolationMode = InterpolationMode.HighQualityBicubic; g.DrawImage(full, 0, 0, small.Width, small.Height); }
            if (IsBlack(small)) throw new Exception("The screenshot is black. In Dota: Settings → Video → Display Mode → Borderless Window.");
            using (var ms = new MemoryStream())
            using (var q = new EncoderParameters(1))
            {
                q.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 70L);
                small.Save(ms, ImageCodecInfo.GetImageEncoders().First(c => c.FormatID == ImageFormat.Jpeg.Guid), q);
                return ms.ToArray();
            }
        }
    }
    public static bool IsBlack(Bitmap b)
    {
        for (int i = 0; i < 40; i++) for (int j = 0; j < 40; j++)
        {
            var c = b.GetPixel(b.Width * i / 40, b.Height * j / 40);
            if (c.R > 12 || c.G > 12 || c.B > 12) return false;
        }
        return true;
    }

    /// Fill non-manual state from what Claude read off the screen.
    void ApplySeen(string[] seen)
    {
        var h = seen[0].ToLowerInvariant();
        if (!heroManual && h.Length > 1)
            hero = heroes.FirstOrDefault(x => x.Name.ToLowerInvariant() == h) ?? heroes.FirstOrDefault(x => h.Contains(x.Name.ToLowerInvariant()) || x.Name.ToLowerInvariant().Contains(h)) ?? hero;
        if (seen[1].Length > 1) team = seen[1];
        var n = seen[2].FirstOrDefault(char.IsDigit);
        if (!diffManual && n != 0) diff = Cfg.Difficulties.FirstOrDefault(x => x[0] == n) ?? diff;
    }

    void Ask()
    {
        if (busy) return;
        if (history.Count >= Cfg.MaxHistory || (DateTime.UtcNow - lastAsk).TotalMinutes > 30) { history.Clear(); sentHero = null; }   // 30 min idle = new run
        lastAsk = DateTime.UtcNow;
        var now = hero;
        var heroFile = now == null || now.Name == sentHero ? "" : Skill.HeroBlock(now) + "\n\n";
        var live = Gsi.Summary();
        var ctx = heroFile
            + "Hero: " + (heroManual && now != null ? now.Name + " (set by me)" : "read from screenshot, bottom portrait" + (now == null ? "" : " (last read: " + now.Name + ")")) + ".\n"
            + "Teammates: read from the top-bar portraits" + (team == "" ? "" : " (last read: " + team + ")") + ".\n"
            + "Difficulty: " + (diffManual ? diff + " (set by me)" : "read from screenshot, top-left" + (diff == "" ? "" : " (last read: " + diff + ")")) + ".\n"
            + "Start your reply with one line exactly: SEEN: <my hero> | <teammate heroes, comma-separated> | <difficulty number and name>.\n"
            + (live == null ? "" : "Live game data (exact, trust over the screenshot): " + live + "\n")
            + "Screenshot of my screen now. Read gold, round, lives, items, souvenirs and what's on offer.\n"
            + Answer.Format.Replace("\r\n", "\n");
        byte[] shot = null; int r = run;
        Send(true, async () =>
        {
            orb.Out = true;
            try { Win.DwmFlush(); await Task.Delay(80); shot = Screenshot(); }   // let Windows hide the button first
            finally { orb.Out = false; }
            return new Obj { ["role"] = "user", ["content"] = new object[] {
                new Obj { ["type"] = "image", ["source"] = new Obj { ["type"] = "base64", ["media_type"] = "image/jpeg", ["data"] = Convert.ToBase64String(shot) } },
                new Obj { ["type"] = "text", ["text"] = ctx } } };
        }, answer =>
        {
            if (heroFile != "" && r == run) sentHero = now.Name;
            last = Tuple.Create(ctx, answer, shot);
            var o = Answer.Options(answer);
            card.Show(orb.Bounds, o, Answer.Tip(answer), answer, true);
            Voice(o.Count > 0 ? o[0][0].Name : answer.Split('\n')[0]);
        });
    }

    void Review()
    {
        if (busy) return;
        if (history.Count == 0) { Say("Nothing to review yet: ask during a run first."); return; }
        var meta = (hero?.Name ?? "?") + " · " + team + " · " + diff;
        Send(false, () => Task.FromResult(new Obj { ["role"] = "user", ["content"] = "Run over. Review this run from our conversation.\nGive 3 short lessons for next time with this hero and team: what to buy, pick or play differently, and what worked. Max 6 lines." }), answer =>
        {
            Cfg.Append("run-reviews.md", "\n## " + Cfg.Now + " · " + meta + "\n" + answer + "\n");
            Say(answer + "\n\nSaved to run-reviews.md");
        });
    }

    void Rate(int n)
    {
        card.Dismiss();
        if (last == null) return;
        var id = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
        try { Directory.CreateDirectory(Path.Combine(Cfg.DataDir, "ratings")); File.WriteAllBytes(Path.Combine(Cfg.DataDir, "ratings", id + ".jpg"), last.Item3); } catch (Exception e) when (e is IOException || e is UnauthorizedAccessException) { }
        Cfg.Append(@"ratings\ratings.jsonl", Json.Write(new Obj { ["id"] = id, ["rating"] = n, ["hero"] = hero?.Name ?? "auto", ["team"] = team, ["difficulty"] = diff, ["model"] = Model, ["ask"] = last.Item1, ["answer"] = last.Item2 }) + "\n");
        last = null;
    }

    void Voice(string text)
    {
        if (!Speak) return;
        try { voice = voice ?? new System.Speech.Synthesis.SpeechSynthesizer { Rate = 2 }; voice.SpeakAsyncCancelAll(); voice.SpeakAsync(text); }
        catch (Exception e) { Cfg.Log("voice: " + e.Message); }   // no voice or audio device installed
    }

    /// Streams one turn. remember: append to run memory.
    async void Send(bool remember, Func<Task<Obj>> makeUser, Action<string> done)
    {
        if (asking) return;
        if (Cfg.Key == null) AskForKey();
        var key = Cfg.Key;
        if (key == null) { Say("No API key set. Right-click the button → Set API key…"); return; }
        busy = true; orb.Busy = true; card.Dismiss();
        int r = run; var model = Model; var acc = new StreamAcc(); string err = null; var clock = Stopwatch.StartNew();
        try
        {
            var user = await makeUser();
            var msgs = history.Concat(new[] { user }).ToList();
            await Task.Run(() => Claude.Turn(key, Claude.Body(model, msgs, 4000), acc));
            if (acc.Stop == "refusal") err = "Claude declined this one. Try again.";
            else if (Answer.Visible(acc.Text) == "") err = "No answer came back (stop: " + (acc.Stop ?? "?") + "). Try again.";
            else if (remember && r == run) { history.Add(user); history.Add(new Obj { ["role"] = "assistant", ["content"] = acc.Blocks.ToArray() }); }
        }
        catch (Exception e) { err = "⚠ " + e.GetBaseException().Message; }
        Cfg.Log("ask " + model + ": " + (err ?? "ok stop=" + acc.Stop + " chars=" + acc.Text.Length) + " · " + (clock.ElapsedMilliseconds / 1000.0).ToString("0.0") + "s · in " + acc.Use("input_tokens")
            + " cached " + acc.Use("cache_read_input_tokens") + " wrote " + acc.Use("cache_creation_input_tokens") + " out " + acc.Use("output_tokens"));
        busy = false; orb.Busy = false;
        if (err != null) { Say(err); return; }
        if (Answer.Seen(acc.Text) is string[] seen) ApplySeen(seen);
        done(Answer.Visible(acc.Text));
    }
}

static class Program
{
    [STAThread]
    static int Main(string[] args)
    {
        Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
        if (args.Contains("--selftest")) return SelfTest.Run();
        if (args.Length > 1 && args[0] == "--cardpng")   // layout check: draws sample cards and the button to PNGs
        {
            using (var c = new Card())
            {
                var t = "A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\nB: Blink Dagger — if you keep dying | Heart\nTIP: Skip Daedalus parts with an Eldritch slot; wait for a clean copy";
                if (args.Contains("text")) c.Show(new Rectangle(900, 100, 44, 44), null, null, "Claude ignored the format and wrote a long paragraph: buy Sange now, then Yasha next wave, and save the rest for Manta because the boss round needs dispels.", true);
                else c.Show(new Rectangle(900, 100, 44, 44), Answer.Options(t), Answer.Tip(t), t, true);
                Application.DoEvents();
                using (var b = new Bitmap(c.Width, c.Height)) { c.DrawToBitmap(b, new Rectangle(Point.Empty, c.Size)); b.Save(args[1], ImageFormat.Png); }
            }
            return 0;
        }
        Cfg.Demo = args.Contains("--demo");
        using (var one = new Mutex(true, @"Local\MidwayOverlay", out var first))
        {
            if (!first) return 0;   // already running
            Application.ThreadException += (s, e) => Cfg.Log("error: " + e.Exception);
            Application.Run(new App());
        }
        return 0;
    }
}

static class SelfTest
{
    static void Check(bool ok, string what) { if (!ok) throw new Exception("FAIL " + what); }
    public static int Run()
    {
        try
        {
            Check(Skill.HasBundle, "skill not built into the exe");
            var hs = Skill.Heroes(); Check(hs.Count >= 31, "heroes.md: " + hs.Count);
            foreach (var h in hs) Check(Skill.Read("references/heroes/" + h.Slug + ".md").Length > 500, "hero file " + h.Slug);
            var core = Skill.Core();
            Check(core.Contains("game-update.md") && core.Contains("Admiral's Cutlass") && !core.Contains("## Sniper — ") && !core.Contains("community-notes.md\">") && !core.Contains("\n## New since client")
                && core.Contains("\n## Valve patch notes") && core.Contains("\n## Cogliacci (true form data)") && !core.Contains("\r") && core.Length < 300000, "core: " + core.Length);
            var sn = Skill.HeroBlock(hs.First(h => h.Name == "Sniper")); Check(sn.Contains("Training Scope") && sn.Contains("## Sniper — "), "hero block");

            var o = Answer.Options("A: Point Booster — Agh in 2 waves | Aghanim's Scepter | Blade Mail\r\nB: Blink Dagger — if you keep dying | Heart");
            Check(o.Count == 2 && o[0].Count == 3 && o[1].Count == 2 && o[0][0].Name == "Point Booster" && o[0][0].Why == "Agh in 2 waves" && o[0][1].Why == "", "options");
            Check(Answer.Options("**A:** Sange | Yasha")[0].Count == 2 && Answer.Options("A: Sange").Count == 1 && Answer.Options("Just buy Sange.").Count == 0 && Answer.Options("A: a|b|c|d")[0].Count == 3, "option shapes");
            Check(Answer.Tip("A: x\n**Tip:** wait") == "wait" && Answer.Tip("A: x") == null && Answer.Tip("TIP: none") == null, "tip");
            var seen = Answer.Seen("SEEN: Axe | Lina, Sniper | 1 Clown\nA: x"); Check(seen[0] == "Axe" && seen[1] == "Lina, Sniper" && seen[2] == "1 Clown" && Answer.Seen("A: x") == null, "seen");
            Check(Answer.Visible("SEEN: Axe | a | 1\nA: x") == "A: x" && Answer.Visible("SEE") == "" && Answer.Visible("A: x") == "A: x", "visible");

            var acc = new StreamAcc();
            foreach (var l in new[] { "data: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":5}}}", "data: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"thinking\",\"thinking\":\"\",\"signature\":\"\"}}",
                "data: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"thinking_delta\",\"thinking\":\"hm\"}}", "data: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"signature_delta\",\"signature\":\"S+/=\"}}",
                "data: {\"type\":\"content_block_start\",\"index\":1,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}", "data: {\"type\":\"content_block_delta\",\"index\":1,\"delta\":{\"type\":\"text_delta\",\"text\":\"BUY: \"}}",
                "data: {\"type\":\"content_block_delta\",\"index\":1,\"delta\":{\"type\":\"text_delta\",\"text\":\"Sange — 🎪\"}}", "data: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\"},\"usage\":{\"output_tokens\":12}}", "event: ping", "" }) acc.Feed(l);
            Check(acc.Text == "BUY: Sange — 🎪" && acc.Stop == "end_turn" && (int)acc.Use("output_tokens") == 12 && (int)acc.Use("input_tokens") == 5, "stream");
            var replay = Json.Read(Json.Write(new Obj { ["b"] = acc.Blocks.ToArray() })); var b0 = ((object[])replay["b"])[0];
            Check(Json.Str(b0, "signature") == "S+/=" && Json.Str(b0, "thinking") == "hm", "thinking block replay");
            bool threw = false; try { acc.Feed("data: {\"type\":\"error\",\"error\":{\"message\":\"Overloaded\"}}"); } catch (Exception e) { threw = e.Message == "Overloaded"; } Check(threw, "stream error");

            var g = Gsi.Summarize(Json.Read("{\"hero\":{\"name\":\"npc_dota_hero_sniper\",\"level\":12},\"player\":{\"gold\":1340},\"items\":{\"slot0\":{\"name\":\"item_blades_of_attack\"},\"slot1\":{\"name\":\"empty\"},\"stash0\":{\"name\":\"item_sange\"}},\"map\":{\"clock_time\":503}}"));
            Check(g == "hero sniper L12 · gold 1340 · items blades_of_attack, stash:sange · clock 8:23", g);
            foreach (var p in new[] { "shredder=timbersaw", "windrunner=windranger", "bex=bex-and-bogg", "keeper_of_the_light=keeper-of-the-light" }) Check(Skill.FromGsi("npc_dota_hero_" + p.Split('=')[0], hs)?.Slug == p.Split('=')[1], p);
            Check(Skill.FromGsi("npc_dota_hero_pudge", hs) == null, "unknown hero");
            Check(Gsi.IsMidway(Json.Read("{\"map\":{\"name\":\"start\",\"customgamename\":\"C:\\\\dota_addons\\\\dark_carnival\"}}")) && !Gsi.IsMidway(Json.Read("{\"map\":{\"name\":\"dota\"}}")) && !Gsi.IsMidway(new Obj()), "midway map");
            Check(Gsi.Libraries("\"0\" { \"path\"\t\t\"D:\\\\Games\\\\Steam\" }").Single() == @"D:\Games\Steam", "steam library");

            Check(Cfg.CurrentModel(null) == Cfg.DefaultModel && Cfg.CurrentModel("claude-opus-5-5") == "claude-opus-5-6" && Cfg.Models.Keys.All(k => Cfg.CurrentModel(k) == k), "model");
            var body = Json.Read(Json.Write(Claude.Body(Cfg.DefaultModel, new Obj[0], 1))); Check(((object[])body["system"]).Length == 1 && Json.Str(((object[])body["system"])[0], "text").EndsWith(core), "request body");
            var enc = ProtectedData.Protect(new byte[] { 1, 2 }, null, DataProtectionScope.CurrentUser); Check(ProtectedData.Unprotect(enc, null, DataProtectionScope.CurrentUser).Length == 2, "key encryption");
            using (var black = new Bitmap(80, 80)) { using (var gr = Graphics.FromImage(black)) gr.Clear(Color.Black); Check(App.IsBlack(black), "black"); black.SetPixel(40, 40, Color.White); Check(!App.IsBlack(black), "not black"); }
            using (var sha = SHA256.Create())
                Console.WriteLine("ok heroes=" + hs.Count + " core=" + core.Length + " sha=" + BitConverter.ToString(sha.ComputeHash(Encoding.UTF8.GetBytes(core))).Replace("-", "").ToLowerInvariant().Substring(0, 16) + " · " + g);
            return 0;
        }
        catch (Exception e) { Console.WriteLine(e.Message.StartsWith("FAIL") ? e.Message : e.ToString()); return 1; }
    }
}
