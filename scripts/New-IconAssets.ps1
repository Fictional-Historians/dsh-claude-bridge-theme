param(
  [string]$SourceIcon = (Join-Path (Split-Path -Parent $PSScriptRoot) 'assets\claude.ico'),
  [string]$OutDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'assets')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (-not (Test-Path -LiteralPath $SourceIcon)) { throw "Source icon not found: $SourceIcon" }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$sizes = @(16, 32, 48, 256)
$raw = [System.IO.File]::ReadAllBytes($SourceIcon)
$srcFrames = @{}
if ($raw.Length -ge 6 -and [BitConverter]::ToUInt16($raw, 0) -eq 0 -and [BitConverter]::ToUInt16($raw, 2) -eq 1) {
  $count = [BitConverter]::ToUInt16($raw, 4)
  for ($i = 0; $i -lt $count; $i++) {
    $pos = 6 + 16 * $i
    if ($pos + 16 -gt $raw.Length) { break }
    $w = [int]$raw[$pos]; if ($w -eq 0) { $w = 256 }
    $len = [BitConverter]::ToUInt32($raw, $pos + 8)
    $off = [BitConverter]::ToUInt32($raw, $pos + 12)
    if ($off + $len -gt $raw.Length) { continue }
    $data = New-Object byte[] $len
    [Array]::Copy($raw, $off, $data, 0, $len)
    if ($len -ge 8 -and $data[0] -eq 0x89 -and $data[1] -eq 0x50 -and $data[2] -eq 0x4E -and $data[3] -eq 0x47) {
      $srcFrames[$w] = $data
    }
  }
}
$pngData = @{}
foreach ($size in $sizes) {
  if ($srcFrames.ContainsKey($size)) {
    $pngData[$size] = $srcFrames[$size]
    [System.IO.File]::WriteAllBytes((Join-Path $OutDir ("claude-$size.png")), $pngData[$size])
  } else {
    $icon = $null; $srcBmp = $null; $bmp = $null; $g = $null
    try {
      $icon = New-Object System.Drawing.Icon($SourceIcon, $size, $size)
      $srcBmp = $icon.ToBitmap()
      $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
      $g = [System.Drawing.Graphics]::FromImage($bmp)
      $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
      $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
      $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
      $g.Clear([System.Drawing.Color]::Transparent)
      $g.DrawImage($srcBmp, 0, 0, $size, $size)
      $g.Dispose(); $g = $null
      $pngPath = Join-Path $OutDir ("claude-$size.png")
      $bmp.Save($pngPath, [System.Drawing.Imaging.ImageFormat]::Png)
      $pngData[$size] = [System.IO.File]::ReadAllBytes($pngPath)
    } catch {
      throw "Icon source has neither a PNG $size frame nor a readable fallback frame. Replace assets/claude.ico with an ICO containing 16/32/48/256 frames."
    } finally {
      if ($g) { $g.Dispose() }
      if ($bmp) { $bmp.Dispose() }
      if ($srcBmp) { $srcBmp.Dispose() }
      if ($icon) { $icon.Dispose() }
    }
  }
}
$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($ms)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
foreach ($size in $sizes) {
  $bytes = $pngData[$size]
  $dim = if ($size -ge 256) { 0 } else { $size }
  $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
  $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$bytes.Length); $bw.Write([uint32]$offset)
  $offset += $bytes.Length
}
foreach ($size in $sizes) { $bw.Write($pngData[$size]) }
$bw.Flush()
[System.IO.File]::WriteAllBytes((Join-Path $OutDir 'claude-tray.ico'), $ms.ToArray())
$bw.Dispose(); $ms.Dispose()
Write-Output ("Generated Claude icon assets in {0}" -f $OutDir)
