# Load a model, run it to a given End time HEADLESS AT FULL SPEED, and print results.
# Portable + parameterized. Use this instead of hand-rolling a sim loop in a probe.
#
# *** The RealTime trap ***  EventController.RealTime can default to TRUE, which makes a
# headless run execute at WALL-CLOCK speed (a 24h sim takes ~24h). This script forces it
# OFF and -- importantly -- RE-ASSERTS it AFTER ResetSimulation (reset can restore the
# model default). With RealTime off, a simulated day finishes in ~2s. See
# reference/gotchas.md "Headless quirks".
#
# Usage:
#   powershell -File run_sim.ps1 -Model "D:\path\Model.psfm\`$.spp"
#   powershell -File run_sim.ps1 -Model "..." -End "8:00:00" `
#       -Probe ".Models.Model.Drain.StatNumIn" -Probe ".Models.Model.F0.nLoaded"
#
# Each -Probe is a SimTalk expression (no '->' needed; it is wrapped as '->string; return to_str(<expr>)').
# Each -Assert is a boolean SimTalk expression. Any false assertion fails the run.
param(
  [Parameter(Mandatory=$true)][string]$Model,
  [string]$End = "24:00:00",
  [string]$EventController = ".Models.Model.EventController",
  [string[]]$Probe = @(),
  [string[]]$Assert = @(),
  [int]$TimeoutSec = 120,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4",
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
  Write-Host "[sim] LoadModel OK"

  # 1) force full speed + set End, 2) reset, 3) RE-ASSERT full speed (reset can revert it)
  Invoke-SimTalk "$EventController.RealTime := false; $EventController.End := str_to_time(`"$End`")" | Out-Null
  $rc.ResetSimulation($EventController)
  Invoke-SimTalk "$EventController.RealTime := false" | Out-Null
  $rt = Invoke-SimTalk "->string; return to_str($EventController.RealTime)"
  if ($rt -notmatch '^(?i:false)$') { throw "RealTime is [$rt], expected false." }

  $rc.StartSimulation($EventController)
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($rc.IsSimulationRunning() -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) { Start-Sleep -Milliseconds 200 }
  $ended = -not $rc.IsSimulationRunning()
  $simtime = Invoke-SimTalk "->string; return to_str($EventController.SimTime)"
  Write-Host ("[sim] ended={0}  wall={1}s  SimTime={2}" -f $ended, [math]::Round($sw.Elapsed.TotalSeconds,1), $simtime)
  if (-not $ended) { throw "Simulation exceeded -TimeoutSec $TimeoutSec before End." }

  foreach ($p in $Probe) {
    $p = $p.Trim()
    if ($p) { Write-Host ("  {0,-42} = {1}" -f $p, (Invoke-SimTalk "->string; return to_str($p)")) }
  }
  foreach ($a in $Assert) {
    $a = $a.Trim()
    if (-not $a) { continue }
    $actual = Invoke-SimTalk "->boolean; return ($a)"
    if ($actual -notmatch '^(?i:true)$') { throw "Assertion failed: [$a] returned [$actual]." }
    Write-Host "[assert] PASS: $a"
  }
  Write-Host "RESULT: PASS"
  $exit = 0
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"
  $exit = 1
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
exit $exit
