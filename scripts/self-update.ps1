param(
  [Parameter(Mandatory=$true)][string]$Installer,
  [Parameter(Mandatory=$true)][int]$ProcessId,
  [string]$Target = '',
  [switch]$NoRestart,
  [switch]$SkipProcessWait
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($Target)) { $Target = Join-Path $Root 'app' }
$Log = Join-Path $Root 'self-update.log'
function Write-Log([string]$Message) {
  try { Add-Content -LiteralPath $Log -Value ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $Message) -Encoding UTF8 } catch {}
}
try {
  Write-Log "update requested: installer=$Installer pid=$ProcessId target=$Target"
  if (-not (Test-Path -LiteralPath $Installer)) { throw "installer not found: $Installer" }
  $SevenZa = Join-Path $Root 'assets\7za.exe'
  $Patch = Join-Path $PSScriptRoot 'patch-app.cjs'
  if (-not (Test-Path -LiteralPath $SevenZa)) { throw "7za not found: $SevenZa (install 7-Zip or copy 7za.exe there)" }
  if (-not (Test-Path -LiteralPath $Patch)) { throw "patcher not found: $Patch" }

  if (-not $SkipProcessWait) {
    try { Wait-Process -Id $ProcessId -Timeout 30 -ErrorAction SilentlyContinue } catch {}
    $prefix = ($Target.TrimEnd('\') + '\').ToLowerInvariant()
    $deadline = (Get-Date).AddSeconds(40)
    while ((Get-Date) -lt $deadline) {
      $left = Get-CimInstance Win32_Process | Where-Object {
        $_.ProcessId -ne $PID -and $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($prefix)
      }
      if (-not $left) { break }
      Start-Sleep -Milliseconds 500
    }
    if ($left) {
      foreach ($p in $left) { try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {} }
      Start-Sleep -Seconds 2
    }
  }

  $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
  $parent = Split-Path -Parent $Target
  $staging = Join-Path $parent ('app.update-' + $stamp)
  if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
  Write-Log "extracting update package to $staging"
  & $SevenZa x -y "-o$staging" $Installer > $null 2>&1
  if ($LASTEXITCODE -ne 0) { throw "7za extraction failed: exit=$LASTEXITCODE" }
  $stagedExe = Join-Path $staging 'DeepSeek Harness.exe'
  $stagedAsar = Join-Path $staging 'resources\app.asar'
  if (-not (Test-Path -LiteralPath $stagedExe) -or -not (Test-Path -LiteralPath $stagedAsar)) { throw 'extracted update package is incomplete' }

  $node = $null
  $cmd = Get-Command node.exe -ErrorAction SilentlyContinue
  if ($cmd) { $node = $cmd.Source }
  $defaultNode = Join-Path $env:ProgramFiles 'nodejs\node.exe'
  if (-not $node -and (Test-Path -LiteralPath $defaultNode)) { $node = $defaultNode }
  if (-not $node) { throw 'node.exe not found for patcher' }
  Write-Log "patching staged app with $node"
  & $node $Patch $staging $Root *>> $Log
  if ($LASTEXITCODE -ne 0) { throw "patcher failed: exit=$LASTEXITCODE" }

  $oldBackup = $null
  if (Test-Path -LiteralPath $Target) {
    $backupRoot = Join-Path $Root 'backups'
    if (-not (Test-Path -LiteralPath $backupRoot)) { New-Item -ItemType Directory -Force -Path $backupRoot | Out-Null }
    $oldBackup = Join-Path $backupRoot ('app-pre-update-' + $stamp)
    Write-Log "moving old app to $oldBackup"
    Move-Item -LiteralPath $Target -Destination $oldBackup
  }
  try {
    Write-Log "installing updated app to $Target"
    Move-Item -LiteralPath $staging -Destination $Target
  } catch {
    Write-Log "swap failed: $($_.Exception.Message); restoring old app"
    if ($oldBackup -and (Test-Path -LiteralPath $oldBackup) -and -not (Test-Path -LiteralPath $Target)) {
      Move-Item -LiteralPath $oldBackup -Destination $Target -ErrorAction SilentlyContinue
    }
    throw
  }

  if (-not $NoRestart) {
    Write-Log 'update installed; launching isolated DSH via silent launcher'
    try {
      $launchVbs = Join-Path $Root 'launch-hidden.vbs'
      Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\wscript.exe') -ArgumentList ('"' + $launchVbs + '"') -WindowStyle Hidden
      Start-Sleep -Seconds 8
      $prefix = ($Target.TrimEnd('\') + '\').ToLowerInvariant()
      $started = Get-CimInstance Win32_Process -Filter "Name = 'DeepSeek Harness.exe'" -ErrorAction SilentlyContinue | Where-Object {
        $_.ExecutablePath -and $_.ExecutablePath.ToLowerInvariant().StartsWith($prefix)
      }
      if (-not $started) {
        Write-Log 'silent launcher did not start app within 8s; falling back to direct start-claude.ps1'
        $startPs1 = Join-Path $Root 'start-claude.ps1'
        Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $startPs1 + '"') -WindowStyle Hidden
      } else {
        Write-Log 'DSH application process detected after restart'
      }
    } catch {
      Write-Log ('restart launch error: ' + $_.Exception.Message)
    }
  }
  Write-Log 'update completed successfully'
} catch {
  Write-Log ('ERROR: ' + $_.Exception.Message)
  exit 1
}
