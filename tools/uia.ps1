# Lists the UI Automation tree of a window: depth, type, name, id, class and rectangle relative to the window.
param([Parameter(Mandatory)][long]$Hwnd, [int]$MaxDepth = 14)
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = [Windows.Automation.AutomationElement]::FromHandle([IntPtr]$Hwnd)
$o = $root.Current.BoundingRectangle
$w = [Windows.Automation.TreeWalker]::ControlViewWalker
function Show($e, $d) {
  $c = $e.Current; $r = $c.BoundingRectangle
  $pos = if ($r.IsEmpty) { 'offscreen' } else { "$([int]($r.X-$o.X)),$([int]($r.Y-$o.Y)) $([int]$r.Width)x$([int]$r.Height)" }
  "$('  ' * $d)$($c.ControlType.ProgrammaticName -replace 'ControlType\.','') '$($c.Name)' #$($c.AutomationId) .$($c.ClassName) [$pos]$(if(-not $c.IsEnabled){' disabled'})"
  if ($d -ge $MaxDepth) { return }
  $k = $w.GetFirstChild($e); while ($k) { Show $k ($d + 1); $k = $w.GetNextSibling($k) }
}
Show $root 0
