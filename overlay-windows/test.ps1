# End-to-end check on a real Windows desktop, no API key: a full-screen fake game, live GSI data, the real shortcut, clicks, screenshots.
# Usage: ./test.ps1 build/Midway.exe out
param([string]$Exe, [string]$Out)
$ErrorActionPreference = 'Stop'
$Exe = (Resolve-Path $Exe).Path; New-Item -ItemType Directory -Force $Out | Out-Null; $Out = (Resolve-Path $Out).Path
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class U {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  public static string Front() { var s = new StringBuilder(200); GetWindowText(GetForegroundWindow(), s, 200); return s.ToString(); }
}
'@
[void][U]::SetProcessDPIAware()
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
function Shot($name) { $i = New-Object Drawing.Bitmap $b.Width, $b.Height; $g = [Drawing.Graphics]::FromImage($i); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $i.Save("$Out\$name.png"); $i }
function Check($ok, $what) { if ($ok) { "ok   $what" } else { $script:fail++; "FAIL $what" } }
function Click($x, $y) { [void][U]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 200; [U]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [U]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero) }
function Log { if (Test-Path $log) { Get-Content $log -Raw -Encoding UTF8 } else { '' } }
function Until($sec, [scriptblock]$ok) { for ($i = 0; $i -lt $sec * 4; $i++) { if (& $ok) { return $true }; Start-Sleep -Milliseconds 250 }; $false }
$fail = 0; $log = "$env:LOCALAPPDATA\Midway\overlay.log"; Remove-Item -Recurse -Force "$env:LOCALAPPDATA\Midway" -ErrorAction SilentlyContinue

