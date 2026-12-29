# Saves a picture of one window by handle, or of the first visible window of a process or class.
param([long]$Hwnd, [int]$ProcessId, [string]$Class, [Parameter(Mandatory)][string]$Out, [int]$W, [int]$Height, [switch]$Screen)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System; using System.Text; using System.Runtime.InteropServices;
public static class Shot {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public static IntPtr Find(uint pid, string cls) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { if (!IsWindowVisible(h)) return true; uint p; GetWindowThreadProcessId(h, out p); var c = new StringBuilder(256); GetClassName(h, c, 256); RECT r; GetWindowRect(h, out r); if (r.R - r.L < 100 || r.B - r.T < 100) return true; if ((pid == 0 || p == pid) && (string.IsNullOrEmpty(cls) || c.ToString() == cls)) { f = h; return false; } return true; }, IntPtr.Zero); return f; }
}
'@
[void][Shot]::SetProcessDpiAwarenessContext([IntPtr]-4)
$h = if ($Hwnd) { [IntPtr]$Hwnd } else { [Shot]::Find([uint32]$ProcessId, $Class) }
if ($h -eq [IntPtr]::Zero) { throw 'window not found' }
if ($W -and $Height) { [void][Shot]::SetWindowPos($h, [IntPtr]::Zero, 0, 0, $W, $Height, 0x16); Start-Sleep -Milliseconds 900 }
$r = New-Object Shot+RECT; [void][Shot]::GetWindowRect($h, [ref]$r)
$bmp = New-Object Drawing.Bitmap ($r.R - $r.L), ($r.B - $r.T)
$g = [Drawing.Graphics]::FromImage($bmp); if ($Screen) { [void][Shot]::SetWindowPos($h, [IntPtr]-1, 0, 0, 0, 0, 0x13); Start-Sleep -Milliseconds 500; $g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size); [void][Shot]::SetWindowPos($h, [IntPtr]-2, 0, 0, 0, 0, 0x13) } else { $dc = $g.GetHdc(); [void][Shot]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc) }
$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png)
"hwnd=$h size=$($bmp.Width)x$($bmp.Height) dpi=$([Shot]::GetDpiForWindow($h))"
