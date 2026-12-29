# Drags one file onto a folder with the real mouse, in a window of our own. Run only with the user's permission.
param([string]$Exe = "winda-release.exe", [string]$Folder, [string]$File, [string]$Onto, [string]$Shot = "", [string]$Mode = "file", [string]$Second = "")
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
  public static uint Owner(int x, int y) { PT p; p.X = x; p.Y = y; uint q; GetWindowThreadProcessId(WindowFromPoint(p), out q); return q; }
  public static string Capture(IntPtr top) { uint q; uint t = GetWindowThreadProcessId(top, out q); var i = new byte[72]; i[0] = 72; GetGUIThreadInfo(t, i); var c = (IntPtr)BitConverter.ToInt64(i, 24); var s = new StringBuilder(200); GetClassName(c, s, 200); return c + " " + s; }
}
'@
[void][M]::SetProcessDpiAwarenessContext([IntPtr]-4)
$exePath = Join-Path $PSScriptRoot "..\build\$Exe"
$p = Start-Process $exePath -ArgumentList $Folder -PassThru
$old = New-Object M+PT; [void][M]::GetCursorPos([ref]$old)
$down = $false
try {
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 50 -and $h -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 100; $p.Refresh(); $h = $p.MainWindowHandle }
    if ($h -eq [IntPtr]::Zero) { throw "no window" }
    # Topmost at 200,150, so nothing of the user's lies under the pointer.
    [void][M]::SetWindowPos($h, [IntPtr](-1), 200, 150, 1200, 760, 0x40)
    Start-Sleep -Milliseconds 1800
    $root = [Windows.Automation.AutomationElement]::FromHandle($h)
    function At([string]$name) {
        $c = [Windows.Automation.AndCondition]::new(
            [Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::ControlTypeProperty, [Windows.Automation.ControlType]::Text),
            [Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::NameProperty, $name))
        $e = $root.FindFirst('Descendants', $c); if (-not $e) { throw "no item $name" }
        $r = $e.Current.BoundingRectangle; , @([int]($r.X + 20), [int]($r.Y + $r.Height / 2))
    }
    function Texts([string]$name) { $root.FindAll('Descendants', [Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::NameProperty, $name)) }
    $owners = @($p.Id); $press = 2; $lift = 4
    if ($Mode -eq "box") { $a = @(1100, 700); $b = At $Onto; $b = @([int]($b[0] + 100), $b[1]) }
    elseif ($Mode -eq "tab") {
        (Texts "Dodaj nową kartę")[0].GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke(); Start-Sleep -Milliseconds 1500
        $a = @(300, 175); $b = @(660, 175)
    }
    else { $a = At $File; $b = if ($Mode -eq "window") { $a } elseif ($Mode -eq "side") { $q = Texts $Onto | Where-Object { $_.Current.BoundingRectangle.Y -gt 290 -and $_.Current.BoundingRectangle.X -lt 360 } | Select-Object -First 1; $r = $q.Current.BoundingRectangle; , @([int]($r.X + 20), [int]($r.Y + 8)) } else { At $Onto } }
    if ($Mode -eq "right") { $press = 8; $lift = 16 }
    if ($Mode -eq "window") {
        $p2 = Start-Process $exePath -ArgumentList $Second -PassThru; $h2 = [IntPtr]::Zero
        for ($i = 0; $i -lt 50 -and $h2 -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 100; $p2.Refresh(); $h2 = $p2.MainWindowHandle }
        # Below the first window's rows, so both stay visible.
        [void][M]::SetWindowPos($h, [IntPtr](-1), 60, 60, 800, 700, 0x40); [void][M]::SetWindowPos($h2, [IntPtr](-1), 840, 60, 800, 700, 0x40)
        Start-Sleep -Milliseconds 1800; $owners += $p2.Id; $a = At $File; $b = @(1350, 500)
    }
    "from $a to $b"
    function Go([int]$x, [int]$y) {
        if ([M]::Owner($x, $y) -notin $owners) { throw "another window is at $x,$y" }
        [M]::Move($x, $y)
    }
    Go $a[0] $a[1]; Start-Sleep -Milliseconds 300
    [M]::mouse_event($press, 0, 0, 0, [IntPtr]::Zero); $down = $true
    Start-Sleep -Milliseconds 150
    "pressed: capture $([M]::Capture($h))"
    if ($Shot) { $bmp = [Drawing.Bitmap]::new(1200, 760); $g = [Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc(); [void][M]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $bmp.Save($Shot + ".press.png") }
    for ($i = 1; $i -le 20; $i++) {
        Go ([int]($a[0] + ($b[0] - $a[0]) * $i / 20) + ($i % 2)) ([int]($a[1] + ($b[1] - $a[1]) * $i / 20))
        Start-Sleep -Milliseconds 40
        if ($i % 5 -eq 0) { "step ${i}: capture $([M]::Capture($h))" }
    }
    Start-Sleep -Milliseconds 400
    if ($Shot) { $bmp = [Drawing.Bitmap]::new(1200, 760); $g = [Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc(); [void][M]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $bmp.Save($Shot) }
    [M]::mouse_event($lift, 0, 0, 0, [IntPtr]::Zero); $down = $false
    Start-Sleep -Milliseconds 1500
    if ($Shot) { $bmp = [Drawing.Bitmap]::new(1200, 760); $g = [Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc(); [void][M]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $bmp.Save($Shot + ".after.png") }
    if ($Mode -eq "right") {
$w = [Windows.Automation.AutomationElement]::RootElement.FindFirst('Children', [Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::ClassNameProperty, "#32768"))
        if ($w) { $w.FindAll('Descendants', [Windows.Automation.Condition]::TrueCondition) | ForEach-Object { "menu: $($_.Current.Name)" } } else { "no menu" }
    }
    "file in ${Onto}: $(Test-Path (Join-Path (Join-Path $Folder $Onto) $File)), still here: $(Test-Path (Join-Path $Folder $File))"
} catch { "FAILED: $_" } finally {
    if ($down) { [M]::mouse_event($lift, 0, 0, 0, [IntPtr]::Zero) }
    [void][M]::SetCursorPos($old.X, $old.Y)
    if ($p2 -and -not $p2.HasExited) { Stop-Process -Id $p2.Id -Force }
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
