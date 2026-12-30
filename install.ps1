# Copies Leonida Fuel into the game. The previous version goes to the backup folder.
param([string]$Game)
if (-not $Game -or -not (Test-Path (Join-Path $Game "native\scripts"))) { Write-Host 'Game folder not found. Use: install.ps1 -Game "C:\Path\To\Game"'; exit 1 }
$ErrorActionPreference = "Stop"
$to = Join-Path $Game "native\scripts"
$back = Join-Path $PSScriptRoot ("backup\" + (Get-Date -Format yyyyMMdd-HHmmss))
New-Item -ItemType Directory -Force "$to\lib" | Out-Null
$old = @(Get-ChildItem "$to\lib" -Filter brandstof_*.luau) + @(Get-ChildItem $to -Filter brandstof.luau)
if ($old.Count) {
    New-Item -ItemType Directory -Force "$back\lib" | Out-Null
    foreach ($f in $old) { if ($f.Name -eq "brandstof.luau") { Copy-Item $f.FullName $back } else { Copy-Item $f.FullName "$back\lib" } }
    Write-Host "The previous version is in $back."
}
# The parts first, then the script that loads them.
Copy-Item "$PSScriptRoot\scripts\lib\brandstof_*.luau" "$to\lib"
Copy-Item "$PSScriptRoot\scripts\brandstof.luau" $to
Write-Host "Leonida Fuel is installed."
