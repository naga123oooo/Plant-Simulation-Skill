# Focused failure/repair test for Factory51's PickAndPlace + Worker service graph.
#
# It disables the selected object's stochastic profile only in memory, triggers one
# deterministic failure, and proves that a Service worker is assigned for repair.
# The source model is never saved.
param(
  [string]$Model = "D:\Plant Simulation Skill\models\Factory51.psfm\`$.spp",
  [string]$EventController = ".Models.Factory51.EventController",
  [string]$Robot = ".Models.Factory51.P1.PickAndPlaceAGV",
  [int]$TimeoutSec = 60,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"
$rc = $null
$exit = 1

function Invoke-SimTalk([string]$Code) {
  $value = $rc.ExecuteSimTalk($Code)
  if ($null -eq $value) { return "" }
  return "" + $value
}

function Assert-SimTalk([string]$Label, [string]$Expression) {
  $actual = Invoke-SimTalk "->boolean; return ($Expression)"
  if ($actual -notmatch '^(?i:true)$') {
    throw "Assertion failed [$Label]: [$Expression] returned [$actual]."
  }
  Write-Host "[assert] PASS: $Label"
}

function Run-Until([string]$End) {
  Invoke-SimTalk "$EventController.End := str_to_time(`"$End`"); $EventController.RealTime := false" | Out-Null
  $rc.StartSimulation($EventController)
  $clock = [Diagnostics.Stopwatch]::StartNew()
  while ($rc.IsSimulationRunning() -and $clock.Elapsed.TotalSeconds -lt $TimeoutSec) {
    Start-Sleep -Milliseconds 100
  }
  if ($rc.IsSimulationRunning()) {
    try { Invoke-SimTalk "$EventController.stop" | Out-Null } catch {}
    throw "Simulation exceeded $TimeoutSec seconds before End=$End."
  }
}

$repairCountProbe = @'
->integer
var repairCount: integer
for var workerNo := 1 to .UserObjects.Service.NumChildren
  repairCount += .UserObjects.Service.childNo(workerNo).StatServicesRepairingCount
next
return repairCount
'@

$travelDistanceProbe = @'
->real
var traveledDistance: real
for var workerNo := 1 to .UserObjects.Service.NumChildren
  traveledDistance += .UserObjects.Service.childNo(workerNo).StatTraveledDistance
next
return traveledDistance
'@

$enRouteCountProbe = @'
->integer
var enRouteCount: integer
for var workerNo := 1 to .UserObjects.Service.NumChildren
  enRouteCount += .UserObjects.Service.childNo(workerNo).StatServicesEnRouteToJobCount
next
return enRouteCount
'@

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }

  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}

  Write-Host "[factory51-repair] loading $Model"
  $rc.LoadModel($Model)
  Invoke-SimTalk "$EventController.RealTime := false; $EventController.End := str_to_time(`"00:00:01`")" | Out-Null
  $rc.ResetSimulation($EventController)
  Invoke-SimTalk "$EventController.RealTime := false" | Out-Null
  Run-Until "00:00:01"

  Assert-SimTalk "selected PickAndPlace exists" "$Robot /= void"
  Assert-SimTalk "failure importer requests one Repair service" `
    "$Robot.failImp.Active and $Robot.failImp.BrokerPath = .Models.Factory51.P1.Broker"
  Assert-SimTalk "twelve Service workers exist across P1 and P2" ".UserObjects.Service.NumChildren = 12"
  Assert-SimTalk "P1 repair workers use saved-3D free movement" `
    '.Models.Factory51.P1.ServiceTeam.WorkersTravelMode = "Move freely within area"'

  # Isolate the deterministic test from the model's stochastic Failure profile.
  Invoke-SimTalk "$Robot.Failures.Failure.Active := false" | Out-Null
  Assert-SimTalk "stochastic profile disabled for focused test" "not $Robot.Failures.Failure.Active"

  Invoke-SimTalk "$Robot.startFailure(60)" | Out-Null
  Assert-SimTalk "startFailure enters failed state" "$Robot.Failed"
  # The Service worker travels from ServiceTeam to the PickAndPlace workplace. Give
  # that physical travel enough simulated time before inspecting repair statistics.
  Run-Until "00:00:30"

  $repairCount = Invoke-SimTalk $repairCountProbe
  if ($repairCount -notmatch '^\d+$' -or [int]$repairCount -lt 1) {
    throw "No Service worker recorded a repair after deterministic PickAndPlace failure; count=[$repairCount]."
  }
  Write-Host "[assert] PASS: Repair service was brokered (count=$repairCount)"

  $travelDistance = Invoke-SimTalk $travelDistanceProbe
  $enRouteCount = Invoke-SimTalk $enRouteCountProbe
  if ($travelDistance -notmatch '^\d+(?:\.\d+)?$' -or [double]$travelDistance -le 0) {
    throw "Free-moving Service workers recorded no traveled distance; distance=[$travelDistance]."
  }
  if ($enRouteCount -notmatch '^\d+$' -or [int]$enRouteCount -lt 1) {
    throw "Free-moving Service workers recorded no en-route jobs; count=[$enRouteCount]."
  }
  Write-Host "[assert] PASS: Saved-3D free movement recorded distance=$travelDistance enRoute=$enRouteCount"

  Invoke-SimTalk "$Robot.endFailure" | Out-Null
  Assert-SimTalk "endFailure clears failed state" "not $Robot.Failed"
  Run-Until "00:00:31"
  Assert-SimTalk "all P1 repair workers return idle" ".Models.Factory51.P1.ServiceTeam.NumMU = 6"

  $failedAfter = Invoke-SimTalk "->boolean; return $Robot.Failed"
  Write-Host "[factory51-repair] failed=$failedAfter|repairCount=$repairCount|freeDistance=$travelDistance|enRoute=$enRouteCount|serviceTeamIdle=$((Invoke-SimTalk '->integer; return .Models.Factory51.P1.ServiceTeam.NumMU'))"
  Write-Host "RESULT: PASS"
  $exit = 0
} catch {
  Write-Host "RESULT: FAIL - $($_.Exception.Message)"
  $exit = 1
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}

exit $exit
