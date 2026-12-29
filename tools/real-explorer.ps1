# Opens the real File Explorer on a folder, saves a picture and its element list, and closes that window.
param([Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$OutBase, [int]$W = 1200, [int]$Height = 760)
$sh = New-Object -ComObject Shell.Application
$before = @($sh.Windows() | ForEach-Object HWND)
Start-Process explorer.exe -ArgumentList "/n,`"$Folder`""
$win = $null
for ($i = 0; $i -lt 40 -and -not $win; $i++) { Start-Sleep -Milliseconds 250; $win = $sh.Windows() | Where-Object { $_.HWND -notin $before } | Select-Object -First 1 }
if (-not $win) { throw 'File Explorer opened no new window (it may have reused a tab)' }
Start-Sleep -Milliseconds 1500
try { & "$PSScriptRoot\shot.ps1" -Hwnd $win.HWND -Out "$OutBase.png" -W $W -Height $Height; & "$PSScriptRoot\uia.ps1" -Hwnd $win.HWND | Set-Content "$OutBase.txt" } finally { $win.Quit() }
