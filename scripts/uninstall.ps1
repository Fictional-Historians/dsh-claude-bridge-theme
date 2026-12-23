[CmdletBinding()]
param(
  [string]$InstallRoot = '',
  [switch]$RemoveUserData,
  [switch]$RemoveApiKey
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
  $InstallRoot = Read-Host 'Install root to uninstall'
}
if ([string]::IsNullOrWhiteSpace($InstallRoot)) { throw 'Install root is required.' }
$InstallRoot = [System.IO.Path]::GetFullPath($InstallRoot.Trim('"'))
if (-not (Test-Path -LiteralPath $InstallRoot)) { throw "Install root not found: $InstallRoot" }
$appDir = Join-Path $InstallRoot 'app'
$prefix = ($appDir.TrimEnd('\') + '\').ToLowerInvariant()
$running = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
  $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($prefix)
}
if ($running) { throw "Close the isolated DSH before uninstall ($appDir)." }

# Remove desktop shortcut only if it belongs to this install root and matches the marker.
$desktopLnk = $null
$markerPath = Join-Path $InstallRoot '.dsh-workbench.json'
if (Test-Path -LiteralPath $markerPath) {
  try {
    $markerData = Get-Content -LiteralPath $markerPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($markerData -and $markerData.shortcut) { $desktopLnk = [string]$markerData.shortcut }
  } catch {}
}
if (-not $desktopLnk) { $desktopLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude.lnk' }
if (Test-Path -LiteralPath $desktopLnk) {
  try {
    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($desktopLnk)
    if ($sc.Arguments -like ('*' + (Join-Path $InstallRoot 'launch-hidden.vbs') + '*')) {
      Remove-Item -LiteralPath $desktopLnk -Force
      Write-Host "Removed shortcut: $desktopLnk"
    } else {
      Write-Warning "Desktop Claude.lnk does not point to this root; left untouched."
    }
  } catch { Write-Warning "Could not inspect desktop shortcut: $($_.Exception.Message)" }
}

if ($RemoveUserData) {
  Remove-Item -LiteralPath $InstallRoot -Recurse -Force
  Write-Host "Removed entire isolated root: $InstallRoot"
} else {
  foreach ($name in @('app', 'app.pending', 'assets', 'overrides', 'scripts', 'packages', 'pnpm', 'secrets', 'launch-hidden.vbs', 'start-claude.ps1', 'start-claude.bat', '安装.bat', 'setup.bat', '更换API密钥.bat', 'self-update.log', '.dsh-workbench.json')) {
    $p = Join-Path $InstallRoot $name
    if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction SilentlyContinue }
  }
  Get-ChildItem -LiteralPath $InstallRoot -Directory -Filter 'app.update-*' -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
  Write-Host "Removed isolated app/runtime files from: $InstallRoot"
  Write-Host 'Preserved user data: data\, claude-home\, workspace\, backups\. Re-run with -RemoveUserData to delete everything.'
}
if ($RemoveApiKey) {
  $keyFile = Join-Path $InstallRoot 'secrets\deepseek_key.dpapi'
  if (Test-Path -LiteralPath $keyFile) { Remove-Item -LiteralPath $keyFile -Force; Write-Host 'Removed DPAPI-protected API key file.' }
  $legacyKey = Join-Path $env:USERPROFILE '.claude\dsh-workbench-deepseek.dpapi'
  if (Test-Path -LiteralPath $legacyKey) { Remove-Item -LiteralPath $legacyKey -Force; Write-Host 'Removed legacy DPAPI key file.' }
}
