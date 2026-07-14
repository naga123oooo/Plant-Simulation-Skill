# Static structural validation for a Plant Simulation .psfm folder model.
# This catches deterministic YAML-graph mistakes before the slower COM load.
# It does NOT replace com_validate.ps1 or functional ExecuteSimTalk assertions.
param(
  [Parameter(Mandatory = $true)][string]$Model,
  [switch]$Strict
)

$ErrorActionPreference = "Stop"

function Get-Scalar([string]$Text, [string]$Key) {
  $escaped = [regex]::Escape($Key)
  $match = [regex]::Match($Text, "(?m)^${escaped}:\s*(.*?)\s*$")
  if ($match.Success) { return $match.Groups[1].Value }
  return $null
}

function Get-Block([string]$Text, [string]$Key) {
  $escaped = [regex]::Escape($Key)
  $match = [regex]::Match($Text, "(?ms)^${escaped}:.*?\r?\n(?<body>.*?)(?=^[A-Za-z`$][A-Za-z0-9_`$]*:|\z)")
  if ($match.Success) { return $match.Groups["body"].Value }
  return $null
}

function Add-Issue([System.Collections.Generic.List[string]]$List, [string]$Path, [string]$Message) {
  $List.Add("${Path}: $Message")
}

$errors = New-Object 'System.Collections.Generic.List[string]'
$warnings = New-Object 'System.Collections.Generic.List[string]'

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model path not found: $Model" }
  $resolved = (Resolve-Path -LiteralPath $Model).Path
  $root = if (Test-Path -LiteralPath $resolved -PathType Leaf) { Split-Path -Parent $resolved } else { $resolved }
  if (-not $root.ToLowerInvariant().EndsWith('.psfm')) {
    Add-Issue $warnings $root "folder name does not end in .psfm"
  }

  $records = New-Object 'System.Collections.Generic.List[object]'
  $yamlFiles = Get-ChildItem -LiteralPath $root -Recurse -File -Filter '*.yaml'
  $frameAxes = @{}
  foreach ($frameFile in ($yamlFiles | Where-Object { $_.Name -eq '$.yaml' })) {
    $frameText = Get-Content -Raw -Encoding UTF8 -LiteralPath $frameFile.FullName
    $axes = Get-Scalar $frameText 'AxesOrigin'
    $axesMatch = if ($axes) { [regex]::Match($axes, '^\[\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)') } else { $null }
    if ($axesMatch -and $axesMatch.Success) {
      $frameAxes[$frameFile.DirectoryName] = [pscustomobject]@{
        X = [double]::Parse($axesMatch.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
        Y = [double]::Parse($axesMatch.Groups[2].Value, [Globalization.CultureInfo]::InvariantCulture)
      }
    }
  }
  foreach ($file in $yamlFiles) {
    $text = Get-Content -Raw -Encoding UTF8 -LiteralPath $file.FullName
    $rel = $file.FullName.Substring($root.Length).TrimStart('\')
    $type = Get-Scalar $text 'InternalClassType'
    $uuid = Get-Scalar $text 'UUID'
    $origin = Get-Scalar $text 'Origin'
    $name = Get-Scalar $text 'Name'
    $sequence = Get-Scalar $text '$SequenceNumber'
    $predBlock = Get-Block $text '$Predecessors'
    $succBlock = Get-Block $text '$Successors'

    $preds = New-Object 'System.Collections.Generic.List[string]'
    if ($null -ne $predBlock) {
      [regex]::Matches($predBlock, '(?i)\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b') |
        ForEach-Object { $preds.Add($_.Value.ToLowerInvariant()) }
    }

    $successors = New-Object 'System.Collections.Generic.List[object]'
    if ($null -ne $succBlock) {
      $targets = @([regex]::Matches($succBlock, '(?im)^\s+\$Succ:\s*([0-9a-f-]{36})(?:\s+#.*)?\s*$'))
      $connectorIds = @([regex]::Matches($succBlock, '(?im)^\s+UUID:\s*([0-9a-f-]{36})(?:\s+#.*)?\s*$'))
      if ($targets.Count -ne $connectorIds.Count) {
        Add-Issue $errors $rel "`$Successors has $($targets.Count) target(s) but $($connectorIds.Count) connector UUID(s)"
      }
      $pairCount = [math]::Min($targets.Count, $connectorIds.Count)
      for ($i = 0; $i -lt $pairCount; $i++) {
        $successors.Add([pscustomobject]@{
          Target = $targets[$i].Groups[1].Value.ToLowerInvariant()
          Connector = $connectorIds[$i].Groups[1].Value.ToLowerInvariant()
        })
      }
    }

    if ($text -cmatch '__[A-Z0-9][A-Z0-9_]*__') {
      Add-Issue $errors $rel "contains unresolved __PLACEHOLDER__ token(s)"
    }
    if ($type -and -not $uuid) {
      Add-Issue $errors $rel "object declares InternalClassType but has no UUID"
    }
    if ($uuid -and $uuid -notmatch '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') {
      Add-Issue $errors $rel "UUID is not a GUID: $uuid"
    }
    if ($type -eq 'DataTable' -and $text -notmatch '(?m)^\$Data:') {
      Add-Issue $errors $rel "DataTable has no top-level `$Data: key"
    }

    $lines = $text -split "`r?`n"
    for ($lineNo = 0; $lineNo -lt $lines.Count; $lineNo++) {
      if ($lines[$lineNo] -match '^(Program|PythonCode):\s*\|') {
        $blockKind = $matches[1]
        for ($bodyNo = $lineNo + 1; $bodyNo -lt $lines.Count; $bodyNo++) {
          $bodyLine = $lines[$bodyNo]
          if ($bodyLine -match '^[A-Za-z`$][A-Za-z0-9_`$]*:') { break }
          if ($bodyLine -ne '' -and $bodyLine -notmatch '^\s') {
            Add-Issue $errors $rel "$blockKind block has an unindented body line at $($bodyNo + 1)"
            break
          }
        }
      }
    }

    $coord = Get-Scalar $text 'Coordinate3D'
    if ($coord -and $rel -match '(^|\\)Models\\') {
      $cm = [regex]::Match($coord, '^\[\s*(-?[0-9.]+)\s*,\s*(-?[0-9.]+)')
      if ($cm.Success) {
        $x = [double]::Parse($cm.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
        $y = [double]::Parse($cm.Groups[2].Value, [Globalization.CultureInfo]::InvariantCulture)
        $axes = $frameAxes[$file.DirectoryName]
        $centeredAxes = $null -ne $axes -and ($axes.X -ne 0 -or $axes.Y -ne 0)
        if (($x -lt 0 -or $y -gt 0) -and -not $centeredAxes) {
          Add-Issue $warnings $rel "Coordinate3D [$x,$y,...] is outside the recommended +X/-Y quadrant for a zero-AxesOrigin frame"
        }
      }
    }

    $records.Add([pscustomobject]@{
      File = $file.FullName
      Rel = $rel
      Parent = Split-Path -Parent $file.FullName
      IsContainer = ($file.Name -eq '$.yaml')
      Type = $type
      Name = $name
      UUID = if ($uuid) { $uuid.ToLowerInvariant() } else { $null }
      Origin = if ($origin) { $origin.ToLowerInvariant() } else { $null }
      Sequence = $sequence
      Predecessors = $preds
      Successors = $successors
    })
  }

  $uuidIndex = @{}
  foreach ($record in $records) {
    if (-not $record.UUID) { continue }
    if ($uuidIndex.ContainsKey($record.UUID)) {
      Add-Issue $errors $record.Rel "duplicate UUID also used by $($uuidIndex[$record.UUID].Rel)"
    } else {
      $uuidIndex[$record.UUID] = $record
    }
  }

  foreach ($record in $records) {
    if ($record.Origin -and -not $uuidIndex.ContainsKey($record.Origin)) {
      Add-Issue $errors $record.Rel "Origin does not resolve inside this model: $($record.Origin)"
    }
  }

  $connectorIndex = @{}
  foreach ($record in $records) {
    foreach ($successor in $record.Successors) {
      if ($connectorIndex.ContainsKey($successor.Connector)) {
        Add-Issue $errors $record.Rel "connector UUID $($successor.Connector) is also emitted by $($connectorIndex[$successor.Connector].Source.Rel)"
      } else {
        $connectorIndex[$successor.Connector] = [pscustomobject]@{ Source = $record; Target = $successor.Target }
      }
      if (-not $uuidIndex.ContainsKey($successor.Target)) {
        Add-Issue $errors $record.Rel "successor target UUID does not resolve: $($successor.Target)"
      } else {
        $target = $uuidIndex[$successor.Target]
        if (-not $target.Predecessors.Contains($successor.Connector)) {
          Add-Issue $errors $record.Rel "connector $($successor.Connector) is missing from target $($target.Rel) `$Predecessors"
        }
      }
    }
  }

  foreach ($record in $records) {
    foreach ($pred in $record.Predecessors) {
      if (-not $connectorIndex.ContainsKey($pred)) {
        Add-Issue $errors $record.Rel "predecessor connector does not resolve from any `$Successors block: $pred"
      } elseif ($connectorIndex[$pred].Target -cne $record.UUID) {
        Add-Issue $errors $record.Rel "predecessor connector $pred targets a different object UUID"
      }
    }
  }

  $sequenceGroups = $records | Where-Object { -not $_.IsContainer -and $_.Sequence -and $_.Sequence -notmatch '^-' } | Group-Object Parent, Sequence
  foreach ($group in $sequenceGroups | Where-Object Count -gt 1) {
    $paths = ($group.Group | ForEach-Object Rel) -join ', '
    Add-Issue $warnings $paths "duplicate top-level `$SequenceNumber $($group.Group[0].Sequence) in one folder"
  }

  $nameGroups = $records | Where-Object { -not $_.IsContainer -and $_.Name } | Group-Object Parent, Name
  foreach ($group in $nameGroups | Where-Object Count -gt 1) {
    $paths = ($group.Group | ForEach-Object Rel) -join ', '
    Add-Issue $warnings $paths "duplicate object Name '$($group.Group[0].Name)' in one folder"
  }

  foreach ($warning in $warnings) { Write-Host "[WARN]  $warning" }
  foreach ($issue in $errors) { Write-Host "[ERROR] $issue" }
  Write-Host "[check] files=$($yamlFiles.Count) objects=$($uuidIndex.Count) connectors=$($connectorIndex.Count) warnings=$($warnings.Count) errors=$($errors.Count)"

  if ($errors.Count -gt 0 -or ($Strict -and $warnings.Count -gt 0)) {
    Write-Host "RESULT: FAIL"
    exit 1
  }
  Write-Host "RESULT: PASS"
  exit 0
} catch {
  Write-Host "RESULT: FAIL"
  Write-Host "[check] ERROR: $($_.Exception.Message)"
  exit 1
}
