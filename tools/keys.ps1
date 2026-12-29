# Presses keys, resizes a column and drags a file with the right button, in winda or in a new File Explorer window, and photographs
# that window's area only. Run only with the user's permission.
param([string]$Folder, [string]$File, [string]$Onto, [string]$Out, [string]$Exe = "winda.exe", [switch]$Native, [string]$Keys = "", [switch]$Fresh)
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
        $p = Start-Process (Join-Path $PSScriptRoot "..\build\$Exe") -ArgumentList $Folder -PassThru
        for ($i = 0; $i -lt 60 -and $h -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 100; $p.Refresh(); $h = $p.MainWindowHandle }
    }
    if ($h -eq [IntPtr]::Zero) { throw "no window of our own" }
    [void][M]::SetWindowPos($h, [IntPtr](-1), 200, 100, 1200, 760, 0x40)
    Start-Sleep -Milliseconds 2200
    $root = $A::FromHandle($h)
    function At([string]$n) {
        foreach ($e in $root.FindAll('Descendants', $PC::new($A::NameProperty, $n))) { $r = $e.Current.BoundingRectangle; if ($r.X -gt 370 -and $r.Y -gt 255 -and $r.Height -lt 60) { return , @([int]($r.X + 40), [int]($r.Y + $r.Height / 2)) } }
        throw "no item $n"
    }
    function Pic([string]$n) { $b = [Drawing.Bitmap]::new(1200, 760); $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(200, 100, 0, 0, $b.Size); $b.Save("$Out-$n.png") }
    function Go([int]$x, [int]$y) { if ([M]::Top($x, $y) -ne $h) { throw "another window is at $x,$y" }; [M]::Move($x, $y) }
    function Esc { [M]::keybd_event(27, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 40; [M]::keybd_event(27, 0, 2, [IntPtr]::Zero) }
    function Tap([string]$t) {
        if ([M]::GetForegroundWindow() -ne $h) { throw "our window is not in front" }
        $m = @(); foreach ($q in $t.Split('+')) { $m += [byte]$q }
        foreach ($q in $m) { [M]::keybd_event($q, 0, $(if ($q -ge 33 -and $q -le 40) { 1 } else { 0 }), [IntPtr]::Zero) }
        Start-Sleep -Milliseconds 30; [array]::Reverse($m)
        foreach ($q in $m) { [M]::keybd_event($q, 0, $(if ($q -ge 33 -and $q -le 40) { 3 } else { 2 }), [IntPtr]::Zero) }
        Start-Sleep -Milliseconds 120
    }
    if (-not $Fresh) {
        Go 1000 780; Start-Sleep -Milliseconds 100
        [M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); [M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 300
    }
    $n = 0
    foreach ($step in $Keys.Split(' ')) { $n++; foreach ($t in $step.Split(',')) { Tap $t }; Start-Sleep -Milliseconds 250; Pic "k$n" }
    if ($Onto) {
        # The line after the first column, 40 pixels to the right and back.
        $x = 639; $y = 247
        Go $x $y; Start-Sleep -Milliseconds 200; Pic "line"; [M]::mouse_event(2, 0, 0, 0, [IntPtr]::Zero); $down = $true
        for ($i = 1; $i -le 10; $i++) { [M]::Move($x + 6 * $i, $y); Start-Sleep -Milliseconds 30 }
        Pic "wide"; [M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero); $down = $false; Start-Sleep -Milliseconds 300; Pic "wider"
        $f = At $File; $o = At $Onto
        Go $f[0] $f[1]; Start-Sleep -Milliseconds 150; [M]::mouse_event(8, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 150
        for ($i = 1; $i -le 20; $i++) { [M]::Move([int]($f[0] + ($o[0] - $f[0]) * $i / 20), [int]($f[1] + ($o[1] - $f[1]) * $i / 20)); Start-Sleep -Milliseconds 30 }
        Start-Sleep -Milliseconds 300; Pic "right"; [M]::mouse_event(16, 0, 0, 0, [IntPtr]::Zero); Start-Sleep -Milliseconds 900; Pic "choice"; Esc; Start-Sleep -Milliseconds 300
    }
} catch { "FAILED: $_" } finally {
    if ($down) { Esc; Start-Sleep -Milliseconds 100; [M]::mouse_event(4, 0, 0, 0, [IntPtr]::Zero) }
    [M]::Move($old.X, $old.Y)
    if ($p) { if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force } } elseif ($h -ne [IntPtr]::Zero) { [void][M]::PostMessage($h, 16, [IntPtr]::Zero, [IntPtr]::Zero) }
}