# borderless full-screen "game" in its own process
$game = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-Command', @"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
`$f = New-Object Windows.Forms.Form -Property @{ Text = 'FakeDota'; FormBorderStyle = 'None'; WindowState = 'Maximized'; BackColor = 'DarkSlateBlue' }
`$f.Controls.Add((New-Object Windows.Forms.Label -Property @{ Text = 'FAKE DOTA  gold 2400'; ForeColor = 'White'; AutoSize = `$true; Left = 80; Top = 200; Font = (New-Object Drawing.Font 'Segoe UI', 30) }))
`$f.Add_Shown({ `$f.Activate() }); [Windows.Forms.Application]::Run(`$f)
"@
[void](Until 20 { [U]::Front() -eq 'FakeDota' })
if ([U]::Front() -ne 'FakeDota') { Click 300 600; Start-Sleep 1 }

$app = Start-Process $Exe '--demo' -PassThru
Check (Until 15 { (Log) -match 'start .* hotkey=' }) 'app starts'
Start-Sleep 2
$front = [U]::Front(); Check ($front -eq 'FakeDota') "game keeps focus after start (front: '$front')"

$gsi = '{"map":{"name":"start","customgamename":"C:\\dota_addons\\dark_carnival","clock_time":503},"player":{"gold":2400},"hero":{"name":"npc_dota_hero_axe","level":9},"items":{"slot0":{"name":"item_blink"}}}'
$r = Invoke-WebRequest http://127.0.0.1:3070/ -Method Post -Body $gsi -ContentType 'application/json' -UseBasicParsing; Check ($r.StatusCode -eq 200) 'live data accepted'
Check (Until 6 { (Log) -match 'gsi map: midway' }) 'Midway game detected'
Start-Sleep 1
$i = Shot '1-button'
$s = $i.Width; $cx = $wa.Right - 38; $cy = $wa.Top + 38   # button centre at 100% scale
$c = $i.GetPixel($cx - 15, $cy); Check ($c.G -gt 150 -and $c.R -lt 100) "button is green over the game ($c)"

# the real shortcut
$keys = if ((Log) -match 'hotkey=Alt\+Space') { 0x12, 0x20 } else { 0x11, 0x10, 0x20 }
foreach ($k in $keys) { [U]::keybd_event($k, 0, 0, [UIntPtr]::Zero) }; [array]::Reverse($keys); foreach ($k in $keys) { [U]::keybd_event($k, 0, 2, [UIntPtr]::Zero) }
Start-Sleep -Milliseconds 900; [void](Shot '2-asking')
Check (Until 15 { (Log) -match 'ask claude-sonnet-5-6: ok' }) 'shortcut asks and gets an answer'
Start-Sleep 1; [void](Shot '3-card')
$l = Log
Check ($l -match 'live=Live game data.*hero axe L9 · gold 2400 · items blink') 'live data is in the request'
$shot = [Drawing.Bitmap]::FromFile("$env:LOCALAPPDATA\Midway\demo-shot.jpg"); $k = $shot.Width / $b.Width
Check ([Math]::Max($shot.Width, $shot.Height) -le 1568 -and $shot.Width -ge 1000) "screenshot size $($shot.Width)x$($shot.Height)"
$c = $shot.GetPixel([int](($cx - 15) * $k), [int]($cy * $k)); Check ($c.G -lt 120) "button is not in the screenshot sent ($c)"
$shot.Dispose(); Copy-Item "$env:LOCALAPPDATA\Midway\demo-shot.jpg" "$Out\sent-to-claude.jpg"
$front = [U]::Front(); Check ($front -eq 'FakeDota') "game keeps focus with the card up (front: '$front')"

# click the button: a second ask in the same run, so the history is replayed
Click $cx $cy
Check (Until 15 { (Log) -match 'demo request: messages=3' }) 'clicking the button asks again, with run memory'
Start-Sleep 3
$front = [U]::Front(); Check ($front -eq 'FakeDota') "game keeps focus after a click (front: '$front')"

# rate the answer: find the card's "3" from the card window itself
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$three = [Windows.Automation.AutomationElement]::RootElement.FindFirst('Descendants', (New-Object Windows.Automation.AndCondition (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::ProcessIdProperty), $app.Id), (New-Object Windows.Automation.PropertyCondition ([Windows.Automation.AutomationElement]::NameProperty), '3')))
if ($three) { $q = $three.Current.BoundingRectangle; Click ([int]($q.X + $q.Width / 2)) ([int]($q.Y + $q.Height / 2)) }
Check (Until 5 { (Test-Path "$env:LOCALAPPDATA\Midway\ratings\ratings.jsonl") -and (Get-Content "$env:LOCALAPPDATA\Midway\ratings\ratings.jsonl" -Raw) -match '"rating":3' }) 'rating is saved'
[void](Shot '4-rated')

# right-click menu
[void][U]::SetCursorPos($cx, $cy); [U]::mouse_event(8, 0, 0, 0, [UIntPtr]::Zero); [U]::mouse_event(16, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep 2; [void](Shot '5-menu')
Check (-not $app.HasExited) 'still running'
Check (-not ((Log) -match 'error:')) 'no errors logged'
Stop-Process $app.Id -Force -ErrorAction SilentlyContinue; Start-Sleep 1

# first run for real: the key dialog, then a live call that Claude must refuse (dummy key), which proves the connection and the error card
$env:ANTHROPIC_API_KEY = ''; $app = Start-Process $Exe -PassThru
Check (Until 15 { [U]::Front() -like 'Midway: Anthropic*' }) 'key dialog opens and has focus'
[void](Shot '6-key'); [Windows.Forms.SendKeys]::SendWait('dummy-key-for-test{ENTER}')
$key = "$env:LOCALAPPDATA\Midway\key.bin"
Check (Until 5 { Test-Path $key }) 'key is saved'
Check (-not ([Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes($key)) -match 'dummy')) 'key is encrypted on disk'
Start-Sleep 1; Click $cx $cy
Check (Until 30 { (Log) -match 'API 401' }) 'reaches Claude, and a bad key gives a clear error'
Start-Sleep 1; [void](Shot '7-bad-key')
Stop-Process $app.Id, $game.Id -Force -ErrorAction SilentlyContinue
"--- log"; Log
if ($fail) { "$fail failed"; exit 1 } else { 'all passed' }
