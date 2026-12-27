[CmdletBinding()]
param(
  [string]$InstallRoot = '',
  [string]$DshSource = '',
  [string]$ClaudeConfigDir = '',
  [string]$ClaudeExecutable = '',
  [string]$SevenZipPath = '',
  [switch]$InstallPrereqs,
  [switch]$InstallSevenZip,
  [switch]$SkipSevenZip,
  [switch]$ResetApiKey
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$RepoRoot = Split-Path -Parent $PSScriptRoot
$MarkerName = '.dsh-workbench.json'
$Pinned = @{
  PluginClaude = @{ Url = 'https://github.com/Tavlo-dsh/tavlo-plugins-claude/releases/download/v0.1.2/dsh-plugin-claude-0.1.2.tgz'; Sha256 = 'e024196bad1f29d952f41d7641727767092ebead3c6be3aa5760b56a3de69e62'; File = 'dsh-plugin-claude-0.1.2.tgz' }
  ThemeClaude  = @{ Url = 'https://registry.npmjs.org/dsh-theme-claude/-/dsh-theme-claude-1.4.0.tgz'; Sha256 = 'c9d9e0c82e351d0aa707c35dec756afa9ce9f6165e8ffe3109f8c6a8aa42a6fd'; File = 'dsh-theme-claude-1.4.0.tgz' }
  DshMarket    = @{ Url = 'https://registry.npmjs.org/dshmarket/-/dshmarket-1.89.1.tgz'; Sha256 = '2a8e08eeb53251b7546e2c8d6b113eda5aaf399e850460c8c521a11bdacbe712'; File = 'dshmarket-1.89.1.tgz' }
  Villager     = @{ Url = 'https://registry.npmjs.org/dsh-villager-widget/-/dsh-villager-widget-0.5.1.tgz'; Sha256 = '9805696ef9405d856dd9e5db0b414c4f261b048d537877f2637017df1d207b33'; File = 'dsh-villager-widget-0.5.1.tgz' }
}
$PluginVersion = '0.1.2'
$ThemeVersion = '1.4.0'
$MarketVersion = '1.89.1'
$VillagerVersion = '0.5.1'

function Write-Step([string]$msg) { Write-Host ("`n[*] " + $msg) -ForegroundColor Cyan }
function Write-Ok([string]$msg) { Write-Host ("    OK: " + $msg) -ForegroundColor Green }

function Get-DefaultRoot {
  $preferred = 'F:'
  $base = if (Test-Path -LiteralPath ($preferred + '\')) { Join-Path ($preferred + '\') 'Claude-Workbench' } else { Join-Path ($env:SystemDrive + '\') 'Claude-Workbench' }
  $candidate = $base
  $n = 2
  while (Test-Path -LiteralPath $candidate) { $candidate = "$base-$n"; $n++ }
  return $candidate
}
function Get-NodeExe {
  $cmd = Get-Command node.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $p = Join-Path $env:ProgramFiles 'nodejs\node.exe'
  if (Test-Path -LiteralPath $p) { return $p }
  return $null
}
function Find-DshSource {
  $found = New-Object System.Collections.Generic.List[string]
  $roots = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
  )
  foreach ($r in $roots) {
    Get-ChildItem -LiteralPath $r -ErrorAction SilentlyContinue | ForEach-Object {
      $p = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
      if ($p -and $p.DisplayName -match 'DeepSeek Harness' -and $p.InstallLocation) { $found.Add([string]$p.InstallLocation) }
    }
  }
  $found.Add((Join-Path $env:LOCALAPPDATA 'Programs\DeepSeek Harness'))
  $found.Add((Join-Path $env:ProgramFiles 'DeepSeek Harness'))
  if (${env:ProgramFiles(x86)}) { $found.Add((Join-Path ${env:ProgramFiles(x86)} 'DeepSeek Harness')) }
  foreach ($c in $found) {
    if ([string]::IsNullOrWhiteSpace($c)) { continue }
    $exe = Join-Path $c 'DeepSeek Harness.exe'
    $asar = Join-Path $c 'resources\app.asar'
    if ((Test-Path -LiteralPath $exe) -and (Test-Path -LiteralPath $asar)) { return (Resolve-Path -LiteralPath $c).Path }
  }
  return $null
}
function Find-ClaudeExe {
  $list = New-Object System.Collections.Generic.List[string]
  if (-not [string]::IsNullOrWhiteSpace($ClaudeExecutable)) { $list.Add($ClaudeExecutable) }
  $cmd = Get-Command claude.exe -ErrorAction SilentlyContinue
  if ($cmd) { $list.Add($cmd.Source) }
  $npm = Get-Command npm.cmd -ErrorAction SilentlyContinue
  if ($npm) {
    try {
      $npmRoot = (& $npm.Source root -g 2>$null | Select-Object -First 1)
      if ($npmRoot) {
        $list.Add((Join-Path $npmRoot.Trim() '@anthropic-ai\claude-code\bin\claude.exe'))
      }
    } catch {}
  }
  $list.Add((Join-Path $env:APPDATA 'npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe'))
  $list.Add((Join-Path $env:LOCALAPPDATA 'npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe'))
  foreach ($p in $list) { if ($p -and (Test-Path -LiteralPath $p)) { return (Resolve-Path -LiteralPath $p).Path } }
  if ($InstallPrereqs -and $npm) {
    Write-Step 'Installing Claude Code CLI globally with npm'
    & $npm.Source install -g '@anthropic-ai/claude-code@2.1.353'
    if ($LASTEXITCODE -ne 0) { throw 'npm install -g @anthropic-ai/claude-code failed.' }
    return (Find-ClaudeExe)
  }
  throw "Claude Code CLI was not found. Install it first (for example: npm install -g @anthropic-ai/claude-code) and re-run install.ps1. You can also pass -ClaudeExecutable <path> or -InstallPrereqs."
}
function Get-PinnedFile([string]$Url, [string]$Sha256, [string]$Dest) {
  if (Test-Path -LiteralPath $Dest) {
    $existing = (Get-FileHash -LiteralPath $Dest -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($existing -eq $Sha256.ToLowerInvariant()) { return }
    Remove-Item -LiteralPath $Dest -Force
  }
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Dest) | Out-Null
  Write-Host ("    downloading " + (Split-Path -Leaf $Dest))
  Invoke-WebRequest -Uri $Url -OutFile $Dest -UseBasicParsing
  $actual = (Get-FileHash -LiteralPath $Dest -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $Sha256.ToLowerInvariant()) {
    Remove-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue
    throw "SHA-256 mismatch for $Url (expected $Sha256, got $actual)"
  }
}
function Find-SevenZip {
  if (-not [string]::IsNullOrWhiteSpace($SevenZipPath) -and (Test-Path -LiteralPath $SevenZipPath)) { return (Resolve-Path -LiteralPath $SevenZipPath).Path }
  $cmd = Get-Command 7z.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $cmd = Get-Command 7za.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  $cands = @(
    (Join-Path $env:ProgramFiles '7-Zip\7z.exe'),
    (Join-Path $env:ProgramFiles '7-Zip\7za.exe'),
    (Join-Path ${env:ProgramFiles(x86)} '7-Zip\7z.exe'),
    (Join-Path ${env:ProgramFiles(x86)} '7-Zip\7za.exe')
  )
  foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
  return $null
}
function Set-ShortcutAumid([string]$LnkPath, [string]$AppId) {
  if (-not ('LnkAumidHelper' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential, Pack = 4)]
public struct PROPERTYKEY { public Guid fmtid; public uint pid; }
[StructLayout(LayoutKind.Sequential)]
public struct PROPVARIANT { public ushort vt; public ushort r1; public ushort r2; public ushort r3; public IntPtr pwszVal; public IntPtr pad; }
[ComImport, Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
public interface IPropertyStore {
  int GetCount(out uint c);
  int GetAt(uint i, out PROPERTYKEY k);
  int GetValue(ref PROPERTYKEY k, out PROPVARIANT v);
  int SetValue(ref PROPERTYKEY k, ref PROPVARIANT v);
  int Commit();
}
public static class LnkAumidHelper {
  [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
  static extern void SHGetPropertyStoreFromParsingName(string path, IntPtr pbc, uint flags, ref Guid riid, out IPropertyStore store);
  public static void Set(string path, string appId) {
    Guid iid = new Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99");
    IPropertyStore store;
    SHGetPropertyStoreFromParsingName(path, IntPtr.Zero, 2, ref iid, out store);
    PROPERTYKEY key = new PROPERTYKEY();
    key.fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
    key.pid = 5;
    PROPVARIANT pv = new PROPVARIANT();
    pv.vt = 31;
    pv.pwszVal = Marshal.StringToHGlobalUni(appId);
    try {
      int hr = store.SetValue(ref key, ref pv);
      if (hr != 0) Marshal.ThrowExceptionForHR(hr);
      hr = store.Commit();
      if (hr != 0) Marshal.ThrowExceptionForHR(hr);
    } finally { Marshal.FreeHGlobal(pv.pwszVal); Marshal.ReleaseComObject(store); }
  }
}
'@
  }
  [LnkAumidHelper]::Set($LnkPath, $AppId)
}
function Save-ApiKeyIfNeeded([string]$KeyFile) {
  if ((Test-Path -LiteralPath $KeyFile) -and -not $ResetApiKey) { return }
  if (-not [Environment]::UserInteractive) { throw 'Interactive prompt required to enter DeepSeek API key. Run install.ps1 in an interactive PowerShell window.' }
  Write-Host 'Enter your DeepSeek API key (input hidden; stored with Windows DPAPI for current user only).' -ForegroundColor Yellow
  $sec = Read-Host 'DeepSeek API Key' -AsSecureString
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  try {
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    if ([string]::IsNullOrWhiteSpace($plain)) { throw 'API key cannot be empty.' }
    if ($plain -notmatch '^[\x21-\x7E]+$') { throw 'API key contains unexpected characters.' }
    $enc = ConvertFrom-SecureString -SecureString $sec
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $KeyFile) | Out-Null
    [System.IO.File]::WriteAllText($KeyFile, $enc, (New-Object System.Text.UTF8Encoding($false)))
    $plain = $null
  } finally {
    if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
  }
}

# 1. Interactive install root selection and safety checks
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
  $def = Get-DefaultRoot
  $answer = Read-Host ("Install directory [{0}]" -f $def)
  if ([string]::IsNullOrWhiteSpace($answer)) { $InstallRoot = $def } else { $InstallRoot = $answer.Trim('"') }
}
$InstallRoot = [System.IO.Path]::GetFullPath($InstallRoot)
if ($InstallRoot -match '^[A-Za-z]:\\?$') { throw "Install root must be a directory, not a drive root: $InstallRoot" }
$MarkerPath = Join-Path $InstallRoot $MarkerName
$AlreadyInstalled = Test-Path -LiteralPath $MarkerPath
if ((Test-Path -LiteralPath $InstallRoot) -and -not $AlreadyInstalled) {
  $existing = @(Get-ChildItem -LiteralPath $InstallRoot -Force -ErrorAction SilentlyContinue)
  if ($existing.Count -gt 0) {
    throw "Target directory is not empty and has no $MarkerName. Refusing to overwrite existing program or user data. Choose a fresh independent directory."
  }
}
if ($InstallRoot.Contains("'")) { throw "Install root must not contain a single quote character." }
$AppDir = Join-Path $InstallRoot 'app'
$DataDir = Join-Path $InstallRoot 'data'
$ProfileDir = Join-Path $DataDir 'profiles\desktop'
$WorkspaceDir = Join-Path $InstallRoot 'workspace'
$ClaudeHomeDir = if ([string]::IsNullOrWhiteSpace($ClaudeConfigDir)) { Join-Path $InstallRoot 'claude-home' } else { [System.IO.Path]::GetFullPath($ClaudeConfigDir) }
$AssetsDir = Join-Path $InstallRoot 'assets'
$OverridesDir = Join-Path $InstallRoot 'overrides'
$ScriptsDir = Join-Path $InstallRoot 'scripts'
$PackagesDir = Join-Path $InstallRoot 'packages'
$StoreDir = Join-Path $InstallRoot 'pnpm\store'
$BackupsDir = Join-Path $InstallRoot 'backups'
$SecretsDir = Join-Path $InstallRoot 'secrets'
$FwdRoot = $InstallRoot -replace '\\', '/'

Write-Step "Preparing isolated workbench at $InstallRoot"
if (-not $AlreadyInstalled) {
  foreach ($d in @($InstallRoot, $DataDir, (Join-Path $DataDir 'temp'), $ProfileDir, (Join-Path $DataDir 'agents'), $WorkspaceDir, $ClaudeHomeDir, $AssetsDir, $OverridesDir, $ScriptsDir, $PackagesDir, $StoreDir, $BackupsDir, $SecretsDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
  }
}

# 2. Prerequisite checks
Write-Step 'Checking Node.js and Claude Code CLI'
$nodeExe = Get-NodeExe
if (-not $nodeExe) { throw 'Node.js was not found. Install Node.js 22+ from https://nodejs.org/ or run: winget install OpenJS.NodeJS.LTS' }
Write-Ok "Node: $nodeExe"
$claudeExe = Find-ClaudeExe
Write-Ok "Claude Code CLI: $claudeExe"
if (-not [string]::IsNullOrWhiteSpace($DshSource)) {
  if (-not (Test-Path -LiteralPath (Join-Path $DshSource 'DeepSeek Harness.exe'))) { throw "DSH source does not contain DeepSeek Harness.exe: $DshSource" }
  $DshSource = (Resolve-Path -LiteralPath $DshSource).Path
} else {
  $DshSource = Find-DshSource
  if (-not $DshSource) { throw 'Installed DeepSeek Harness was not found. Install official DSH Desktop first or pass -DshSource <path>.' }
}
Write-Ok "DSH source: $DshSource"
$legacyDsh = Join-Path $env:USERPROFILE '.dsh'
if (Test-Path -LiteralPath $legacyDsh) { Write-Host '    Note: existing original DSH user directory detected; it is left untouched and never read, copied, or modified.' -ForegroundColor Yellow }
$rootNorm = $InstallRoot.TrimEnd('\')
$srcNorm = $DshSource.TrimEnd('\')
if ($rootNorm -ieq $srcNorm -or $rootNorm.StartsWith($srcNorm + '\', [System.StringComparison]::OrdinalIgnoreCase) -or $srcNorm.StartsWith($rootNorm + '\', [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "Install root must be a separate directory outside the existing DSH program directory: $DshSource"
}
$srcPrefix = ((Join-Path $DshSource '').TrimEnd('\') + '\').ToLowerInvariant()
$srcRunning = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
  $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($srcPrefix)
}
if ($srcRunning) { throw "Close the DSH instance at $DshSource before running install.ps1 so its program files can be copied safely." }

# 3. Copy isolated application and launcher/runtime files
Write-Step 'Preparing isolated directory structure and files'
$AppCopied = $false
if (-not (Test-Path -LiteralPath (Join-Path $AppDir 'DeepSeek Harness.exe'))) {
  if (Test-Path -LiteralPath $AppDir) { throw "Target app directory exists but is incomplete; refusing to overwrite. Choose a fresh independent directory." }
  New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
  & robocopy $DshSource $AppDir /E /R:0 /W:0 /NFL /NDL /NJH /NJS /NP /MT:16 | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "Failed to copy DSH application files (robocopy exit $LASTEXITCODE)" }
  $AppCopied = $true
  Write-Ok "Copied DSH application to $AppDir"
} else {
  Write-Ok 'Existing isolated app directory found; keeping it'
}

foreach ($f in @('launch-hidden.vbs', 'start-claude.ps1', 'start-claude.bat')) {
  Copy-Item -LiteralPath (Join-Path $RepoRoot ('launcher\' + $f)) -Destination (Join-Path $InstallRoot $f) -Force
}
foreach ($f in @('get-deepseek-key.ps1', 'change-api-key.ps1', 'self-update.ps1', 'patch-app.cjs', 'New-IconAssets.ps1')) {
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot $f) -Destination (Join-Path $ScriptsDir $f) -Force
}
$overlayTarget = Join-Path $OverridesDir 'claude-brand-overlay'
New-Item -ItemType Directory -Force -Path $overlayTarget | Out-Null
Copy-Item -Path (Join-Path $RepoRoot 'overrides\claude-brand-overlay\*') -Destination $overlayTarget -Recurse -Force
foreach ($bat in @('更换API密钥.bat')) {
  $srcBat = Join-Path $RepoRoot $bat
  if (Test-Path -LiteralPath $srcBat) { Copy-Item -LiteralPath $srcBat -Destination (Join-Path $InstallRoot $bat) -Force }
}
try { [System.IO.File]::WriteAllText((Join-Path $RepoRoot '.install-root'), $InstallRoot, (New-Object System.Text.UTF8Encoding($false))) } catch {}
Copy-Item -LiteralPath (Join-Path $RepoRoot 'assets\claude.ico') -Destination (Join-Path $AssetsDir 'claude.ico') -Force
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $ScriptsDir 'New-IconAssets.ps1') -SourceIcon (Join-Path $AssetsDir 'claude.ico') -OutDir $AssetsDir | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Failed to generate icon assets from assets\claude.ico' }
Write-Ok 'Prepared launcher, brand overlay, icons and helper scripts'

# 7-Zip binary for local update extraction (not included in repo)
if (-not (Test-Path -LiteralPath (Join-Path $AssetsDir '7za.exe'))) {
  $seven = Find-SevenZip
  if (-not $seven -and $InstallSevenZip) {
    Write-Step 'Installing 7-Zip with winget'
    & winget install --id 7zip.7zip -e --silent --accept-package-agreements --accept-source-agreements
    $seven = Find-SevenZip
  }
  if ($seven) { Copy-Item -LiteralPath $seven -Destination (Join-Path $AssetsDir '7za.exe') -Force; Write-Ok "7za ready from $seven" }
  elseif (-not $SkipSevenZip) { throw '7-Zip was not found. Install it (winget install --id 7zip.7zip -e), pass -SevenZipPath <path>, or pass -SkipSevenZip (local updates will need it later).' }
  else { Write-Warning '7-Zip not found; local update extraction will not work until 7za.exe is placed in assets\.' }
}

# 4. Profile configuration and pinned plugins
Write-Step 'Preparing isolated DSH desktop profile'
Get-PinnedFile $Pinned.PluginClaude.Url $Pinned.PluginClaude.Sha256 (Join-Path $PackagesDir $Pinned.PluginClaude.File)
Get-PinnedFile $Pinned.ThemeClaude.Url $Pinned.ThemeClaude.Sha256 (Join-Path $PackagesDir $Pinned.ThemeClaude.File)
Get-PinnedFile $Pinned.DshMarket.Url $Pinned.DshMarket.Sha256 (Join-Path $PackagesDir $Pinned.DshMarket.File)
Get-PinnedFile $Pinned.Villager.Url $Pinned.Villager.Sha256 (Join-Path $PackagesDir $Pinned.Villager.File)
Write-Ok 'Pinned plugin packages downloaded and SHA-256 verified'

$profileJson = Join-Path $ProfileDir 'package.json'
if (-not (Test-Path -LiteralPath $profileJson)) {
  $manifest = [ordered]@{
    name = 'dsh-profile-desktop'
    private = $true
    dependencies = [ordered]@{
      'claude-brand-overlay' = ('link:' + $FwdRoot + '/overrides/claude-brand-overlay')
      'dsh-plugin-claude' = ('file:' + $FwdRoot + '/packages/' + $Pinned.PluginClaude.File)
      'dsh-theme-claude' = ('file:' + $FwdRoot + '/packages/' + $Pinned.ThemeClaude.File)
      'dshmarket' = ('file:' + $FwdRoot + '/packages/' + $Pinned.DshMarket.File)
      'dsh-villager-widget' = ('file:' + $FwdRoot + '/packages/' + $Pinned.Villager.File)
    }
    dsh = @{ profile = @{ bundles = @('@deepseek-ai/dsh-base', '@deepseek-ai/dsh-web-app', '@deepseek-ai/dsh-desktop-host', 'dsh-plugin-claude', 'dsh-theme-claude', 'claude-brand-overlay', 'dshmarket', 'dsh-villager-widget') } }
  }
  ($manifest | ConvertTo-Json -Depth 12) | Set-Content -LiteralPath $profileJson -Encoding UTF8
}
$wsYaml = @"
packages:
  - .

nodeLinker: hoisted
autoInstallPeers: false
storeDir: '$InstallRoot\pnpm\store'
minimumReleaseAgeExclude:
  - dshmarket@$MarketVersion
  - dsh-villager-widget@$VillagerVersion
"@
Set-Content -LiteralPath (Join-Path $ProfileDir 'pnpm-workspace.yaml') -Value $wsYaml -Encoding UTF8
if (-not (Test-Path -LiteralPath (Join-Path $ProfileDir 'cordis.yml'))) {
  Copy-Item -LiteralPath (Join-Path $RepoRoot 'templates\profile\cordis.yml') -Destination (Join-Path $ProfileDir 'cordis.yml') -Force
}
if (-not (Test-Path -LiteralPath (Join-Path $ProfileDir 'cordis.patch.yml'))) {
  $patch = Get-Content -LiteralPath (Join-Path $RepoRoot 'templates\profile\cordis.patch.yml.template') -Raw -Encoding UTF8
  $patch = $patch.Replace('{{WORKSPACE_PATH}}', $WorkspaceDir).Replace('{{CLAUDE_CONFIG_DIR}}', $ClaudeHomeDir).Replace('{{CLAUDE_EXECUTABLE}}', $claudeExe)
  [System.IO.File]::WriteAllText((Join-Path $ProfileDir 'cordis.patch.yml'), $patch, (New-Object System.Text.UTF8Encoding($false)))
}

# Detect DSH runtime version; theme 1.4.0 targets DSH 0.4 and villager needs an exact exemption there.
$dshVersion = $null
$runtimeMeta = Join-Path $AppDir 'resources\runtime\primary-runtime\runtime.json'
if (Test-Path -LiteralPath $runtimeMeta) {
  try { $dshVersion = [string]((Get-Content -LiteralPath $runtimeMeta -Raw -Encoding UTF8 | ConvertFrom-Json).desktopVersion) } catch {}
}
if ([string]::IsNullOrWhiteSpace($dshVersion)) { throw "Cannot detect the bundled DSH runtime version from $runtimeMeta." }
if ($dshVersion -notmatch '^0\.4\.') {
  throw "This template now targets DSH 0.4.x (detected $dshVersion). Use an older template revision for DSH 0.3.x or update DSH Desktop."
}
Write-Ok "DSH runtime version: $dshVersion"
if ($dshVersion -match '^0\.4\.') {
  $compatPath = Join-Path $ProfileDir 'compatibility.json'
  $compat = [ordered]@{}
  if (Test-Path -LiteralPath $compatPath) {
    try {
      $old = Get-Content -LiteralPath $compatPath -Raw -Encoding UTF8 | ConvertFrom-Json
      foreach ($prop in $old.PSObject.Properties) { $compat[$prop.Name] = @($prop.Value) }
    } catch {}
  }
  $vk = 'dsh-villager-widget@' + $VillagerVersion
  $versions = @($compat[$vk])
  if ($versions -notcontains $dshVersion) { $versions += $dshVersion }
  $compat[$vk] = $versions
  [System.IO.File]::WriteAllText($compatPath, ($compat | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding($false)))
}

# Run DSH's own plugin manager against the isolated profile
$cliJs = Join-Path $AppDir 'resources\app.asar\dsh\node_modules\@deepseek-ai\dsh-desktop-host\lib\cli.js'
$appExe = Join-Path $AppDir 'DeepSeek Harness.exe'
$envBackup = @{}
foreach ($name in @('ELECTRON_RUN_AS_NODE','DSH_HOME','DSH_AGENTS_HOME','DSH_PROFILE','DSH_PROFILE_DIR','DSH_INSTALL_DIR','DSH_NODE_EXECUTABLE','TEMP','TMP')) {
  $envBackup[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}
try {
  $env:ELECTRON_RUN_AS_NODE = '1'
  $env:DSH_HOME = $DataDir
  $env:DSH_AGENTS_HOME = Join-Path $DataDir 'agents'
  $env:DSH_PROFILE = 'desktop'
  $env:DSH_PROFILE_DIR = $ProfileDir
  $env:DSH_INSTALL_DIR = Join-Path $AppDir 'resources\app.asar\dsh\node_modules\@deepseek-ai\dsh'
  $env:DSH_NODE_EXECUTABLE = $appExe
  $env:TEMP = Join-Path $DataDir 'temp'
  $env:TMP = Join-Path $DataDir 'temp'
  Push-Location $ProfileDir
  try {
    & $appExe --expose-internals $cliJs plugin --profile desktop install --ignore-scripts "--store-dir=$StoreDir"
    if ($LASTEXITCODE -ne 0) { throw "DSH plugin install failed (exit $LASTEXITCODE)" }
  } finally { Pop-Location }
} finally {
  foreach ($name in $envBackup.Keys) {
    if ($null -eq $envBackup[$name]) { Remove-Item -LiteralPath ("Env:" + $name) -ErrorAction SilentlyContinue }
    else { [Environment]::SetEnvironmentVariable($name, $envBackup[$name], 'Process') }
  }
}
Write-Ok 'Profile dependencies installed (bridge, theme, brand overlay, marketplace)'

# 5. DPAPI API key storage
Write-Step 'Configuring DeepSeek API key (DPAPI, current user)'
Write-Host '    Reminder: the DeepSeek API Key entered here is for the Claude Code bridge and is saved with DPAPI.' -ForegroundColor Yellow
Write-Host '    DSH account login is separate: first launch of the isolated DSH may require a one-time sign-in (stored only in <root>\data).' -ForegroundColor Yellow
$keyDir = $SecretsDir
$keyFile = Join-Path $keyDir 'deepseek_key.dpapi'
Save-ApiKeyIfNeeded $keyFile
Write-Ok "API key stored encrypted at $keyFile"

# 6. Backup and patch isolated app copy
Write-Step 'Applying local display/silent-exit/local-update patches'
$processes = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
  $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith((($AppDir.TrimEnd('\') + '\').ToLowerInvariant()))
}
if ($processes) { throw "The isolated DSH is currently running from $AppDir. Close it before running install.ps1." }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$marker = $null
if ($AlreadyInstalled) { try { $marker = Get-Content -LiteralPath $MarkerPath -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} }
if (-not $marker -or -not $marker.originalBackup) {
  $backupDir = Join-Path $BackupsDir ('install-' + $stamp)
  New-Item -ItemType Directory -Force -Path (Join-Path $backupDir 'resources') | Out-Null
  Copy-Item -LiteralPath (Join-Path $AppDir 'resources\app.asar') -Destination (Join-Path $backupDir 'resources\app.asar') -Force
  foreach ($f in @('tray.ico', 'icon.png', 'app-update.yml')) {
    $src = Join-Path $AppDir ('resources\' + $f)
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $backupDir ('resources\' + $f)) -Force }
  }
  $origRel = 'backups\install-' + $stamp
} else {
  $origRel = [string]$marker.originalBackup
}
try {
  & $nodeExe (Join-Path $ScriptsDir 'patch-app.cjs') $AppDir $InstallRoot
  if ($LASTEXITCODE -ne 0) { throw "patch-app.cjs failed (exit $LASTEXITCODE)" }
} catch {
  Write-Warning 'Patching failed; restoring backups from the original install backup.'
  $restoreRel = if ($origRel) { $origRel } else { 'backups\install-' + $stamp }
  $restoreDir = Join-Path $InstallRoot $restoreRel
  if (Test-Path -LiteralPath (Join-Path $restoreDir 'resources\app.asar')) { Copy-Item -LiteralPath (Join-Path $restoreDir 'resources\app.asar') -Destination (Join-Path $AppDir 'resources\app.asar') -Force }
  foreach ($f in @('tray.ico', 'icon.png')) {
    $src = Join-Path $restoreDir ('resources\' + $f)
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path $AppDir ('resources\' + $f)) -Force }
  }
  throw
}
Write-Ok 'Isolated app patched (icons, AUMID, full-exit close, local update handoff)'

# 7. Desktop shortcut
Write-Step 'Creating desktop Claude shortcut'
$desktopDir = [Environment]::GetFolderPath('Desktop')
$launchVbs = Join-Path $InstallRoot 'launch-hidden.vbs'
function Test-OwnShortcut([string]$lnkPath) {
  if (-not (Test-Path -LiteralPath $lnkPath)) { return $false }
  try {
    $wsobj = New-Object -ComObject WScript.Shell
    $scobj = $wsobj.CreateShortcut($lnkPath)
    return ($scobj.Arguments -like ('*' + $launchVbs + '*'))
  } catch { return $false }
}
$shortcutPath = Join-Path $desktopDir 'Claude.lnk'
if ((Test-Path -LiteralPath $shortcutPath) -and -not (Test-OwnShortcut $shortcutPath)) {
  Write-Host "Desktop 'Claude.lnk' already exists and does not belong to this workbench. It will NOT be overwritten." -ForegroundColor Yellow
  while ($true) {
    $answerName = Read-Host 'Enter a different shortcut name without .lnk [Claude-Workbench]'
    if ([string]::IsNullOrWhiteSpace($answerName)) { $answerName = 'Claude-Workbench' }
    $safeName = ($answerName.Trim() -replace '[\\/:*?"<>|]', '-')
    if ([string]::IsNullOrWhiteSpace($safeName)) { continue }
    $candidate = Join-Path $desktopDir ($safeName + '.lnk')
    if (-not (Test-Path -LiteralPath $candidate) -or (Test-OwnShortcut $candidate)) { $shortcutPath = $candidate; break }
    Write-Host "Shortcut '$safeName.lnk' already exists. Please choose another name." -ForegroundColor Yellow
  }
}
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut($shortcutPath)
$lnk.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
$lnk.Arguments = '"' + $launchVbs + '"'
$lnk.WorkingDirectory = $WorkspaceDir
$lnk.IconLocation = (Join-Path $AssetsDir 'claude.ico') + ',0'
$lnk.Description = 'Claude'
$lnk.WindowStyle = 1
$lnk.Save()
Set-ShortcutAumid $shortcutPath 'com.claude.dsh.fdrive'
Write-Ok "Shortcut created: $shortcutPath"

# 8. Marker
$newMarker = [ordered]@{
  schemaVersion = 1
  installRoot = $InstallRoot
  installedAt = (Get-Date).ToString('o')
  originalBackup = $origRel
  shortcut = $shortcutPath
  patched = $true
  versions = @{ dshSource = $DshSource; dshRuntime = $dshVersion; pluginClaude = $PluginVersion; themeClaude = $ThemeVersion; dshMarket = $MarketVersion; villager = $VillagerVersion }
}
[System.IO.File]::WriteAllText($MarkerPath, ($newMarker | ConvertTo-Json -Depth 8), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "`nInstallation complete." -ForegroundColor Green
Write-Host ("  Root: {0}" -f $InstallRoot)
Write-Host ("  Launch: double-click {0}, or run {1}" -f $shortcutPath, (Join-Path $InstallRoot 'launch-hidden.vbs'))
Write-Host ("  Backup: {0}" -f (Join-Path $InstallRoot $origRel))
Write-Host '  Next: double-click desktop Claude; if DSH asks for account login, sign in once (stored inside data\ only).'
Write-Host '  Rollback: powershell -ExecutionPolicy Bypass -File scripts\rollback.ps1 -InstallRoot <root>'
