# Runs tools\drive.ps1 on its own invisible desktop, so tests never touch the user's mouse, keyboard or focus.
param([Parameter(Mandatory)][string]$StepsFile, [int]$Seconds = 60, [string]$Exe = "winda.exe", [switch]$Native)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class HD {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct SI { public int cb; public string r, desk, title; public int x,y,xs,ys,xc,yc,fa,flags; public short sw, r2; public IntPtr r3, i, o, e; }
  [StructLayout(LayoutKind.Sequential)] public struct PI { public IntPtr p, t; public int pid, tid; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern IntPtr CreateDesktop(string n, IntPtr a, IntPtr b, int f, uint acc, IntPtr sa);
  [DllImport("user32.dll")] public static extern bool CloseDesktop(IntPtr h);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool CreateProcess(string a, string c, IntPtr x, IntPtr y, bool inh, uint f, IntPtr env, string dir, ref SI si, out PI pi);
  [DllImport("kernel32.dll")] public static extern uint WaitForSingleObject(IntPtr h, uint ms);
  [DllImport("kernel32.dll")] public static extern bool TerminateProcess(IntPtr h, uint c);
  public static int Pid; public static uint Run(string name, string cmd, uint ms) {
    IntPtr d = CreateDesktop(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero); if (d == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
    var si = new SI(); si.cb = Marshal.SizeOf(si); si.desk = name; PI pi;
    if (!CreateProcess(null, cmd, IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref si, out pi)) throw new System.ComponentModel.Win32Exception();
    uint r = WaitForSingleObject(pi.p, ms); if (r != 0) TerminateProcess(pi.p, 1); Pid = pi.pid; CloseDesktop(d); return r; }
}
'@
$log = [IO.Path]::GetTempFileName()
$inner = "& '$PSScriptRoot\drive.ps1' -Steps (Get-Content '$StepsFile') -Exe '$PSScriptRoot\..\build\$Exe' $(if ($Native) { '-Native' }) *> '$log'"
$enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($inner))
# Native tests may toggle panes, which Explorer saves for the user at once. The values are put back afterwards.
$base = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Modules\GlobalSettings'
$saved = @(if ($Native) { foreach ($n in 'DetailsContainer\DetailsContainer', 'Sizer\DetailsContainerSizer', 'Sizer\PreviewPaneSizer') { $k, $v = $n -split '\\'; $o = (Get-ItemProperty "$base\$k" -ErrorAction Ignore).$v; if ($o) { , @("$base\$k", $v, [byte[]]$o) } } })
$r = [HD]::Run("winda-test-$PID", "pwsh -NoProfile -EncodedCommand $enc", $Seconds * 1000)
foreach ($x in $saved) { $now = [byte[]](Get-ItemProperty $x[0]).($x[1]); if (($now -join ',') -ne ($x[2] -join ',')) { Set-ItemProperty $x[0] $x[1] $x[2]; "restored $($x[1])" } }
Get-Content $log; Remove-Item $log
if ($r -ne 0) {
  # The stopped driver could not clean up after itself.
  Get-CimInstance Win32_Process -Filter "Name='$Exe' AND ParentProcessId=$([HD]::Pid)" | % { Stop-Process -Id $_.ProcessId -Force }
  $w = "$PSScriptRoot\..\build\work-$([HD]::Pid)"; Start-Sleep -Milliseconds 300; if (Test-Path $w) { Remove-Item -Recurse -Force $w }
  $e = "$([IO.Path]::GetTempPath())winda-err-$([HD]::Pid).txt"; if (Test-Path $e) { Get-Content $e; Remove-Item $e }
  "TIMED OUT after $Seconds s" }
