# Starts build\winda.exe, saves a picture of its window and closes it again.
param([Parameter(Mandatory)][string]$Out, [int]$W, [int]$H, [int]$Wait = 3000, [string[]]$AppArgs = @(), [switch]$Screen)
$err = [IO.Path]::GetTempFileName()
$o = @{ FilePath = "$PSScriptRoot\..\build\winda.exe"; PassThru = $true; RedirectStandardError = $err }
if ($AppArgs.Count) { $o.ArgumentList = $AppArgs }
$p = Start-Process @o
Start-Sleep -Milliseconds $Wait
try { if ($p.HasExited) { "exited $($p.ExitCode)" } else { & "$PSScriptRoot\shot.ps1" -ProcessId $p.Id -Out $Out -W $W -Height $H -Screen:$Screen } } finally { if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }; Get-Content $err; Remove-Item $err }
