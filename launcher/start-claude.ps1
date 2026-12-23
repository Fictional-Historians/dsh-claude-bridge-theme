# Isolated DSH workbench launcher.
# Injects the DPAPI-protected DeepSeek API key into this process environment only.
# No secret is printed, saved, placed on a command line, or written to configuration.
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Exe = Join-Path $Root 'app\DeepSeek Harness.exe'
$Workspace = Join-Path $Root 'workspace'
$DataDir = Join-Path $Root 'data'
$ElectronDir = Join-Path $DataDir 'electron'
$ClaudeHome = Join-Path $Root 'claude-home'
$DpapiScript = Join-Path $Root 'scripts\get-deepseek-key.ps1'

# Apply a prepared local update staged as app.pending once no isolated app instance is running.
try {
  $PendingApp = Join-Path $Root 'app.pending'
  $CurrentApp = Join-Path $Root 'app'
  if (Test-Path -LiteralPath $PendingApp) {
    $prefix = ($CurrentApp.TrimEnd('\') + '\').ToLowerInvariant()
    $busy = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
      $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($prefix)
    }
    if (-not $busy) {
      $backupRoot = Join-Path $Root 'backups'
      New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
      $backupApp = Join-Path $backupRoot ('app-pre-update-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
      if (Test-Path -LiteralPath $CurrentApp) { Move-Item -LiteralPath $CurrentApp -Destination $backupApp }
      try {
        Move-Item -LiteralPath $PendingApp -Destination $CurrentApp
      } catch {
        if ((Test-Path -LiteralPath $backupApp) -and -not (Test-Path -LiteralPath $CurrentApp)) {
          Move-Item -LiteralPath $backupApp -Destination $CurrentApp -ErrorAction SilentlyContinue
        }
      }
    }
  }
} catch {}

if (-not (Test-Path -LiteralPath $Exe)) { throw "Missing isolated DSH executable: $Exe" }
if (-not (Test-Path -LiteralPath $DataDir)) { throw "Missing isolated data directory: $DataDir" }
if (-not (Test-Path -LiteralPath $ClaudeHome)) { throw "Missing isolated Claude home: $ClaudeHome" }
if (-not (Test-Path -LiteralPath $DpapiScript)) { throw 'DPAPI helper not found' }

# Scrub runtime state belonging to another DSH/Electron instance or an outer Claude session.
$scrubNames = @('ELECTRON_RUN_AS_NODE','DSH_SESSION_ID','DSH_WEB_URL','DSH_SHELL','DSH_HOME','DSH_AGENTS_HOME','DSH_PROFILE','DSH_PROFILE_DIR','DSH_INSTALL_DIR','DSH_NODE_EXECUTABLE','DSH_PORT','DSH_WEB_PORT')
foreach ($name in $scrubNames) { Remove-Item -LiteralPath ("Env:" + $name) -ErrorAction SilentlyContinue }
Get-ChildItem Env: | Where-Object { $_.Name -match '^(DSH_|ELECTRON_|ANTHROPIC|CLAUDE|DEEPSEEK)' } | ForEach-Object { Remove-Item -LiteralPath ("Env:" + $_.Name) -ErrorAction SilentlyContinue }

# Desktop-host always starts with --host 127.0.0.1 --port 0, so the OS assigns a random loopback port.
# Fixed-port variables were scrubbed above; no 3080/6200 or existing DSH port is occupied.
# All DSH-owned state stays under this single isolated root.
$env:DSH_HOME = $DataDir
$env:DSH_AGENTS_HOME = Join-Path $DataDir 'agents'
$env:DSH_PROFILE = 'desktop'
$env:DSH_PROFILE_DIR = Join-Path $DataDir 'profiles\desktop'
$env:DSH_INSTALL_DIR = Join-Path $Root 'app\resources\app.asar\dsh\node_modules\@deepseek-ai\dsh'
$env:DSH_NODE_EXECUTABLE = $Exe
$env:TEMP = Join-Path $DataDir 'temp'
$env:TMP = Join-Path $DataDir 'temp'

# Claude Code uses its own isolated config home and DeepSeek's Anthropic-compatible endpoint.
$env:CLAUDE_CONFIG_DIR = $ClaudeHome
$env:ANTHROPIC_BASE_URL = 'https://api.deepseek.com/anthropic'
$env:ANTHROPIC_MODEL = 'deepseek-flash[1m]'
$env:ANTHROPIC_DEFAULT_OPUS_MODEL = 'deepseek-flash[1m]'
$env:ANTHROPIC_DEFAULT_SONNET_MODEL = 'deepseek-flash[1m]'
$env:ANTHROPIC_DEFAULT_HAIKU_MODEL = 'deepseek-flash'
$env:ANTHROPIC_SMALL_FAST_MODEL = 'deepseek-flash'
$env:CLAUDE_CODE_SUBAGENT_MODEL = 'deepseek-flash'
$env:CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = '1'
$env:DISABLE_AUTOUPDATER = '1'
$env:DISABLE_TELEMETRY = '1'
$env:DISABLE_ERROR_REPORTING = '1'

# DPAPI helper: capture stdout in memory only and validate without emitting it.
$secretValue = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $DpapiScript
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($secretValue)) { $secretValue = $null; throw 'DPAPI helper did not return a usable secret' }
$secretValue = [string]$secretValue
if ($secretValue -notmatch '^[\x21-\x7E]+$') { $secretValue = $null; throw 'DPAPI helper returned unexpected characters' }
$env:ANTHROPIC_AUTH_TOKEN = $secretValue
$secretValue = $null

try {
  New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null
  New-Item -ItemType Directory -Path $ElectronDir -Force | Out-Null
  $process = Start-Process -FilePath $Exe -ArgumentList "--user-data-dir=$ElectronDir" -WorkingDirectory $Workspace -PassThru
  Write-Output ("DSH workbench started (pid={0}); root={1}" -f $process.Id, $Root)
}
finally {
  Remove-Item Env:ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
  $secretValue = $null
}
