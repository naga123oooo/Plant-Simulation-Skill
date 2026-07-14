# Prove that authored SimTalk is independent from a source model. This script is
# static-only: it never starts Plant Simulation and never executes source code.
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Source,
  [string]$BusinessPath = "Models\Model",
  [int]$WindowLines = 6
)

$ErrorActionPreference = "Stop"

function Get-CodeBlocks([System.IO.FileInfo[]]$Files) {
  $blocks = [System.Collections.Generic.List[object]]::new()
  foreach ($file in $Files) {
    $lines = @(Get-Content -LiteralPath $file.FullName)
    for ($i = 0; $i -lt $lines.Count; $i++) {
      $match = [regex]::Match($lines[$i], '^(?<indent> *)(?<key>Program|Value):\s*\|[+\-]?\d*\s*$')
      if (-not $match.Success) { continue }

      $baseIndent = $match.Groups['indent'].Value.Length
      $body = [System.Collections.Generic.List[string]]::new()
      for ($j = $i + 1; $j -lt $lines.Count; $j++) {
        $line = $lines[$j]
        if ($line.Trim().Length -eq 0) {
          $body.Add("")
          continue
        }
        $indent = ([regex]::Match($line, '^ *')).Value.Length
        if ($indent -le $baseIndent) { break }
        $strip = [Math]::Min($baseIndent + 1, $line.Length)
        $body.Add($line.Substring($strip))
      }

      $statements = @(
        $body |
          ForEach-Object { $_.Trim() } |
          Where-Object { $_ -ne "" -and -not $_.StartsWith("--") } |
          ForEach-Object { ([regex]::Replace($_, '\s+--.*$', '')).Trim().ToLowerInvariant() } |
          Where-Object { $_ -ne "" }
      )
      if ($statements.Count -eq 0) { continue }
      $normalized = ([regex]::Replace(($statements -join "`n"), '\s+', ''))
      $blocks.Add([pscustomobject]@{
        File = $file.FullName
        Key = $match.Groups['key'].Value
        Statements = $statements
        Normalized = $normalized
      })
    }
  }
  return $blocks
}

function Get-WindowMap([object[]]$Blocks, [int]$Size) {
  $map = @{}
  foreach ($block in $Blocks) {
    if ($block.Statements.Count -lt $Size) { continue }
    for ($i = 0; $i -le $block.Statements.Count - $Size; $i++) {
      $window = @($block.Statements[$i..($i + $Size - 1)]) -join "`n"
      $normalized = [regex]::Replace($window, '\s+', '')
      if (-not $map.ContainsKey($normalized)) { $map[$normalized] = $block.File }
    }
  }
  return $map
}

try {
  if (-not (Test-Path -LiteralPath $Target -PathType Container)) { throw "Target model not found: $Target" }
  if (-not (Test-Path -LiteralPath $Source -PathType Container)) { throw "Source model not found: $Source" }
  if ($WindowLines -lt 3) { throw "WindowLines must be at least 3" }

  $businessDir = Join-Path $Target $BusinessPath
  if (-not (Test-Path -LiteralPath $businessDir -PathType Container)) {
    throw "Target business path not found: $businessDir"
  }
  $targetFiles = @(Get-ChildItem -LiteralPath $businessDir -File -Filter "*.yaml")
  $sourceFiles = @(Get-ChildItem -LiteralPath $Source -Recurse -File -Filter "*.yaml")
  $targetBlocks = @(Get-CodeBlocks $targetFiles)
  $sourceBlocks = @(Get-CodeBlocks $sourceFiles)
  if ($targetBlocks.Count -eq 0) { throw "No authored SimTalk blocks found in $businessDir" }

  $sourceBodies = @{}
  foreach ($block in $sourceBlocks) {
    if ($block.Normalized.Length -ge 40 -and -not $sourceBodies.ContainsKey($block.Normalized)) {
      $sourceBodies[$block.Normalized] = $block.File
    }
  }
  $bodyMatches = @(
    $targetBlocks | Where-Object {
      $_.Normalized.Length -ge 40 -and $sourceBodies.ContainsKey($_.Normalized)
    }
  )
  if ($bodyMatches.Count -gt 0) {
    $sample = $bodyMatches[0]
    throw "Exact normalized SimTalk body copied: $($sample.File) matches $($sourceBodies[$sample.Normalized])"
  }

  $sourceWindows = Get-WindowMap $sourceBlocks $WindowLines
  $windowMatches = [System.Collections.Generic.List[string]]::new()
  foreach ($block in $targetBlocks) {
    if ($block.Statements.Count -lt $WindowLines) { continue }
    for ($i = 0; $i -le $block.Statements.Count - $WindowLines; $i++) {
      $window = @($block.Statements[$i..($i + $WindowLines - 1)]) -join "`n"
      $normalized = [regex]::Replace($window, '\s+', '')
      if ($sourceWindows.ContainsKey($normalized)) {
        $windowMatches.Add("$($block.File) matches $($sourceWindows[$normalized])")
      }
    }
  }
  if ($windowMatches.Count -gt 0) {
    throw "$WindowLines-line normalized SimTalk window copied: $($windowMatches[0])"
  }

  $forbidden = '(?i)\bLoadModel\b|\bloadObjectAs\b|\bwriteObject\b|\.duplicate\s*\(|\.Models\.Assembly1\b'
  $forbiddenHits = @(
    $targetBlocks | Where-Object { $_.Statements -join "`n" -match $forbidden }
  )
  if ($forbiddenHits.Count -gt 0) {
    throw "Forbidden model-loading/copying/source-reference API in $($forbiddenHits[0].File)"
  }

  Write-Host "[code-provenance] target SimTalk blocks: $($targetBlocks.Count)"
  Write-Host "[code-provenance] source SimTalk blocks: $($sourceBlocks.Count)"
  Write-Host "[code-provenance] exact normalized body overlap: 0"
  Write-Host "[code-provenance] normalized $WindowLines-line window overlap: 0"
  Write-Host "[code-provenance] model-load/copy/source-reference APIs: 0"
  Write-Host "RESULT: PASS"
  exit 0
} catch {
  Write-Host "RESULT: FAIL"
  Write-Host "[code-provenance] $($_.Exception.Message)"
  exit 1
}
