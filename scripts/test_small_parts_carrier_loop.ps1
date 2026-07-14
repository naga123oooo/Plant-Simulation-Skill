# Regression for the independently authored full-layout carrier/dual-AGV model.
# The source is read only by static layout/provenance tools; it is never loaded over COM.
param(
  [string]$Model = "D:\Plant Simulation Skill\models\SmallPartsCarrierLoopSkillTest.psfm\`$.spp",
  [string]$Source = "D:\Plant Simulation Skill\models\Small Parts Production.psfm",
  [string]$Seed = "D:\Plant Simulation Skill\plant-sim-skill\templates\empty.psfm",
  [string]$Python = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$skillScripts = Join-Path $root "plant-sim-skill\scripts"
$target = Split-Path -Parent $Model

function Resolve-Python([string]$Requested) {
  if ($Requested -and (Test-Path -LiteralPath $Requested -PathType Leaf)) { return $Requested }
  if ($env:PLANT_SIM_PYTHON -and (Test-Path -LiteralPath $env:PLANT_SIM_PYTHON -PathType Leaf)) {
    return $env:PLANT_SIM_PYTHON
  }
  $codexPython = Join-Path $env:USERPROFILE ".cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
  if (Test-Path -LiteralPath $codexPython -PathType Leaf) { return $codexPython }
  foreach ($name in @("python", "py")) {
    $command = Get-Command $name -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
  }
  throw "Python 3 not found. Pass -Python or set PLANT_SIM_PYTHON."
}

try {
  & (Join-Path $skillScripts "validate_psfm.ps1") -Model $target
  if ($LASTEXITCODE -ne 0) { throw "static psfm validation failed" }

  $pythonExe = Resolve-Python $Python
  $layoutObjects = @(
    "Source", "ParallelProc", "LoadStation", "Source_Paletts",
    "F0", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11",
    "MS1", "AS1", "AS2", "MS2", "MS3", "MS4", "AS3", "AS4", "MS5", "AS5",
    "CrossTransferToTest", "CrossTransferFromTest", "Line1", "Unload", "Line2",
    "TransferStation", "Buffer", "Drain", "Broker", "WorkerPool", "Workplace_1",
    "Workplace_2", "Workplace_3", "Workplace_4", "Workplace_5", "ShiftCalendar"
  ) -join ","
  & $pythonExe (Join-Path $root "plant-sim-skill\python\compare_layout.py") `
    $Source $target --source-frame ".Models.Assembly1" --target-frame ".Models.Model" `
    --objects $layoutObjects
  if ($LASTEXITCODE -ne 0) { throw "resolved position/curve comparison failed" }

  $analyzer = Join-Path $root "plant-sim-skill\python\analyze_model.py"
  $sourceReport = (& $pythonExe $analyzer $Source --frame ".Models.Assembly1" --format json) | ConvertFrom-Json
  $targetReport = (& $pythonExe $analyzer $target --frame ".Models.Model" --format json) | ConvertFrom-Json
  $analysisPairs = @(
    [pscustomobject]@{ Label = "source"; Report = $sourceReport },
    [pscustomobject]@{ Label = "target"; Report = $targetReport }
  )
  foreach ($entry in $analysisPairs) {
    $label = $entry.Label
    $tracks = @($entry.Report.mechanisms.track_transport)
    if ($tracks.Count -ne 2) { throw "$label analysis found $($tracks.Count) Track mechanisms, expected 2" }
    foreach ($track in $tracks) {
      if (@($track.created_mu_paths) -notcontains ".MUs.Transporter") {
        throw "$label analysis did not resolve Transporter creation for $($track.path)"
      }
    }
    Write-Host "[analysis] ${label}: 2 Tracks, both resolve .MUs.Transporter creation"
  }

  & (Join-Path $skillScripts "verify_no_copy.ps1") -Target $target -Source $Source -Seed $Seed
  if ($LASTEXITCODE -ne 0) { throw "no-copy provenance check failed" }
  & (Join-Path $skillScripts "verify_no_source_code.ps1") -Target $target -Source $Source
  if ($LASTEXITCODE -ne 0) { throw "source-code independence check failed" }

  $configuredUi = @(
    [pscustomobject]@{ File = "MachiningParametersExplorer.yaml"; Required = @('$Objects:', '$Attributes:', 'MS1', 'procTime') },
    [pscustomobject]@{ File = "AutomaticParametersExplorer.yaml"; Required = @('$Objects:', '$Attributes:', 'AS1', 'Availability') },
    [pscustomobject]@{ File = "StationResultsExplorer.yaml"; Required = @('$Objects:', '$Attributes:', 'statWorkingPortion', 'statNumOut') }
  )
  foreach ($ui in $configuredUi) {
    $uiPath = Join-Path $target ("Models\Model\" + $ui.File)
    if (-not (Test-Path -LiteralPath $uiPath -PathType Leaf)) { throw "missing configured UI object $($ui.File)" }
    $uiText = Get-Content -LiteralPath $uiPath -Raw
    foreach ($token in $ui.Required) {
      if (-not $uiText.Contains($token)) { throw "$($ui.File) is missing required binding $token" }
    }
  }
  Write-Host "[ui] 3 AttributeExplorers contain explicit object and attribute bindings"

  & (Join-Path $skillScripts "run_simtalk.ps1") -Model $Model `
    -SimTalk '->boolean; .Models.Model.MachiningParametersExplorer.openDialog; .Models.Model.AutomaticParametersExplorer.openDialog; .Models.Model.StationResultsExplorer.openDialog; return true' `
    -ExpectedRegex '^True$' -TrustModel
  if ($LASTEXITCODE -ne 0) { throw "configured AttributeExplorer dialog probe failed" }

  & (Join-Path $skillScripts "run_simtalk.ps1") -Model $Model `
    -SimTalk '->string; var initStatus:string; var stationName:string; var sampleValue:integer; initStatus := .Models.Model.InitKPITracking; stationName := .Models.Model.UpdateStationUtilization; sampleValue := .Models.Model.SampleHourlyKPI; return to_str(initStatus,"|",stationName,"|",sampleValue)' `
    -RequireNonEmpty -ExpectedRegex '^OK:.*bottleneck=[A-Z0-9,]+\|[A-Z0-9,]+\|-?[0-9]+$' -TrustModel
  if ($LASTEXITCODE -ne 0) { throw "KPI methods functional probe failed" }

  $probes = @(
    ".Models.Model.Source_Paletts.StatNumOut",
    ".Models.Model.LoadedCount",
    ".Models.Model.MS1Count",
    ".Models.Model.MS4Count",
    ".Models.Model.UnloadedCount",
    ".Models.Model.ReturnCount",
    ".Models.Model.AGVToTripCount",
    ".Models.Model.AGVFromTripCount",
    ".Models.Model.CrossTransferToTest.MU(1).InternalClassName",
    ".Models.Model.CrossTransferFromTest.MU(1).InternalClassName",
    ".Models.Model.Drain.StatNumIn",
    ".Models.Model.HourlyOutput.ydim",
    ".Models.Model.DailyOutput.ydim",
    ".Models.Model.DailyOutput[2,1]",
    ".Models.Model.DailyOutput[2,2]",
    ".Models.Model.HourlyOutput[2,32]",
    ".Models.Model.HourlyOutput[2,33]",
    ".Models.Model.StationUtilization[2,1]",
    ".Models.Model.BottleneckStation",
    ".Models.Model.SystemSummary[2,3]",
    ".Models.Model.SystemSummary[2,4]",
    ".Models.Model.SystemSummary[2,5]",
    ".Models.Model.SystemSummary[2,6]",
    ".Models.Model.ModelSignature"
  )
  $assertions = @(
    '.Models.Model.Source_Paletts.Path.Name = "Container"',
    ".Models.Model.Source_Paletts.Number = 4",
    ".Models.Model.Source_Paletts.StatNumOut = 4",
    ".Models.Model.F0.NumPred = 2",
    ".Models.Model.F11.succ(1) = .Models.Model.F0",
    ".Models.Model.F7.succ(1) = .Models.Model.F8",
    ".Models.Model.F7.succ(2) = .Models.Model.CrossTransferToTest",
    ".Models.Model.CrossTransferToTest.succ(1) = .Models.Model.F9",
    ".Models.Model.F10.succ(1) = .Models.Model.CrossTransferFromTest",
    ".Models.Model.CrossTransferFromTest.succ(1) = .Models.Model.AS5",
    '.Models.Model.ModelSignature /= ""',
    ".Models.Model.CrossTransferToTest.NumMU = 1",
    ".Models.Model.CrossTransferFromTest.NumMU = 1",
    '.Models.Model.CrossTransferToTest.MU(1).InternalClassName = "Vehicle"',
    '.Models.Model.CrossTransferFromTest.MU(1).InternalClassName = "Vehicle"',
    ".Models.Model.LoadedCount > 0",
    ".Models.Model.MS1Count > 0",
    ".Models.Model.MS4Count > 0",
    ".Models.Model.UnloadedCount > 0",
    ".Models.Model.AGVToTripCount > 0",
    ".Models.Model.AGVFromTripCount > 0",
    ".Models.Model.Drain.StatNumIn <= .Models.Model.UnloadedCount",
    ".Models.Model.UnloadedCount - .Models.Model.Drain.StatNumIn <= 1",
    ".Models.Model.ReturnCount > .Models.Model.Source_Paletts.StatNumOut",
    ".Models.Model.LoadedCount >= .Models.Model.MS1Count",
    ".Models.Model.MS1Count >= .Models.Model.MS4Count",
    ".Models.Model.MS4Count >= .Models.Model.UnloadedCount",
    ".Models.Model.HourlyOutput.ydim = 48",
    ".Models.Model.DailyOutput.ydim = 2",
    ".Models.Model.DailyOutput[2,1] > 0",
    ".Models.Model.DailyOutput[2,2] > 0",
    ".Models.Model.DailyOutput[4,1] = 8.0",
    ".Models.Model.DailyOutput[4,2] = 8.0",
    ".Models.Model.HourlyOutput[2,32] > 0",
    ".Models.Model.HourlyOutput[2,33] = 0",
    ".Models.Model.DailyOutput[3,2] = .Models.Model.Drain.StatNumIn",
    ".Models.Model.StationUtilization.ydim = 10",
    ".Models.Model.StationUtilization[2,1] > 0",
    '.Models.Model.BottleneckStation /= ""',
    ".Models.Model.SystemSummary.ydim = 6",
    ".Models.Model.SystemSummary[2,3] = to_str(.Models.Model.Drain.StatNumIn)",
    '.Models.Model.SystemSummary[2,4] /= ""',
    '.Models.Model.SystemSummary[2,6] = .Models.Model.BottleneckStation',
    ".Models.Model.MS1.ShiftcalendarObject = .Models.Model.ShiftCalendar",
    ".Models.Model.HourlyOutputChart.DataTable = .Models.Model.HourlyOutput",
    ".Models.Model.HourlyOutputChart.UseInputChannels = false",
    ".Models.Model.DailyOutputChart.DataTable = .Models.Model.DailyOutput",
    ".Models.Model.DailyOutputChart.UseInputChannels = false",
    ".Models.Model.StationUtilizationChart.DataTable = .Models.Model.StationUtilization",
    ".Models.Model.StationUtilizationChart.UseInputChannels = false",
    '.Models.Model.TotalOutputDisplay.Path = "Drain.statDeleted"',
    '.Models.Model.BottleneckDisplay.Path = "BottleneckStation"',
    ".Models.Model.Drain.statDeleted = .Models.Model.Drain.StatNumIn"
  )

  & (Join-Path $skillScripts "run_sim.ps1") -Model $Model -End "48:00:01" `
    -Probe $probes -Assert $assertions -TrustModel
  if ($LASTEXITCODE -ne 0) { throw "carrier-loop COM regression failed" }

  Write-Host "RESULT: PASS - layout/logic, dual Track AGVs, 8 h shifts, populated KPI tables, bound charts/explorers/displays, and code independence"
  exit 0
} catch {
  Write-Host "RESULT: FAIL - $($_.Exception.Message)"
  exit 1
}
