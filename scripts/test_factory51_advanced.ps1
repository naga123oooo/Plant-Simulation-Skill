# Runtime baseline for the advanced mechanisms in Factory51.
#
# This is a maintainer test, not a portable skill script: it targets the repository's
# Factory51 fixture and intentionally loads only that reviewed local model. It does not
# save or modify the source model.
param(
  [string]$Model = "D:\Plant Simulation Skill\models\Factory51.psfm\`$.spp",
  [string]$EventController = ".Models.Factory51.EventController",
  [string]$End = "00:05:00",
  [int]$TimeoutSec = 120,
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

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }

  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}

  Write-Host "[factory51] loading $Model"
  $rc.LoadModel($Model)
  Write-Host "[factory51] LoadModel OK"

  Assert-SimTalk "2404 COM bridge" "version >= 24004000"
  Assert-SimTalk "two production Tracks exist" `
    'existsObject(".Models.Factory51.P1.Track") and existsObject(".Models.Factory51.P2.Track")'
  Assert-SimTalk "Marker-routed forklift pool exists" `
    'existsObject(".Models.Factory51.AGVPool") and existsObject(".Models.Factory51.M_Road") and existsObject(".Models.Factory51.M_Truck")'
  Assert-SimTalk "HBW and crane subsystem boundaries exist" `
    'existsObject(".Models.Factory51.Warehouse.WMS") and existsObject(".Models.Factory51.MultiPortalCrane") and existsObject(".Models.Factory51.StorageArea")'
  Assert-SimTalk "PickAndPlace repair importer is active" `
    '.Models.Factory51.P1.PickAndPlaceAGV.FailureActive and .Models.Factory51.P2.PickAndPlaceAGV.FailureActive'

  Invoke-SimTalk "$EventController.RealTime := false; $EventController.End := str_to_time(`"$End`")" | Out-Null
  $rc.ResetSimulation($EventController)
  Invoke-SimTalk "$EventController.RealTime := false" | Out-Null
  Assert-SimTalk "full-speed clock" "$EventController.RealTime = false"

  $rc.StartSimulation($EventController)
  $clock = [Diagnostics.Stopwatch]::StartNew()
  while ($rc.IsSimulationRunning() -and $clock.Elapsed.TotalSeconds -lt $TimeoutSec) {
    Start-Sleep -Milliseconds 200
  }
  $clock.Stop()
  if ($rc.IsSimulationRunning()) {
    try { Invoke-SimTalk "$EventController.stop" | Out-Null } catch {}
    throw "Simulation exceeded $TimeoutSec seconds before End=$End."
  }

  $simTime = Invoke-SimTalk "->string; return to_str($EventController.SimTime)"
  Write-Host ("[factory51] ended wall={0}s SimTime={1}" -f [math]::Round($clock.Elapsed.TotalSeconds, 1), $simTime)

  # Init creates four AGVs on each production Track. The class instance total and the
  # two Track contents must agree, otherwise a Track exists without its transport fleet.
  Assert-SimTalk "eight Track AGVs created" ".UserObjects.MUs.AGV.NumChildren = 8"
  Assert-SimTalk "P1 has four AGVs" ".Models.Factory51.P1.NumAGVs = 4 and .Models.Factory51.P1.Track.NumMU = 4"
  Assert-SimTalk "P2 has four AGVs" ".Models.Factory51.P2.NumAGVs = 4 and .Models.Factory51.P2.Track.NumMU = 4"

  # AGVPool owns one Forklift Transporter. Marker route sequencing and fork-joint
  # milestones are separate active-3D/focused-scenario tests; this pins fleet creation.
  Assert-SimTalk "one Marker-routed forklift created" `
    '.UserObjects.MUs.Forklift.NumChildren = 1 and .Models.Factory51.AGVPool.NumMU = 1 and .Models.Factory51.AGVPool.Cont.Name = "Forklift"'

  # TruckArrivals emits the Truck Transporter class onto SupplyRoad. Avoid an exact
  # random arrival count; require both Source output and road entry to advance.
  Assert-SimTalk "truck Source feeds SupplyRoad" `
    '.Models.Factory51.TruckArrivals.StatNumOut > 0 and .Models.Factory51.SupplyRoad.StatNumIn > 0'

  # The truck-unload method is the only modeled handoff into StoreEntry; its ExitCtrl
  # invokes the CranesAndMore StorageArea storing method. Advancing both counters proves
  # the runtime flow crosses the Marker-forklift and crane-storage boundaries.
  Assert-SimTalk "truck unloading reaches crane storage" `
    '.Models.Factory51.StoreEntry.StatNumIn > 0 and .Models.Factory51.StorageArea.StatNumIn > 0'
  Assert-SimTalk "portal crane is initialized" `
    '.Models.Factory51.MultiPortalCrane.PortalList.YDim > 0'
  Assert-SimTalk "HBW WMS initialized five rack lanes" `
    '.Models.Factory51.Warehouse.WMS.RackLanes.Dim = 5 and .Models.Factory51.Warehouse.WMS.NumFreePlaces = 440 and .Models.Factory51.Warehouse.WMS.NumOccupiedPlaces = 60'

  # Service derives from the base Worker class. Worker.NumChildren therefore includes
  # the Service subclass plus the six ordinary Worker instances; Service owns 12 repair
  # Worker instances (six in each production frame).
  Assert-SimTalk "worker and repair-service populations created" `
    '.Resources.Worker.NumChildren >= 7 and .UserObjects.Service.NumChildren = 12'

  $snapshot = Invoke-SimTalk '->string; return to_str("agv=", .UserObjects.MUs.AGV.NumChildren, "|p1Track=", .Models.Factory51.P1.Track.NumMU, "|p2Track=", .Models.Factory51.P2.Track.NumMU, "|forklift=", .UserObjects.MUs.Forklift.NumChildren, "|trucksOut=", .Models.Factory51.TruckArrivals.StatNumOut, "|roadIn=", .Models.Factory51.SupplyRoad.StatNumIn, "|storeEntryIn=", .Models.Factory51.StoreEntry.StatNumIn, "|storageIn=", .Models.Factory51.StorageArea.StatNumIn, "|storageNumMU=", .Models.Factory51.StorageArea.NumMU, "|cranePortals=", .Models.Factory51.MultiPortalCrane.PortalList.YDim, "|wmsLanes=", .Models.Factory51.Warehouse.WMS.RackLanes.Dim, "|wmsFree=", .Models.Factory51.Warehouse.WMS.NumFreePlaces, "|wmsOccupied=", .Models.Factory51.Warehouse.WMS.NumOccupiedPlaces, "|workers=", .Resources.Worker.NumChildren, "|service=", .UserObjects.Service.NumChildren, "|forkDestinationReached=", .Models.Factory51.AGVPool.Cont.DestinationWasReached)'
  if ([string]::IsNullOrWhiteSpace($snapshot)) { throw "Runtime snapshot returned empty/void." }
  Write-Host "[factory51] $snapshot"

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
