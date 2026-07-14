# End-to-end proof for a from-scratch .psfm model: it loads, the source reaches the
# drain through the wiring graph, and a simulated day produces real throughput.
# Portable — point it at any model built with scaffold_model.ps1 + authored YAML.
#
# Usage:
#   powershell -File test_vibe_e2e.ps1 -Model "D:\work\MyLine.psfm\`$.spp" -Source Source -Drain Drain
#   powershell -File test_vibe_e2e.ps1 -Model "..." -Frame ".Models.Model" -Source Source_Parts -Drain Drain -MinThroughput 50
param(
  [Parameter(Mandatory = $true)][string]$Model,
  [string]$Frame   = ".Models.Model",
  [string]$Source  = "Source",
  [string]$Drain   = "Drain",
  [int]$MinThroughput = 1,
  [string]$EndTime = "24:00:00",
  [int]$TimeoutSec = 120,
  [string]$ProgID  = "Tecnomatix.PlantSimulation.RemoteControl.24.4",
  [switch]$TrustModel
)

$ErrorActionPreference = "Stop"

$rc = $null
$exit = 1
function Invoke-SimTalk([string]$Code) {
  $value = $rc.ExecuteSimTalk($Code)
  if ($null -eq $value) { return "" }
  return "" + $value
}

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true); $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  if ($TrustModel) { try { $rc.SetTrustModels($true) } catch {} }
  $rc.LoadModel($Model)

  # 1) Topology: breadth-first traversal follows ALL successors, not only succ(1).
  $queue = New-Object 'System.Collections.Generic.Queue[string]'
  $visited = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
  $names = New-Object 'System.Collections.Generic.List[string]'
  $queue.Enqueue("$Frame.$Source")
  $reachOK = $false
  while ($queue.Count -gt 0 -and $visited.Count -lt 500) {
    $objPath = $queue.Dequeue()
    if (-not $visited.Add($objPath)) { continue }
    $name = Invoke-SimTalk "->string; return $objPath.Name"
    $names.Add($name)
    if ($name -ceq $Drain) { $reachOK = $true; break }
    $numSucc = [int](Invoke-SimTalk "->integer; return $objPath.NumSucc")
    for ($i = 1; $i -le $numSucc; $i++) {
      $succPath = Invoke-SimTalk "->string; return to_str($objPath.succ($i))"
      if ([string]::IsNullOrWhiteSpace($succPath)) { throw "Empty successor path at $objPath.succ($i)." }
      $queue.Enqueue($succPath)
    }
  }
  $reach = $names -join ">"

  # 2) Run for the requested simulated duration.
  $ec = "$Frame.EventController"
  Invoke-SimTalk "$ec.RealTime := false; $ec.End := str_to_time(`"$EndTime`")" | Out-Null
  $rc.ResetSimulation($ec)
  Invoke-SimTalk "$ec.RealTime := false" | Out-Null
  $rt = Invoke-SimTalk "->string; return to_str($ec.RealTime)"
  if ($rt -notmatch '^(?i:false)$') { throw "RealTime is [$rt], expected false." }
  $rc.StartSimulation($ec)
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($rc.IsSimulationRunning() -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) { Start-Sleep -Milliseconds 200 }
  $ended = -not $rc.IsSimulationRunning()

  # 3) Throughput at the drain.
  $thru = [int](Invoke-SimTalk "->integer; return $Frame.$Drain.StatNumIn")

  $ok = $reachOK -and $ended -and ($thru -ge $MinThroughput)

  Write-Host "path       : $reach"
  Write-Host "reaches    : $Drain -> $reachOK"
  Write-Host "ended      : $ended"
  Write-Host "throughput : $Drain.StatNumIn = $thru (min $MinThroughput)"
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - model wired source->drain and produced $thru units by $EndTime"; $exit = 0 }
  else     { Write-Host "RESULT: FAIL - reach=$reachOK ended=$ended thru=$thru"; $exit = 1 }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"; $exit = 1
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
exit $exit
