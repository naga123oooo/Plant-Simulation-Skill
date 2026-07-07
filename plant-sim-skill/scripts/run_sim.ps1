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
param(
  [Parameter(Mandatory=$true)][string]$Model,
  [string]$End = "24:00:00",
  [string]$EventController = ".Models.Model.EventController",
  [string[]]$Probe = @(),
  [int]$TimeoutSec = 120,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)
$ErrorActionPreference = "Stop"
$rc = $null
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true); $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}
  $rc.LoadModel($Model)
  Write-Host "[sim] LoadModel OK"

  # 1) force full speed + set End, 2) reset, 3) RE-ASSERT full speed (reset can revert it)
  ST "$EventController.RealTime := false; $EventController.End := str_to_time(`"$End`")" | Out-Null
  $rc.ResetSimulation($EventController)
  ST "$EventController.RealTime := false" | Out-Null
  $rt = ST "->string; return to_str($EventController.RealTime)"
  if ($rt -ne "false") { Write-Host "[sim] WARNING: RealTime is '$rt' (expected false) - run may crawl" }

  $rc.StartSimulation($EventController)
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($rc.IsSimulationRunning() -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) { Start-Sleep -Milliseconds 200 }
  $ended = -not $rc.IsSimulationRunning()
  $simtime = ST "->string; return to_str($EventController.SimTime)"
  Write-Host ("[sim] ended={0}  wall={1}s  SimTime={2}" -f $ended, [math]::Round($sw.Elapsed.TotalSeconds,1), $simtime)
  if (-not $ended) { Write-Host "[sim] NOTE: hit -TimeoutSec $TimeoutSec before End; raise it or check RealTime above" }

  # split on commas so a comma-joined array (e.g. passed through a nested `powershell -File`)
  # still shows one result per probe. Keep each -Probe a single expression (no top-level commas).
  $probes = @(); foreach ($p in $Probe) { $probes += ($p -split ',') }
  foreach ($p in $probes) { $p = $p.Trim(); if ($p) { Write-Host ("  {0,-42} = {1}" -f $p, (ST "->string; return to_str($p)")) } }
  if ($ended) { Write-Host "RESULT: PASS" } else { Write-Host "RESULT: INCOMPLETE" }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
