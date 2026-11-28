# Run a reviewed Plant Simulation verification plan through the existing harness.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Plan,
    [Parameter(Mandatory)][string]$Report,
    [switch]$ReviewedModel
)

$ErrorActionPreference = 'Stop'
$scripts = Join-Path $PSScriptRoot '..\plant-sim-skill\scripts'
$planPath = (Resolve-Path -LiteralPath $Plan).Path
$reportPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Report)
if (Test-Path -LiteralPath $reportPath) { throw "Report already exists: $reportPath" }
$spec = Get-Content -LiteralPath $planPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($spec.engine -ne 'plant-simulation' -or $spec.prog_id -notmatch '^Tecnomatix\.PlantSimulation\.RemoteControl\.\d+\.\d+$') {
    throw 'Use engine plant-simulation and a versioned Plant Simulation RemoteControl ProgID.'
}
if (-not $spec.model) { throw 'Specify a model folder in the plan.' }
$modelPath = $spec.model
if (-not [IO.Path]::IsPathRooted($modelPath)) {
    $modelPath = Join-Path (Split-Path -Parent $planPath) $modelPath
}
$model = (Resolve-Path -LiteralPath $modelPath).Path
$entry = Join-Path $model '$.spp'
if ([IO.Path]::GetExtension($model) -ine '.psfm' -or -not (Test-Path -LiteralPath $entry -PathType Leaf)) {
    throw 'The plan must point to a .psfm folder containing $.spp.'
}
if ($reportPath.StartsWith($model + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Save the verification report outside the model folder.'
}
if ($spec.functional -isnot [array]) {
    throw 'Provide functional as an array of typed checks. Use [] when no method was changed.'
}
$ids = @('static', 'load_version', 'simulation')
foreach ($probe in $spec.functional) {
    $hasExpected = $probe.PSObject.Properties.Name -contains 'expected'
    $hasRegex = $probe.PSObject.Properties.Name -contains 'expected_regex'
    if ($probe.id -notmatch '^[a-zA-Z0-9_-]+$' -or $probe.id -in $ids -or
        $probe.simtalk -notmatch '^\s*->\s*[a-zA-Z]+\b' -or $hasExpected -eq $hasRegex -or
        ($hasExpected -and [string]::IsNullOrWhiteSpace([string]$probe.expected)) -or
        ($hasRegex -and [string]::IsNullOrWhiteSpace([string]$probe.expected_regex))) {
        throw 'Each functional check needs a unique ID, typed SimTalk, and exactly one non-empty expected or expected_regex.'
    }
    if ($hasRegex) { [void][regex]::new([string]$probe.expected_regex) }
    $ids += $probe.id
}
if ($null -ne $spec.simulation) {
    if ($spec.simulation.end -notmatch '^(?:\d+:)?\d+:[0-5]\d:[0-5]\d$' -or
        $spec.simulation.event_controller -notmatch '^\.(?:[a-zA-Z_][a-zA-Z0-9_]*\.)*[a-zA-Z_][a-zA-Z0-9_]*$' -or
        $spec.simulation.assertions -isnot [array] -or $spec.simulation.assertions.Count -eq 0 -or
        @($spec.simulation.assertions | Where-Object { $_ -isnot [string] -or -not $_.Trim() }).Count -gt 0) {
        throw 'Simulation requires an end time, an absolute EventController path, and at least one behavior assertion.'
    }
}

function Invoke-Gate($id, $script, $parameters) {
    # The harness prints its evidence to the host stream and explicitly exits.
    $global:LASTEXITCODE = 1
    $output = (& (Join-Path $scripts $script) @parameters *>&1 | Out-String).Trim()
    $code = $LASTEXITCODE
    $status = 'fail'
    if ($code -eq 0) { $status = 'pass' }
    elseif ($output -match 'No license is available|SALT_LICENSE_SERVER|0x80070005|0x80040154|Class not registered') {
        $status = 'blocked'
    }
    [ordered]@{ id = $id; tool = $script; status = $status; exit_code = $code; output = $output }
}
function New-UnrunGate($id, $reason) {
    [ordered]@{ id = $id; status = 'not_run'; reason = $reason }
}

$checks = @()
$checks += Invoke-Gate 'static' 'validate_psfm.ps1' @{ Model = $model }
$runtime = @{
    Model = $entry
    ProgID = [string]$spec.prog_id
    TrustModel = $true
}
$reason = ''
if ($checks[0].status -ne 'pass') { $reason = 'Static validation failed.' }
elseif (-not $ReviewedModel) { $reason = 'Runtime checks require -ReviewedModel after reviewing executable content.' }
if ($reason) { $checks += New-UnrunGate 'load_version' $reason }
else {
    $checks += Invoke-Gate 'load_version' 'com_validate.ps1' ($runtime + @{
        SimTalk = '->integer; return version'
        RequireNonEmpty = $true
        ExpectedRegex = '^\d+$'
    })
    if ($checks[-1].status -ne 'pass') { $reason = 'COM load/version check did not pass.' }
}
$version = $null
if ($checks[-1].status -eq 'pass' -and $checks[-1].output -match '\[com\] SimTalk result: \[(\d+)\]') {
    $version = $Matches[1]
}
foreach ($probe in $spec.functional) {
    if ($reason) { $checks += New-UnrunGate $probe.id $reason; continue }
    $argsForProbe = $runtime + @{ SimTalk = $probe.simtalk; RequireNonEmpty = $true }
    if ($probe.PSObject.Properties.Name -contains 'expected') { $argsForProbe.Expected = [string]$probe.expected }
    else { $argsForProbe.ExpectedRegex = [string]$probe.expected_regex }
    $checks += Invoke-Gate $probe.id 'run_simtalk.ps1' $argsForProbe
    if ($checks[-1].status -ne 'pass') { $reason = "Functional check $($probe.id) did not pass." }
}
if ($null -ne $spec.simulation) {
    if ($reason) { $checks += New-UnrunGate 'simulation' $reason }
    else {
        $sim = $spec.simulation
        $reachedEnd = '{0}.SimTime >= str_to_time("{1}")' -f $sim.event_controller, $sim.end
        $checks += Invoke-Gate 'simulation' 'run_sim.ps1' ($runtime + @{
            End = $sim.end
            EventController = $sim.event_controller
            Probe = @($sim.probes | Where-Object { $_ })
            Assert = @($reachedEnd) + @($sim.assertions)
        })
    }
}

$status = 'pass'
if ($checks.status -contains 'fail') { $status = 'fail' }
elseif ($checks.status -contains 'blocked' -or $checks.status -contains 'not_run') { $status = 'blocked' }
$result = [ordered]@{
    schema_version = 1
    engine = $spec.engine
    prog_id = $spec.prog_id
    version = $version
    model = $model
    plan = $planPath
    verification_scope = 'Only the checks declared in this plan'
    status = $status
    checks = $checks
}
$result | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $reportPath -Encoding UTF8
Write-Host "RESULT: $($status.ToUpperInvariant()) - $reportPath"
switch ($status) {
    'pass' { exit 0 }
    'blocked' { exit 2 }
    default { exit 1 }
}
