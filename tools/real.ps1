# Plays steps with the real mouse and keyboard in winda or in a new File Explorer window. Run only with the user's permission.
# Points are relative to the window, which is put at 200,100. Steps:
#   move:X,Y  click:X,Y  right:X,Y  double:X,Y  down:X,Y  glide:X,Y  up  wheel:DELTA (-120 is one notch down)  keys:17+65 (virtual keys, held together)  wait:MS  shot:FILE  above:FILE (the title bar and what is over it)  now (the selected names)  size:W,H
param([string]$Folder, [string]$StepsFile, [string]$Exe = "winda.exe", [switch]$Native, [int]$Wide = 1200, [int]$High = 760)
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Drawing
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class M {
  [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; }
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(PT p);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern bool GetGUIThreadInfo(uint t, byte[] i);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern int GetSystemMetrics(int i);
  // Absolute input over the whole desktop. SetCursorPos alone raises no pointer events in WinUI.
  public static void Move(int x, int y) { int l = GetSystemMetrics(76), t = GetSystemMetrics(77), w = GetSystemMetrics(78), h = GetSystemMetrics(79); mouse_event(0xC001, (int)(((x - l) * 65536L + 32768) / w), (int)(((y - t) * 65536L + 32768) / h), 0, IntPtr.Zero); }
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, IntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  public static System.Collections.Generic.List<IntPtr> Cabinets() { var o = new System.Collections.Generic.List<IntPtr>(); EnumWindows((h, l) => { var s = new StringBuilder(200); GetClassName(h, s, 200); if (s.ToString() == "CabinetWClass" && IsWindowVisible(h)) o.Add(h); return true; }, IntPtr.Zero); return o; }
  public static void Wheel(int d) { mouse_event(0x800, 0, 0, unchecked((uint)d), IntPtr.Zero); }
  public static IntPtr Top(int x, int y) { PT p; p.X = x; p.Y = y; return GetAncestor(WindowFromPoint(p), 2); }
  public static uint Owner(int x, int y) { PT p; p.X = x; p.Y = y; uint q; GetWindowThreadProcessId(WindowFromPoint(p), out q); return q; }
  public static string Capture(IntPtr top) { uint q; uint t = GetWindowThreadProcessId(top, out q); var i = new byte[72]; i[0] = 72; GetGUIThreadInfo(t, i); var c = (IntPtr)BitConverter.ToInt64(i, 24); var s = new StringBuilder(200); GetClassName(c, s, 200); return c + " " + s; }
}
'@
[void][M]::SetProcessDpiAwarenessContext([IntPtr]-4)
$A = [Windows.Automation.AutomationElement]; $PC = [Windows.Automation.PropertyCondition]
$old = New-Object M+PT; [void][M]::GetCursorPos([ref]$old)
$h = [IntPtr]::Zero; $p = $null; $down = $false
try {
    if ($Native) {
        $before = [M]::Cabinets(); Start-Process explorer.exe -ArgumentList $Folder
        for ($i = 0; $i -lt 60 -and $h -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 100; foreach ($w in [M]::Cabinets()) { if (-not $before.Contains($w)) { $h = $w } } }
    } else {
        $p = Start-Process (Join-Path $PSScriptRoot "..\build\$Exe") -ArgumentList $Folder -PassThru -RedirectStandardError $env:TEMP\winda-real-err.txt
        for ($i = 0; $i -lt 60 -and $h -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 100; $p.Refresh(); $h = $p.MainWindowHandle }
    }
    if ($h -eq [IntPtr]::Zero) { throw "no window of our own" }
    [void][M]::SetWindowPos($h, [IntPtr](-1), 200, 100, $Wide, $High, 0x40)
    Start-Sleep -Milliseconds 2200
    $root = $A::FromHandle($h); $mine = 0; [void][M]::GetWindowThreadProcessId($h, [ref]$mine)
    function Ev([int]$f) { [M]::mouse_event($f, 0, 0, 0, [IntPtr]::Zero) }
    function Spot([string]$t) { $x, $y = $t -split ','; $x = 200 + [int]$x; $y = 100 + [int]$y; if ([M]::Owner($x, $y) -ne $mine) { throw "another program is at $t" }; $script:at = @($x, $y); [M]::Move($x, $y); Start-Sleep -Milliseconds 60 }
    $at = @(0, 0)
    foreach ($line in (Get-Content $StepsFile -Encoding utf8)) {
        if (-not $line) { continue }
        $cmd, $arg = $line -split ':', 2
        switch ($cmd) {
            move { Spot $arg }
            click { Spot $arg; Ev 2; Start-Sleep -Milliseconds 40; Ev 4; Start-Sleep -Milliseconds 250 }
            right { Spot $arg; Ev 8; Start-Sleep -Milliseconds 40; Ev 16; Start-Sleep -Milliseconds 700 }
            double { Spot $arg; Ev 2; Ev 4; Start-Sleep -Milliseconds 60; Ev 2; Ev 4; Start-Sleep -Milliseconds 700 }
            down { Spot $arg; Ev 2; $down = $true; Start-Sleep -Milliseconds 120 }
            glide { $x, $y = $arg -split ','; $x = 200 + [int]$x; $y = 100 + [int]$y; $f = $at; for ($i = 1; $i -le 15; $i++) { [M]::Move([int]($f[0] + ($x - $f[0]) * $i / 15), [int]($f[1] + ($y - $f[1]) * $i / 15)); Start-Sleep -Milliseconds 25 }; $at = @($x, $y) }
            wheel { [M]::Wheel([int]$arg); Start-Sleep -Milliseconds 60 }
            up { Ev 4; $down = $false; Start-Sleep -Milliseconds 300 }
            keys {
                $q = 0; [void][M]::GetWindowThreadProcessId([M]::GetForegroundWindow(), [ref]$q)
                if ($q -ne $mine) { throw "our window is not in front" }
                $m = @($arg -split '\+' | % { [byte]$_ })
                foreach ($k in $m) { [M]::keybd_event($k, 0, $(if ($k -ge 33 -and $k -le 46) { 1 } else { 0 }), [IntPtr]::Zero) }
                Start-Sleep -Milliseconds 30; [array]::Reverse($m)
                foreach ($k in $m) { [M]::keybd_event($k, 0, $(if ($k -ge 33 -and $k -le 46) { 3 } else { 2 }), [IntPtr]::Zero) }
                Start-Sleep -Milliseconds 200
            }
            wait { Start-Sleep -Milliseconds ([int]$arg) }
            size { $x, $y = $arg -split ','; [void][M]::SetWindowPos($h, [IntPtr](-1), 200, 100, [int]$x, [int]$y, 0x40); Start-Sleep -Milliseconds 500 }
            shot { $b = [Drawing.Bitmap]::new($Wide, $High); $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(200, 100, 0, 0, $b.Size); $b.Save($arg) }
            above { $b = [Drawing.Bitmap]::new($Wide, 160); $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(200, 40, 0, 0, $b.Size); $b.Save($arg) }
            now {
                $o = foreach ($e in $root.FindAll('Descendants', $PC::new([Windows.Automation.SelectionItemPattern]::IsSelectedProperty, $true))) { $r = $e.Current.BoundingRectangle; if ($r.X -gt 365 -and $r.Y -gt 230 -and $r.Y -lt 100 + $High - 40) { $e.Current.Name } }
                "now: $($o -join ', ')"
            }
            default { throw "unknown step $cmd" }
        }
    }
} catch { "FAILED: $_" } finally {
    if ($down) { Esc; Start-Sleep -Milliseconds 100; [M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero) }
    [M]::Move($old.X, $old.Y)
    if ($p) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } elseif ($h -ne [IntPtr]::Zero) { [void][M]::PostMessage($h, 16, [IntPtr]::Zero, [IntPtr]::Zero) }
}
