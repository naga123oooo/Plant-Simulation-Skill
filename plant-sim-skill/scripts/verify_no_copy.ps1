# Prove that authored business YAML does not reuse UUIDs or exact files from a
# source .psfm. This script only reads folders; it never starts Plant Simulation.
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Source,
  [string]$Seed = "",
  [string]$BusinessPath = "Models\Model"
)

$ErrorActionPreference = "Stop"
$exit = 1

function Get-Uuids([System.IO.FileInfo[]]$Files) {
  $values = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
  foreach ($file in $Files) {
    Select-String -LiteralPath $file.FullName -Pattern '^\s*UUID:\s*([0-9a-fA-F-]{36})' | ForEach-Object {
      [void]$values.Add($_.Matches[0].Groups[1].Value)
    }
  }
  return $values
}

function Get-TopUuid([string]$Path) {
  $match = Select-String -LiteralPath $Path -Pattern '^UUID:\s*([0-9a-fA-F-]{36})' | Select-Object -First 1
  if ($null -eq $match) { throw "No top-level UUID in $Path" }
  return $match.Matches[0].Groups[1].Value
}

try {
  if (-not (Test-Path -LiteralPath $Target -PathType Container)) { throw "Target model not found: $Target" }
  if (-not (Test-Path -LiteralPath $Source -PathType Container)) { throw "Source model not found: $Source" }

  $businessDir = Join-Path $Target $BusinessPath
  if (-not (Test-Path -LiteralPath $businessDir -PathType Container)) {
    throw "Target business path not found: $businessDir"
  }
  $targetFiles = @(
    Get-ChildItem -LiteralPath $businessDir -File -Filter "*.yaml" |
      Where-Object { $_.Name -notin @('$.yaml', 'EventController.yaml') }
  )
  if ($targetFiles.Count -eq 0) { throw "No authored business YAML found in $businessDir" }
  $sourceFiles = @(Get-ChildItem -LiteralPath $Source -Recurse -File -Filter "*.yaml")

  $targetUuids = Get-Uuids $targetFiles
  $sourceUuids = Get-Uuids $sourceFiles
  $overlap = @($targetUuids | Where-Object { $sourceUuids.Contains($_) })
  if ($overlap.Count -gt 0) {
    $sample = @($overlap | Select-Object -First 10) -join ", "
    $suffix = if ($overlap.Count -gt 10) { ", ..." } else { "" }
    throw "Target/source UUID overlap count=$($overlap.Count); sample: $sample$suffix"
  }

  $sourceHashes = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
  foreach ($file in $sourceFiles) {
    [void]$sourceHashes.Add((Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash)
  }
  $copiedFiles = @(
    $targetFiles | Where-Object {
      $sourceHashes.Contains((Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash)
    }
  )
  if ($copiedFiles.Count -gt 0) {
    $sample = @($copiedFiles.Name | Select-Object -First 10) -join ", "
    $suffix = if ($copiedFiles.Count -gt 10) { ", ..." } else { "" }
    throw "Exact source YAML copies count=$($copiedFiles.Count); sample: $sample$suffix"
  }

  if ($Seed -ne "") {
    if (-not (Test-Path -LiteralPath $Seed -PathType Container)) { throw "Seed model not found: $Seed" }
    $targetClassUuid = Get-TopUuid (Join-Path $Target "MaterialFlow\Source.yaml")
    $seedClassUuid = Get-TopUuid (Join-Path $Seed "MaterialFlow\Source.yaml")
    if ($targetClassUuid -cne $seedClassUuid) {
      throw "Target class library does not match the approved seed."
    }
  }

  Write-Host "[provenance] business files: $($targetFiles.Count)"
  Write-Host "[provenance] fresh business/connector UUIDs: $($targetUuids.Count)"
  Write-Host "[provenance] source UUID overlap: 0"
  Write-Host "[provenance] exact source YAML copies: 0"
  if ($Seed -ne "") { Write-Host "[provenance] class library: approved seed" }
  Write-Host "RESULT: PASS"
  $exit = 0
} catch {
  Write-Host "RESULT: FAIL"
  Write-Host "[provenance] $($_.Exception.Message)"
  $exit = 1
}
exit $exit
