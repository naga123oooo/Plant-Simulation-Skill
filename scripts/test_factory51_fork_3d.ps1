# Focused active-3D test for Factory51's Marker-routed forklift.
#
# The model is loaded into a disposable COM process and is never saved. This test
# deliberately enables the 3D kernel because suppressing 3D makes joint moves return
# zero time and therefore cannot prove the animation contract.
param(
  [string]$Model = "D:\Plant Simulation Skill\models\Factory51.psfm\`$.spp",
  [string]$EventController = ".Models.Factory51.EventController",
  [int]$TimeoutSec = 60,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"
$rc = $null
$exit = 1
$forklift = ".Models.Factory51.AGVPool.Cont"
$joint = "$forklift._3D.getObject(1)"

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

function Assert-Duration([string]$Label, [string]$Target, [double]$Expected) {
  $actualText = Invoke-SimTalk "->time; return $forklift.moveFork($Target)"
  if ([string]::IsNullOrWhiteSpace($actualText)) {
    throw "Assertion failed [$Label]: moveFork returned void/empty."
  }
  $actual = [double]::Parse($actualText, [Globalization.CultureInfo]::InvariantCulture)
  if ([math]::Abs($actual - $Expected) -gt 0.001) {
    throw "Assertion failed [$Label]: expected $Expected seconds, got $actualText."
  }
  Write-Host "[assert] PASS: $Label ($actualText s)"
}

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }

  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($false)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}

  Write-Host "[factory51-3d] loading $Model"
  $rc.LoadModel($Model)
  Invoke-SimTalk "$EventController.RealTime := false; $EventController.End := str_to_time(`"00:00:01`")" | Out-Null
  $rc.ResetSimulation($EventController)
  Invoke-SimTalk "$EventController.RealTime := false" | Out-Null
  Run-Until "00:00:01"

  Assert-SimTalk "forklift instance created by Init" "$forklift /= void"
  Assert-SimTalk "fork graphic is a prismatic joint" "$joint.JointType = `"Prismatic Joint`""
  Assert-SimTalk "fork joint velocity is 0.3 m/s" "abs($joint.JointVelocity - 0.3) < 0.000001"
  Assert-SimTalk "fork starts at joint value zero" "abs($joint.JointCurrentValue) < 0.000001"

  Assert-Duration "raise fork to 0.4 m returns distance/speed time" "0.4" (0.4 / 0.3)
  Assert-SimTalk "joint does not teleport before the clock advances" "abs($joint.JointCurrentValue) < 0.000001"
  Run-Until "00:00:03"
  Assert-SimTalk "fork reaches 0.4 m" "abs($joint.JointCurrentValue - 0.4) < 0.000001"

  Assert-Duration "raise fork from 0.4 m to 1.5 m" "1.5" ((1.5 - 0.4) / 0.3)
  Run-Until "00:00:08"
  Assert-SimTalk "fork reaches 1.5 m" "abs($joint.JointCurrentValue - 1.5) < 0.000001"

  Assert-Duration "lower fork from 1.5 m to 0.05 m" "0.05" ((1.5 - 0.05) / 0.3)
  Run-Until "00:00:14"
  Assert-SimTalk "fork reaches 0.05 m" "abs($joint.JointCurrentValue - 0.05) < 0.000001"

  $snapshot = Invoke-SimTalk "->string; return to_str(`"jointType=`", $joint.JointType, `"|velocity=`", $joint.JointVelocity, `"|final=`", $joint.JointCurrentValue)"
  if ([string]::IsNullOrWhiteSpace($snapshot)) { throw "3D joint snapshot returned empty/void." }
  Write-Host "[factory51-3d] $snapshot"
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
