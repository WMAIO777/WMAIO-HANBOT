# Sync this collection to the Hanbot developer folder as GBK.
# Source stays UTF-8. Never edit the GBK copy.
# UTF-8 / UTF-8-BOM -> GBK (CP936, no BOM). Already GBK stays GBK.
# ASCII-only: Windows PowerShell reads this file as ANSI.

param()

$ErrorActionPreference = "Stop"

$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$devRoot = "C:\Users\Administrator.USER-20261116UM\Desktop\2\league of legends\developer"
$dstName = "WM-AIO"
if (-not (Test-Path -LiteralPath $devRoot)) {
  New-Item -ItemType Directory -Force -Path $devRoot | Out-Null
}

$utf8Strict = New-Object System.Text.UTF8Encoding $false, $true
$utf8Loose = New-Object System.Text.UTF8Encoding $false
$gbk = [System.Text.Encoding]::GetEncoding(936)

function Test-Utf8([byte[]]$bytes) {
  try { [void]$utf8Strict.GetString($bytes); return $true } catch { return $false }
}

function Read-LuaText([string]$path) {
  $bytes = [System.IO.File]::ReadAllBytes($path)
  if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    return $utf8Loose.GetString($bytes, 3, $bytes.Length - 3), "utf8-bom"
  }
  if (Test-Utf8 $bytes) { return $utf8Loose.GetString($bytes), "utf8" }
  return $gbk.GetString($bytes), "gbk"
}

function Assert-Shard([string]$dir) {
  $header = Join-Path $dir "header.lua"
  if (-not (Test-Path -LiteralPath $header)) { throw "No header.lua in $dir" }
  $text, $enc = Read-LuaText $header
  $listed = New-Object "System.Collections.Generic.HashSet[string]"
  $inShard = $false
  foreach ($line in ($text -split "`r?`n")) {
    if ($line -match '^\s*shard\s*=') { $inShard = $true }
    if ($inShard) {
      if ($line -match '"([^"]+)"') { [void]$listed.Add($Matches[1]) }
      if ($line -match '^\s*\}') { $inShard = $false }
    }
  }
  $missing = New-Object System.Collections.Generic.List[string]
  foreach ($file in (Get-ChildItem -LiteralPath $dir -Recurse -File -Filter "*.lua")) {
    $rel = $file.FullName.Substring($dir.Length + 1)
    if ($rel -ieq "header.lua") { continue }
    if ($rel -like "tools\*") { continue }
    $key = (($rel -replace "\\", "/") -replace "\.lua$", "")
    if (-not $listed.Contains($key)) { $missing.Add($key) }
  }
  $extra = New-Object System.Collections.Generic.List[string]
  foreach ($key in $listed) {
    $path = Join-Path $dir (($key -replace "/", "\") + ".lua")
    if (-not (Test-Path -LiteralPath $path)) { $extra.Add($key) }
  }
  if ($missing.Count -gt 0 -or $extra.Count -gt 0) {
    foreach ($m in $missing) { Write-Host ("[SHARD] missing  " + $m) }
    foreach ($e in $extra) { Write-Host ("[SHARD] extra    " + $e) }
    throw "header.shard does not match lua files"
  }
  Write-Host ("[SHARD] ok  " + $listed.Count + " files")
}

Assert-Shard $root

$dst = Join-Path $devRoot $dstName
if (Test-Path -LiteralPath $dst) { Remove-Item -Recurse -Force -LiteralPath $dst }

$lua = 0
$other = 0
foreach ($file in (Get-ChildItem -LiteralPath $root -Recurse -File)) {
  $rel = $file.FullName.Substring($root.Length + 1)
  if ($rel -like "tools\*") { continue }
  $target = Join-Path $dst $rel
  $targetDir = Split-Path $target -Parent
  if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
  }
  if ($file.Extension -eq ".lua") {
    $text, $enc = Read-LuaText $file.FullName
    [System.IO.File]::WriteAllText($target, $text, $gbk)
    $lua++
  } else {
    Copy-Item -LiteralPath $file.FullName -Destination $target -Force
    $other++
  }
}

Assert-Shard $dst

$srcMenu = Join-Path $root "menu.lua"
$dstMenu = Join-Path $dst "menu.lua"
$srcText, $srcEnc = Read-LuaText $srcMenu
$dstText, $dstEnc = Read-LuaText $dstMenu
if ($srcText -ne $dstText) { throw "GBK menu.lua does not round-trip" }
if ($dstEnc -ne "gbk") { throw "synced menu.lua is not GBK" }

Write-Host ("[SYNC] " + $dst)
Write-Host ("       lua=" + $lua + "  other=" + $other + "  menu " + $srcEnc + " -> GBK")
