# Opens the real File Explorer, expands its command bar menus one by one and saves pictures and item lists.
param([Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$OutBase, [string[]]$Names)
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$sh = New-Object -ComObject Shell.Application
$before = @($sh.Windows() | ForEach-Object HWND)
Start-Process explorer.exe -ArgumentList "/n,`"$Folder`""
$win = $null
for ($i = 0; $i -lt 40 -and -not $win; $i++) { Start-Sleep -Milliseconds 250; $win = $sh.Windows() | Where-Object { $_.HWND -notin $before } | Select-Object -First 1 }
if (-not $win) { throw 'no new window' }
Start-Sleep -Milliseconds 1200
$A = [Windows.Automation.AutomationElement]; $T = [Windows.Automation.TreeScope]
function Dump($e, $d) { $c = $e.Current; $r = $c.BoundingRectangle; if (-not $r.IsEmpty) { "$('  ' * $d)$($c.ControlType.ProgrammaticName -replace 'ControlType\.','') '$($c.Name)' [$([int]$r.X),$([int]$r.Y) $([int]$r.Width)x$([int]$r.Height)] key='$($c.AcceleratorKey)'$(if(-not $c.IsEnabled){' disabled'})" }; if ($d -lt 9) { foreach ($k in $e.FindAll($T::Children, [Windows.Automation.Condition]::TrueCondition)) { Dump $k ($d + 1) } } }
try {
  $root = $A::FromHandle([IntPtr][long]$win.HWND)
  $n = 0
  foreach ($name in $Names) {
    $b = $root.FindFirst($T::Descendants, (New-Object Windows.Automation.PropertyCondition($A::NameProperty, $name)))
    if (-not $b) { "== ${name}: not found"; continue }
    "== $name  patterns: $(($b.GetSupportedPatterns() | ForEach-Object ProgrammaticName) -join ' ')"
    $p = $null
    if ($b.TryGetCurrentPattern([Windows.Automation.ExpandCollapsePattern]::Pattern, [ref]$p)) { $p.Expand() } elseif ($b.TryGetCurrentPattern([Windows.Automation.InvokePattern]::Pattern, [ref]$p)) { $p.Invoke() }
    Start-Sleep -Milliseconds 700
    $n++
    foreach ($w in $root.FindAll($T::Descendants, (New-Object Windows.Automation.PropertyCondition($A::ControlTypeProperty, [Windows.Automation.ControlType]::Menu)))) { Dump $w 0 }
    foreach ($w in $A::RootElement.FindAll($T::Children, (New-Object Windows.Automation.PropertyCondition($A::ProcessIdProperty, $root.Current.ProcessId)))) { if ($w.Current.ClassName -match 'Popup|Bridge|#32768') { "-- window $($w.Current.ClassName)"; Dump $w 0 } }
    if ($p -is [Windows.Automation.ExpandCollapsePattern]) { try { $p.Collapse() } catch {} } else { try { $p.Invoke() } catch {} }
    Start-Sleep -Milliseconds 400
  }
} finally { $win.Quit() }
