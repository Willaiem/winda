# Starts build\winda.exe on a copy of the sample folder and runs steps against it. Start it through hidden.ps1.
# Steps, one per line:
#   invoke:NAME  last:NAME (the rightmost menu entry of that name)  select:NAME  add:NAME  menu:NAME  set:NAME=TEXT  key:VK  wait:MS  drop:N (the filter arrow of column N)  ls  need:FILE (stops unless the test folder has it)  tree:TEXT  shot:FILE  folder:PATH (first line only)
#   rclick:X,Y (a right click in the native file list)  dialog:FILE (a picture of the open dialog)  press:ID (a button of the dialog)  dkey:VK (a key for the list in the dialog)  bars (how far each list scrolls)  now:TEXT (what is selected)  wizard:FILE (a picture of the extraction wizard)  use:TEXT (time since the start, CPU time in ms and memory in MB)  keys:VK,N (a key held down for N repeats)  hold:VK  free:VK (a key that counts as held, such as 16)  hit:NAME (a classic button)  ekey:TEXT (ends a native rename with that name)
param([Parameter(Mandatory)][string[]]$Steps, [string]$Exe = "$PSScriptRoot\..\build\winda.exe", [switch]$Native)
$ErrorActionPreference = 'Stop'
$work = [IO.Path]::GetFullPath("$PSScriptRoot\..\build\work-$PID")
Copy-Item -Recurse "$PSScriptRoot\..\build\sample" $work
$folder = $work
if ($Steps[0] -like 'folder:*') { $folder = $Steps[0].Substring(7); $Steps = $Steps[1..($Steps.Count - 1)] }
Add-Type -AssemblyName System.Drawing
$uia = [Reflection.Assembly]::LoadWithPartialName('UIAutomationClient'); Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
Add-Type -ReferencedAssemblies System.Collections, System.Runtime -TypeDefinition @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class D {
  public delegate bool P(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Ri, B; }
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr h, P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
  [DllImport("user32.dll")] static extern bool GetKeyboardState(byte[] k);
  [DllImport("user32.dll")] static extern bool SetKeyboardState(byte[] k);
  [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
  // Tells one window that a key is held. No input is made.
  public static bool Hold(IntPtr h, int vk, bool on) { uint p; uint t = GetWindowThreadProcessId(h, out p), me = GetCurrentThreadId(); if (on && !AttachThreadInput(me, t, true)) return false; var k = new byte[256]; GetKeyboardState(k); k[vk] = (byte)(on ? 0x80 : 0); if (vk == 16) k[160] = k[16]; bool r = SetKeyboardState(k); if (!on) AttachThreadInput(me, t, false); return r; }
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr GetProp(IntPtr h, string n);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  public static List<string> Drops(IntPtr top) { var o = new List<string>(); P f = (h, l) => { R r; GetWindowRect(h, out r); o.Add(h + " " + Cls(h) + " visible=" + IsWindowVisible(h) + " drop=" + GetProp(h, "OleDropTargetInterface") + " ex=" + GetWindowLong(h, -20).ToString("x") + " " + r.L + "," + r.T + "," + r.Ri + "," + r.B); return true; }; f(top, IntPtr.Zero); EnumChildWindows(top, f, IntPtr.Zero); return o; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string n);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out R p);
  [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint t, byte[] i);
  public static string Mouse(IntPtr top, uint m, int w) { uint q; uint t = GetWindowThreadProcessId(top, out q); var i = new byte[72]; i[0] = 72; GetGUIThreadInfo(t, i); var c = (IntPtr)BitConverter.ToInt64(i, 24); R p; bool ok = GetCursorPos(out p); PostMessage(c, m, (IntPtr)w, IntPtr.Zero); return "capture " + c + " " + Cls(c) + " cursor " + ok + " " + p.L + "," + p.T; }
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetMenuItemCount(IntPtr m);
  [DllImport("user32.dll")] public static extern bool GetMenuItemRect(IntPtr h, IntPtr m, uint i, out R r);
  [DllImport("user32.dll")] public static extern bool GetMenuInfo(IntPtr m, int[] i);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern bool GetMenuItemInfo(IntPtr m, uint i, bool p, long[] x);
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int n);
  [StructLayout(LayoutKind.Sequential)] public struct WC { public int a; public IntPtr p; public IntPtr n; }
  [DllImport("user32.dll")] public static extern bool GetWindowCompositionAttribute(IntPtr h, ref WC d);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetMenuString(IntPtr m, uint i, StringBuilder s, int n, uint f);
  [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateFont(int h, int w, int e, int o, int b, uint i, uint u, uint s, uint c, uint p, uint q, uint l, uint f, string n);
  [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr d, IntPtr o);
  [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr d);
  [DllImport("gdi32.dll", CharSet = CharSet.Unicode)] static extern bool GetTextExtentPoint32(IntPtr d, string s, int n, out long z);
  public static int Wide(string s, bool bold) { var d = CreateCompatibleDC(IntPtr.Zero); SelectObject(d, CreateFont(-12, 0, 0, 0, bold ? 700 : 400, 0, 0, 0, 1, 0, 0, 5, 0, "Segoe UI")); long z; GetTextExtentPoint32(d, s, s.Length, out z); return (int)z; }
  public static List<string> Menus() { var o = new List<string>(); EnumWindows((h, l) => { if (Cls(h) != "#32768" || !IsWindowVisible(h)) return true; R r; GetWindowRect(h, out r); var m = SendMessage(h, 0x1E1, IntPtr.Zero, IntPtr.Zero); var i = new int[10]; i[0] = 40; i[1] = unchecked((int)0x8000001F); GetMenuInfo(m, i);
    var b = Marshal.AllocHGlobal(16); for (int k = 0; k < 4; k++) Marshal.WriteInt32(b, k * 4, 0); var d = new WC { a = 19, p = b, n = (IntPtr)16 }; bool got = GetWindowCompositionAttribute(h, ref d); string ac = got + " " + Marshal.ReadInt32(b) + " " + Marshal.ReadInt32(b, 4).ToString("x") + " " + Marshal.ReadInt32(b, 8).ToString("x");
    string at = ""; foreach (int k in new[] { 1, 2, 9, 14, 20, 33, 34, 35, 36, 37, 38 }) { int v; int e = DwmGetWindowAttribute(h, k, out v, 4); at += " " + k + "=" + (e == 0 ? v.ToString("x") : "!" + e.ToString("x")); }
    o.Add("menu " + r.L + "," + r.T + " " + (r.Ri - r.L) + "x" + (r.B - r.T) + " style=" + i[2].ToString("x") + " max=" + i[3] + " accent=" + ac + " style=" + GetWindowLong(h, -16).ToString("x") + " ex=" + GetWindowLong(h, -20).ToString("x") + " dwm" + at);
    for (uint n = 0; n < GetMenuItemCount(m); n++) { R q; GetMenuItemRect(IntPtr.Zero, m, n, out q); var u = new StringBuilder(300); GetMenuString(m, n, u, 300, 0x400); var v2 = u.ToString().Replace("&", "").Split((char)9); var x = new long[10]; x[0] = 80 | (0x1A3L << 32); GetMenuItemInfo(m, n, true, x); o.Add("  " + n + " " + (q.L - r.L) + "," + (q.T - r.T) + " " + (q.Ri - q.L) + "x" + (q.B - q.T) + " type=" + (x[1] & 0xFFFFFFFF).ToString("x") + " state=" + (x[1] >> 32).ToString("x") + " id=" + (x[2] & 0xFFFFFFFF).ToString("x") + " data=" + (x[6] != 0) + " bmp=" + x[9].ToString("x") + " '" + string.Join("|", v2) + "' " + string.Join("+", Array.ConvertAll(v2, z => Wide(z, false).ToString()))); } return true; }, IntPtr.Zero); return o; }
  public static string Cls(IntPtr h) { var s = new StringBuilder(200); GetClassName(h, s, 200); return s.ToString(); }
  public static List<IntPtr> Tops(uint pid) { var o = new List<IntPtr>(); EnumWindows((h, l) => { uint q; GetWindowThreadProcessId(h, out q); R r; GetWindowRect(h, out r); if (q == pid && IsWindowVisible(h) && r.Ri - r.L > 20) o.Add(h); return true; }, IntPtr.Zero); return o; }
  public static IntPtr Named(string cls) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { if (Cls(h) == cls && IsWindowVisible(h)) { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  public static IntPtr Child(IntPtr top, string cls) { IntPtr f = IntPtr.Zero; EnumChildWindows(top, (h, l) => { if (Cls(h) == cls) { f = h; return false; } return true; }, IntPtr.Zero); return f; }
}
'@
[void][D]::SetProcessDpiAwarenessContext([IntPtr]-4)
$A = [Windows.Automation.AutomationElement]; $all = [Windows.Automation.Condition]::TrueCondition
$err = "$([IO.Path]::GetTempPath())winda-err-$PID.txt"; Set-Content $err ""
# The native Explorer gets its own process, on this desktop only. Its windows are found by desktop, not by process.
$before = @(Get-Process explorer -ErrorAction Ignore | % Id)
$p = if ($Native) { Start-Process -FilePath "$env:WINDIR\explorer.exe" -ArgumentList "/separate,$folder" -PassThru } else { Start-Process -FilePath $Exe -ArgumentList $folder -PassThru -RedirectStandardError $err }
if ($Native) { for ($i = 0; $i -lt 80; $i++) { $w = [D]::Named('CabinetWClass'); if ($w -ne [IntPtr]::Zero) { $o = [uint32]0; [void][D]::GetWindowThreadProcessId($w, [ref]$o); if ($before -contains [int]$o) { throw 'the window belongs to the running shell; not touching it' }; $p = Get-Process -Id $o; break }; Start-Sleep -Milliseconds 100 }; if ($w -eq [IntPtr]::Zero) { "no native window on this desktop; explorer pids now: $((Get-Process explorer | % Id) -join ',') before: $($before -join ',')" } }
function Get-Pic([IntPtr]$h) { $r = New-Object D+R; [void][D]::GetWindowRect($h, [ref]$r); $b = New-Object Drawing.Bitmap ($r.Ri - $r.L), ($r.B - $r.T); $g = [Drawing.Graphics]::FromImage($b); $dc = $g.GetHdc(); [void][D]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); , @($b, $r) }
function Find-All { foreach ($w in [D]::Tops($p.Id)) { $A::FromHandle($w).FindAll('Descendants', $all) } }
$ap = $A::AutomationIdProperty; $np = $A::NameProperty; $PC = [Windows.Automation.PropertyCondition]
function Find-Any($c) { foreach ($w in [D]::Tops($p.Id)) { $e = $A::FromHandle($w).FindFirst('Descendants', $c); if ($e) { return $e } } }
function Find-One([string]$n) { $e = Find-Any ($PC::new($ap, $n)); if (-not $e) { $e = Find-Any ($PC::new($np, $n)) }; if (-not $e) { throw "no element '$n'" }; $e }
function Find-Item([string]$n) { if ($Native) { $x = Find-Any ([Windows.Automation.AndCondition]::new($PC::new($np, $n), $PC::new($A::ControlTypeProperty, [Windows.Automation.ControlType]::ListItem))); if (-not $x) { throw "no row '$n'" }; return $x }; $f = try { Find-One 'List' } catch { $null }; if (-not $f -or $f.Current.IsOffscreen) { $f = Find-One 'Tiles' }; $x = $f.FindFirst('Descendants', $PC::new($np, $n)); if (-not $x) { throw "no row '$n'" }
  $w = [Windows.Automation.TreeWalker]::ControlViewWalker; while ($x -and $x.Current.ControlType.ProgrammaticName -notmatch 'Item') { $x = $w.GetParent($x) }; $x }
try {
  for ($i = 0; $i -lt 60 -and -not $p.HasExited; $i++) { $t = [D]::Tops($p.Id); if ($t.Count) { break }; Start-Sleep -Milliseconds 100 }
  $h = if ($Native) { $w } else { $t[0] }; [void][D]::SetWindowPos($h, [IntPtr]::Zero, 0, 0, 1200, 760, 0x14); Start-Sleep -Milliseconds 1000
  foreach ($s in $Steps) {
    if (-not $s) { continue }
    if ($s -like 'need:*') { if (Test-Path (Join-Path $work $s.Substring(5))) { continue }; "STOPPED: no $($s.Substring(5))"; break }
    if ($p.HasExited) { "exited $($p.ExitCode) before $s"; break }
    $verb, $arg = $s -split ':', 2
    try {
      switch ($verb) {
        invoke { $e = Find-One $arg; $q = $null; if ($e.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern, [ref]$q)) { $q.Invoke() } elseif ($e.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern, [ref]$q)) { $q.Toggle() } else { $e.GetCurrentPattern([Windows.Automation.ExpandCollapsePattern]::Pattern).Expand() } }
        last { $c = $PC::new($np, $arg); $e = $null; foreach ($w in [D]::Tops($p.Id)) { foreach ($y in $A::FromHandle($w).FindAll('Descendants', $c)) { if ($y.Current.ControlType.ProgrammaticName -match 'MenuItem') { $r = $y.Current.BoundingRectangle; if (-not $e -or $r.X -gt $e.Current.BoundingRectangle.X) { $e = $y } } } }; if (-not $e) { throw "no menu item '$arg'" }; $q = $null; if ($e.TryGetCurrentPattern([Windows.Automation.TogglePattern]::Pattern, [ref]$q)) { $q.Toggle() } elseif ($e.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern, [ref]$q)) { $q.Invoke() } else { $e.GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select() } }
        select { (Find-Item $arg).GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select() }
        tab { (Find-One $arg).GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).Select() }
        add { (Find-Item $arg).GetCurrentPattern([Windows.Automation.SelectionItemPattern]::Pattern).AddToSelection() }
        set { $n, $v = $arg -split '=', 2; $e = Find-One $n; if ($e.Current.ControlType -ne [Windows.Automation.ControlType]::Edit) { $e = $e.FindFirst('Descendants', $PC::new($A::ControlTypeProperty, [Windows.Automation.ControlType]::Edit)) }; $e.GetCurrentPattern([Windows.Automation.ValuePattern]::Pattern).SetValue($v) }
        type { $c = [D]::Child($h, 'InputSiteWindowClass'); foreach ($x in $arg.ToCharArray()) { $k = if ($x -eq '<') { 8 } else { [int][char]::ToUpper($x) }; [void][D]::PostMessage($c, 0x100, [IntPtr]$k, [IntPtr]1); [void][D]::PostMessage($c, 0x101, [IntPtr]$k, [IntPtr]0xC0000001L); Start-Sleep -Milliseconds 30 } }
        menu { $c = [D]::Child($h, "SHELLDLL_DefView"); $l = if ($arg) { $x, $y = $arg -split ","; [IntPtr](([int]$y -shl 16) -bor [int]$x) } else { [IntPtr](-1) }; [void][D]::PostMessage($c, 0x7B, $c, $l) }
        drop { $e = @(Find-All | ? { $_.Current.AutomationId -eq 'DropDown' })[[int]$arg]; $e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke() }
        rclick { $x, $y = $arg -split ','; $c = [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'DirectUIHWND'); $l = [IntPtr](([int]$y -shl 16) -bor [int]$x); foreach ($m in @(0x200, 0), @(0x204, 2), @(0x205, 0), @(0x7B, 0)) { if ($m[0] -eq 0x7B) { $l = [IntPtr]((([int]$y + 136) -shl 16) -bor ([int]$x + 168)); [void][D]::PostMessage($c, 0x7B, $c, $l) } else { [void][D]::PostMessage($c, $m[0], [IntPtr]$m[1], $l) }; if ([D]::Named('#32768') -ne [IntPtr]::Zero) { break }; Start-Sleep -Milliseconds 300 } }
        dropclick { $x, $y = $arg -split ','; $c = [IntPtr]([D]::Drops([D]::Named('DropDown')) | ? { $_ -match '^(\d+) SysListView32 visible=True' } | % { [long]$Matches[1] } | Select-Object -First 1); $l = [IntPtr](([int]$y -shl 16) -bor [int]$x); [void][D]::PostMessage($c, 0x201, [IntPtr]1, $l); [void][D]::PostMessage($c, 0x202, [IntPtr]::Zero, $l) }
        hold { $w = if ($Native) { [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'DirectUIHWND') } else { [D]::Child($h, 'InputSiteWindowClass') }; if (-not [D]::Hold($w, [int]$arg, $true)) { throw 'not held' } }
        free { $w = if ($Native) { [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'DirectUIHWND') } else { [D]::Child($h, 'InputSiteWindowClass') }; [void][D]::Hold($w, [int]$arg, $false) }
        use { $p.Refresh(); $m = Get-CimInstance Win32_PerfRawData_PerfProc_Process -Filter "IDProcess=$($p.Id)"; $p.Refresh(); "use $arg at $([int]((Get-Date) - $p.StartTime).TotalMilliseconds) cpu $([int]$p.TotalProcessorTime.TotalMilliseconds) private-ws $([Math]::Round($m.WorkingSetPrivate / 1MB, 1)) ws $([Math]::Round($p.WorkingSet64 / 1MB, 1)) commit $([Math]::Round($p.PrivateMemorySize64 / 1MB, 1)) threads $($p.Threads.Count) handles $($p.HandleCount)" }
        focus { (Find-One $arg).SetFocus() }
        key { $c = if ($Native) { [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'DirectUIHWND') } else { [D]::Child($h, 'Microsoft.UI.Content.DesktopChildSiteBridge') }; $i = if ($Native) { [IntPtr]::Zero } else { [D]::Child($h, 'InputSiteWindowClass') }; if ($i -ne [IntPtr]::Zero) { $c = $i }; [void][D]::PostMessage($c, 0x100, [IntPtr][int]$arg, [IntPtr]1); [void][D]::PostMessage($c, 0x101, [IntPtr][int]$arg, [IntPtr]0xC0000001L) }
        keys { $k, $n = $arg -split ','; $c = if ($Native) { [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'DirectUIHWND') } else { [D]::Child($h, 'InputSiteWindowClass') }; for ($i = 0; $i -lt [int]$n; $i++) { [void][D]::PostMessage($c, 0x100, [IntPtr][int]$k, [IntPtr]1); Start-Sleep -Milliseconds 33 }; [void][D]::PostMessage($c, 0x101, [IntPtr][int]$k, [IntPtr]0xC0000001L) }
        ekey { $c = [D]::Child([D]::Child($h, 'SHELLDLL_DefView'), 'Edit'); if ($c -eq [IntPtr]::Zero) { throw 'no edit box' }; [void][D]::SendMessage($c, 0xC, [IntPtr]::Zero, [Runtime.InteropServices.Marshal]::StringToHGlobalUni($arg)); [void][D]::PostMessage($c, 0x100, [IntPtr]13, [IntPtr]1) }
        wait { Start-Sleep -Milliseconds ([int]$arg) }
        ls { "ls: " + ((Get-ChildItem -Recurse $work | % { $_.FullName.Substring($work.Length + 1) }) -join ', ') }
        size { $x, $y = $arg -split ","; [void][D]::SetWindowPos($h, [IntPtr]::Zero, 0, 0, [int]$x, [int]$y, 0x16) }
        at { $x, $y = $arg -split ","; [void][D]::SetWindowPos($h, [IntPtr]::Zero, [int]$x, [int]$y, 0, 0, 0x15) }
        mouse { $m, $w = $arg -split ","; [D]::Mouse($h, [uint32]$m, [int]$w) }
        close { [void][D]::PostMessage($h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero); if ($p.WaitForExit(8000)) { "exit code {0:x}" -f $p.ExitCode } else { "still open" } }
        click { $x, $y = $arg -split ","; $l = [IntPtr](([int]$y -shl 16) -bor [int]$x); foreach ($n in "InputSiteWindowClass", "Microsoft.UI.Content.DesktopChildSiteBridge") { $c = [D]::Child($h, $n); foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][D]::PostMessage($c, $m[0], [IntPtr]$m[1], $l); Start-Sleep -Milliseconds 60 } } }
        hscroll { $q = $null; foreach ($e in (Find-All)) { if ($e.TryGetCurrentPattern([Windows.Automation.ScrollPattern]::Pattern, [ref]$q) -and $q.Current.HorizontallyScrollable) { $q.SetScrollPercent([double]$arg, -1); "scrolled $($e.Current.AutomationId)" } } }
        bars { $q = $null; foreach ($e in (Find-All)) { if ($e.TryGetCurrentPattern([Windows.Automation.ScrollPattern]::Pattern, [ref]$q)) { $c = $q.Current; "bars $($e.Current.AutomationId) $($e.Current.BoundingRectangle) across $($c.HorizontallyScrollable) $($c.HorizontalViewSize) at $($c.HorizontalScrollPercent) down $($c.VerticallyScrollable) $($c.VerticalViewSize) at $($c.VerticalScrollPercent)" } } }
        now { $q = $null; $e = if ($Native) { Find-Any ($PC::new($A::ClassNameProperty, 'UIItemsView')) } else { Find-Any ($PC::new($ap, 'List')) }; if (-not $Native -and (-not $e -or $e.Current.IsOffscreen)) { $e = Find-One 'Tiles' }; $v = $e.GetCurrentPattern([Windows.Automation.SelectionPattern]::Pattern).Current.GetSelection() | % { $_.Current.Name }; "now $arg $($v -join ', ')" }
        menus { [D]::Menus() }
        drops { [D]::Drops($h) }
        wins { [D]::Tops($p.Id) | % { "win $_ $([D]::Cls($_))" } }
        tree { Find-All | ? { $_.Current.Name -like "*$arg*" } | % { $c = $_.Current; "  $($c.ControlType.ProgrammaticName) '$($c.Name)' #$($c.AutomationId) $($c.BoundingRectangle)" } }
        dialog { $r = Get-Pic ([D]::Named('#32770')); "dialog at $($r[1].L),$($r[1].T) to $($r[1].Ri),$($r[1].B)"; $r[0].Save($arg) }
        wizard { $r = Get-Pic ([D]::Named('NativeHWNDHost')); $r[0].Save($arg) }
        hit { $w = [IntPtr](Find-One $arg).Current.NativeWindowHandle; if ($w -eq [IntPtr]::Zero) { throw 'no window' }; [void][D]::PostMessage($w, 0xF5, [IntPtr]::Zero, [IntPtr]::Zero) }
        dkey { $l = [D]::GetDlgItem([D]::Named('#32770'), 1001); [void][D]::PostMessage($l, 0x100, [IntPtr][int]$arg, [IntPtr]1); Start-Sleep -Milliseconds 60; [void][D]::PostMessage($l, 0x101, [IntPtr][int]$arg, [IntPtr]1) }
        press { $n, $c = $arg -split ','; [void][D]::PostMessage([D]::Named('#32770'), 0x111, [IntPtr][int]$n, [D]::GetDlgItem([D]::Named('#32770'), [int]$n)) }
        shot { $b = New-Object Drawing.Bitmap 1200, 760; $g = [Drawing.Graphics]::FromImage($b); $l = [D]::Tops($p.Id); $l.Reverse(); foreach ($w in $l) { $r = Get-Pic $w; $g.DrawImage($r[0], $r[1].L, $r[1].T) }; $g.Dispose(); $b.Save($arg) }
        default { throw 'unknown step' }
      }
    } catch { "STEP $s FAILED: $($_.Exception.Message)" }
    Start-Sleep -Milliseconds 300
  }
  if ($p.HasExited) { "exited $($p.ExitCode)" }
} finally { if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }; Get-Content $err; Remove-Item $err; if ($work -like '*\build\work-*') { Remove-Item -Recurse -Force $work } }
