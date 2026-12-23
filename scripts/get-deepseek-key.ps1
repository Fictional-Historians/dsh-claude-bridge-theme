# Decrypts the current user's DPAPI-protected DeepSeek API key and writes it to stdout.
# Plaintext is never written to disk by this script; the launcher keeps it in memory only.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$keyFile = Join-Path $Root 'secrets\deepseek_key.dpapi'
if (-not (Test-Path -LiteralPath $keyFile)) { throw 'DPAPI key file not found. Run 安装.bat / setup.bat first.' }
$encrypted = (Get-Content -LiteralPath $keyFile -Raw -Encoding UTF8).Trim()
if ([string]::IsNullOrWhiteSpace($encrypted)) { throw 'DPAPI key file is empty.' }
$secure = ConvertTo-SecureString -String $encrypted
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
  $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
  [Console]::Out.Write($plain)
} finally {
  if ($bstr -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
  $plain = $null
}
