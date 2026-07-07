# Scaffold a fresh, empty .psfm folder model you can author into.
#
# Clones the self-contained skeleton (templates/empty.psfm) to a new path, then
# prints the per-model class UUIDs (the values to stamp into each object's `Origin`)
# and, optionally, a batch of fresh instance UUIDs to assign to the objects you add.
#
# Usage:
#   powershell -File scaffold_model.ps1 -Dest "D:\work\MyLine.psfm"
#   powershell -File scaffold_model.ps1 -Dest "D:\work\MyLine.psfm" -Uuids 12 -Force
#   powershell -File scaffold_model.ps1 -Dest "..." -Source "D:\other\Known.psfm"  # clone a different model's libraries
#
# After this, author object YAML under  <Dest>\Models\Model\  and validate with:
#   com_validate.ps1 -Model "<Dest>\`$.spp"
param(
  [Parameter(Mandatory = $true)][string]$Dest,
  [string]$Source,
  [int]$Uuids = 0,
  [switch]$Force
)

$ErrorActionPreference = "Stop"

if (-not $Source -or $Source -eq "") {
  $Source = Join-Path $PSScriptRoot "..\templates\empty.psfm"
}
if (-not (Test-Path $Source)) { throw "Source skeleton not found: $Source" }
if (Test-Path $Dest) {
  if ($Force) { Remove-Item -Recurse -Force $Dest }
  else { throw "Dest already exists (use -Force to overwrite): $Dest" }
}

Copy-Item -Recurse $Source $Dest
# $.spp is the (empty) COM entry-point sentinel; make sure it exists.
$spp = Join-Path $Dest '$.spp'
if (-not (Test-Path $spp)) { New-Item -ItemType File -Path $spp | Out-Null }

Write-Host "[scaffold] created $Dest"
Write-Host "[scaffold] COM entry point: `"$Dest\`$.spp`""
Write-Host ""
Write-Host "Class UUIDs for THIS model (stamp as each object's Origin:):"
Write-Host "----------------------------------------------------------------"
foreach ($lib in @("MaterialFlow", "InformationFlow", "UserInterface")) {
  $dir = Join-Path $Dest $lib
  if (-not (Test-Path $dir)) { continue }
  Get-ChildItem $dir -Filter *.yaml | Where-Object { $_.Name -ne '$.yaml' -and $_.Name -ne 'Toolbar.yaml' } | ForEach-Object {
    $u = (Select-String -Path $_.FullName -Pattern '^UUID:' | Select-Object -First 1).Line -replace 'UUID:\s*', ''
    if ($u) { "{0,-16} {1,-18} {2}" -f $lib, $_.BaseName, $u }
  }
}

if ($Uuids -gt 0) {
  Write-Host ""
  Write-Host "Fresh instance UUIDs (assign to the objects/connectors you add):"
  Write-Host "----------------------------------------------------------------"
  1..$Uuids | ForEach-Object { [guid]::NewGuid().ToString() }
}

Write-Host ""
Write-Host "Next: author YAML under `"$Dest\Models\Model\`", then com_validate.ps1."
