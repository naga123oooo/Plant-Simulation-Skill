# Static regression for the engineering model contract. This does not start Plant
# Simulation because it validates pre-authoring requirements, references, and KPI
# bindings rather than .psfm or SimTalk behavior.
param(
  [string]$PythonExe = ""
)

$ErrorActionPreference = "Stop"
$skillRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$validator = Join-Path $skillRoot "python\validate_model_contract.py"
$validContract = Join-Path $skillRoot "templates\model-contract.example.json"
$schema = Join-Path $skillRoot "templates\model-contract.schema.json"
$tempContract = Join-Path ([IO.Path]::GetTempPath()) ("invalid-model-contract-" + [guid]::NewGuid().ToString() + ".json")

function Resolve-PythonCommand {
  if ($PythonExe) {
    if (-not (Test-Path -LiteralPath $PythonExe)) { throw "Python executable not found: $PythonExe" }
    return [pscustomobject]@{ Exe = $PythonExe; Prefix = @() }
  }
  if ($env:PLANT_SIM_SKILL_PYTHON) {
    if (-not (Test-Path -LiteralPath $env:PLANT_SIM_SKILL_PYTHON)) {
      throw "PLANT_SIM_SKILL_PYTHON does not exist: $env:PLANT_SIM_SKILL_PYTHON"
    }
    return [pscustomobject]@{ Exe = $env:PLANT_SIM_SKILL_PYTHON; Prefix = @() }
  }
  $python = Get-Command python -ErrorAction SilentlyContinue
  if ($python) { return [pscustomobject]@{ Exe = $python.Source; Prefix = @() } }
  $python3 = Get-Command python3 -ErrorAction SilentlyContinue
  if ($python3) { return [pscustomobject]@{ Exe = $python3.Source; Prefix = @() } }
  $py = Get-Command py -ErrorAction SilentlyContinue
  if ($py) { return [pscustomobject]@{ Exe = $py.Source; Prefix = @("-3") } }
  throw "Python 3 not found. Pass -PythonExe or set PLANT_SIM_SKILL_PYTHON."
}

function Invoke-Python([object]$Python, [string[]]$Arguments) {
  & $Python.Exe @($Python.Prefix) @Arguments | ForEach-Object { Write-Host $_ }
  $code = $LASTEXITCODE
  return [int]$code
}

$exit = 1
try {
  $python = Resolve-PythonCommand

  Get-Content -Raw -LiteralPath $schema | ConvertFrom-Json | Out-Null

  $validExit = Invoke-Python $python @($validator, $validContract, "--require-ready")
  if ($validExit -ne 0) { throw "the valid example contract was rejected" }

  $invalid = Get-Content -Raw -LiteralPath $validContract | ConvertFrom-Json
  $invalid.outputs.charts[0].source_table = ""
  $invalid.open_questions = @("Confirm the final shift calendar.")
  $invalid | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $tempContract -Encoding UTF8

  $invalidExit = Invoke-Python $python @($validator, $tempContract, "--require-ready", "--json")
  if ($invalidExit -eq 0) { throw "invalid contract unexpectedly passed" }

  Write-Host "RESULT: PASS - valid contract accepted; empty Chart binding and unresolved questions rejected"
  $exit = 0
} catch {
  Write-Host "RESULT: FAIL - $($_.Exception.Message)"
  $exit = 1
} finally {
  Remove-Item -LiteralPath $tempContract -Force -ErrorAction SilentlyContinue
}
exit $exit
