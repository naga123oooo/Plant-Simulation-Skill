# Focused WMS interface test for Factory51's HBW3D subsystem.
#
# This pins the public getStock/placeIntoStock contracts without waiting for the
# complete physical rack-server cycle. All probe objects and reservations exist only
# in the disposable COM process; the source model is never saved.
param(
  [string]$Model = "D:\Plant Simulation Skill\models\Factory51.psfm\`$.spp",
  [string]$EventController = ".Models.Factory51.EventController",
  [int]$TimeoutSec = 60,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"
$rc = $null
$exit = 1
$wms = ".Models.Factory51.Warehouse.WMS"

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

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }

  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}

  Write-Host "[factory51-hbw] loading $Model"
  $rc.LoadModel($Model)
  Invoke-SimTalk "$EventController.RealTime := false; $EventController.End := str_to_time(`"00:00:01`")" | Out-Null
  $rc.ResetSimulation($EventController)
  Invoke-SimTalk "$EventController.RealTime := false" | Out-Null
  Run-Until "00:00:01"

  Assert-SimTalk "WMS initialized five rack lanes" "$wms.RackLanes.Dim = 5"
  Assert-SimTalk "WMS initialized 500 storage places" "$wms.NumFreePlaces + $wms.NumOccupiedPlaces = 500"

  $stockProbe = @'
->string
if existsObject(".Models.Factory51.HBWStockProbe") then
  .Models.Factory51.HBWStockProbe.deleteObject
end
var stockTable: object := .ApplicationObjects.HBW3D.BasicObjects.TableFile.derive(.Models.Factory51, "HBWStockProbe")
.Models.Factory51.Warehouse.WMS.getStock(stockTable)
return to_str(stockTable.XDim, "|", stockTable.YDim, "|", stockTable[1,0], "|", stockTable[2,0])
'@
  $stockResult = Invoke-SimTalk $stockProbe
  if ($stockResult -notmatch '^\d+\|\d+\|Product\|Available$') {
    throw "getStock did not create the expected two-column inventory snapshot; got [$stockResult]."
  }
  Write-Host "[assert] PASS: getStock creates Product/Available snapshot ($stockResult)"

  $beforeFree = [int](Invoke-SimTalk "->integer; return $wms.NumFreePlaces")
  $beforeOccupied = [int](Invoke-SimTalk "->integer; return $wms.NumOccupiedPlaces")

  $reservationProbe = @'
->boolean
if existsObject(".Models.Factory51.HBWProbeStation") then
  .Models.Factory51.HBWProbeStation.deleteObject
end
var probeStation: object := .MaterialFlow.Station.derive(.Models.Factory51, "HBWProbeStation")
var probePallet: object := .UserObjects.MUs.PalletSmall.create(probeStation)
probePallet.setName("HBWProbePallet")
return .Models.Factory51.Warehouse.WMS.placeIntoStock(probePallet, "SkillProbe", 7)
'@
  $reserved = Invoke-SimTalk $reservationProbe
  if ($reserved -notmatch '^(?i:true)$') { throw "placeIntoStock returned [$reserved] instead of true." }
  Write-Host "[assert] PASS: placeIntoStock reserves a free rack box"

  Assert-SimTalk "reservation decrements free-place count" "$wms.NumFreePlaces = $($beforeFree - 1)"
  Assert-SimTalk "reservation increments occupied-place count" "$wms.NumOccupiedPlaces = $($beforeOccupied + 1)"
  Assert-SimTalk "pallet receives a rack destination" ".Models.Factory51.HBWProbeStation.Cont.Destination /= void"
  Assert-SimTalk "pallet routing is set for explicit HBW destination" "not .Models.Factory51.HBWProbeStation.Cont.AutomaticRouting"
  Assert-SimTalk "product metadata is attached to pallet" `
    '.Models.Factory51.HBWProbeStation.Cont.HBW_ProductName = "SkillProbe" and .Models.Factory51.HBWProbeStation.Cont.HBW_ProductQuantity = 7'

  $destination = Invoke-SimTalk '->string; return to_str(.Models.Factory51.HBWProbeStation.Cont.Destination)'
  if ([string]::IsNullOrWhiteSpace($destination)) { throw "Reserved pallet destination returned void/empty." }
  Write-Host "[factory51-hbw] free=$beforeFree->$((Invoke-SimTalk "->integer; return $wms.NumFreePlaces"))|occupied=$beforeOccupied->$((Invoke-SimTalk "->integer; return $wms.NumOccupiedPlaces"))|destination=$destination"

  Invoke-SimTalk 'if existsObject(".Models.Factory51.HBWStockProbe") then .Models.Factory51.HBWStockProbe.deleteObject end; if existsObject(".Models.Factory51.HBWProbeStation") then .Models.Factory51.HBWProbeStation.deleteObject end' | Out-Null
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
