[CmdletBinding()]
param(
  [string]$InstallRoot = ''
)
$ErrorActionPreference = 'Stop'
function Resolve-Root([string]$root) {
  if ([string]::IsNullOrWhiteSpace($root)) {
    $root = Read-Host 'Install root to roll back'
  }
  if ([string]::IsNullOrWhiteSpace($root)) { throw 'Install root is required.' }
  return [System.IO.Path]::GetFullPath($root.Trim('"'))
}
$InstallRoot = Resolve-Root $InstallRoot
$markerPath = Join-Path $InstallRoot '.dsh-workbench.json'
if (-not (Test-Path -LiteralPath $markerPath)) { throw "Marker not found: $markerPath" }
$marker = Get-Content -LiteralPath $markerPath -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $marker.originalBackup) { throw 'Marker has no originalBackup record.' }
$backupDir = Join-Path $InstallRoot ([string]$marker.originalBackup)
if (-not (Test-Path -LiteralPath $backupDir)) { throw "Backup directory not found: $backupDir" }
$appDir = Join-Path $InstallRoot 'app'
$prefix = ($appDir.TrimEnd('\') + '\').ToLowerInvariant()
$running = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
  $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($prefix)
}
if ($running) { throw "Close the isolated DSH before rollback ($appDir)." }

$restored = @()
$pairs = @(
  @((Join-Path $backupDir 'resources\app.asar'), (Join-Path $appDir 'resources\app.asar')),
  @((Join-Path $backupDir 'resources\tray.ico'), (Join-Path $appDir 'resources\tray.ico')),
  @((Join-Path $backupDir 'resources\icon.png'), (Join-Path $appDir 'resources\icon.png')),
  @((Join-Path $backupDir 'resources\app-update.yml'), (Join-Path $appDir 'resources\app-update.yml'))
)
foreach ($pair in $pairs) {
  if (Test-Path -LiteralPath $pair[0]) {
    Copy-Item -LiteralPath $pair[0] -Destination $pair[1] -Force
    $restored += $pair[1]
  }
}
$backupLnk = Join-Path $backupDir 'Claude.lnk'
if (Test-Path -LiteralPath $backupLnk) {
  $desktopLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude.lnk'
  Copy-Item -LiteralPath $backupLnk -Destination $desktopLnk -Force
  $restored += $desktopLnk
}
$marker | Add-Member -NotePropertyName patched -NotePropertyValue $false -Force
$marker | Add-Member -NotePropertyName rolledBackAt -NotePropertyValue ((Get-Date).ToString('o')) -Force
[System.IO.File]::WriteAllText($markerPath, ($marker | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))
Write-Host ('Rollback complete. Restored files:') -ForegroundColor Green
$restored | ForEach-Object { Write-Host ('  ' + $_) }
