[CmdletBinding()]
param(
  [string]$InstallRoot = ''
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
  $scriptDir = $PSScriptRoot
  $candidateRoot = Split-Path -Parent $scriptDir
  if (Test-Path -LiteralPath (Join-Path $candidateRoot '.dsh-workbench.json')) {
    $InstallRoot = $candidateRoot
  } else {
    $pointer = Join-Path $candidateRoot '.install-root'
    if (Test-Path -LiteralPath $pointer) {
      $fromPointer = (Get-Content -LiteralPath $pointer -Raw -Encoding UTF8).Trim()
      if ($fromPointer -and (Test-Path -LiteralPath (Join-Path $fromPointer '.dsh-workbench.json'))) { $InstallRoot = $fromPointer }
    }
  }
}
if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
  $InstallRoot = Read-Host 'Install root containing .dsh-workbench.json'
}
if ([string]::IsNullOrWhiteSpace($InstallRoot)) { throw 'Install root is required.' }
$InstallRoot = [System.IO.Path]::GetFullPath($InstallRoot.Trim('"'))
if (-not (Test-Path -LiteralPath (Join-Path $InstallRoot '.dsh-workbench.json'))) {
  throw "Not an installed workbench root: $InstallRoot"
}
if (-not [Environment]::UserInteractive) {
  throw 'Interactive prompt required. Double-click the .bat file or run this script in a PowerShell window.'
}
Write-Host 'Enter your new DeepSeek API key (hidden input; current-user DPAPI encryption).' -ForegroundColor Yellow
$sec = Read-Host 'DeepSeek API Key' -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
try {
  $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
  if ([string]::IsNullOrWhiteSpace($plain)) { throw 'API key cannot be empty.' }
  if ($plain -notmatch '^[\x21-\x7E]+$') { throw 'API key contains unexpected characters.' }
  $enc = ConvertFrom-SecureString -SecureString $sec
  $secretDir = Join-Path $InstallRoot 'secrets'
  New-Item -ItemType Directory -Force -Path $secretDir | Out-Null
  $keyFile = Join-Path $secretDir 'deepseek_key.dpapi'
  [System.IO.File]::WriteAllText($keyFile, $enc, (New-Object System.Text.UTF8Encoding($false)))
  $plain = $null
  Write-Host "API key updated (DPAPI encrypted): $keyFile" -ForegroundColor Green
} finally {
  if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}
