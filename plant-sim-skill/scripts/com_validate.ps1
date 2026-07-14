# Plant Simulation COM validation harness (portable).
# Loads a model headless, optionally runs one SimTalk probe, reports PASS/FAIL + exit code.
#
# Usage:
#   powershell -File com_validate.ps1 -Model "D:\path\Model.psfm\`$.spp"
#   powershell -File com_validate.ps1 -Model "..." -SimTalk "->integer; return version"
#   powershell -File com_validate.ps1 -Model "..." -ProgID "Tecnomatix.PlantSimulation.RemoteControl.25.4"
#
# NOTE: in PowerShell the $ in $.spp must be escaped as `$ on the command line.
param(
  [Parameter(Mandatory = $true)][string]$Model,
  [string]$SimTalk = "",
  [string]$ProgID  = "Tecnomatix.PlantSimulation.RemoteControl.24.4",
  [switch]$TrustModel,
  [switch]$RequireNonEmpty,
  [string]$Expected,
  [string]$ExpectedRegex
)

$ErrorActionPreference = "Stop"
$rc = $null
$exit = 1
try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }
  if ($SimTalk -eq "" -and ($RequireNonEmpty -or $PSBoundParameters.ContainsKey("Expected") -or $PSBoundParameters.ContainsKey("ExpectedRegex"))) {
    throw "SimTalk assertions require -SimTalk."
  }
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)          # suppress dialogs (an autoexec may open one)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  if ($TrustModel) { try { $rc.SetTrustModels($true) } catch {} }
  Write-Host "[com] ProgID  $ProgID"
  Write-Host "[com] trusted model code: $([bool]$TrustModel)"
  Write-Host "[com] loading $Model"
  $rc.LoadModel($Model)
  Write-Host "[com] LoadModel OK"
  if ($SimTalk -ne "") {
    # ExecuteSimTalk needs a declared return type for values, e.g. "->string; return ..."
    $res = $rc.ExecuteSimTalk($SimTalk)
    $resultText = if ($null -eq $res) { "" } else { "" + $res }
    Write-Host "[com] SimTalk result: [$resultText]"
    if ($RequireNonEmpty -and [string]::IsNullOrWhiteSpace($resultText)) {
      throw "SimTalk returned void/empty but -RequireNonEmpty was specified."
    }
    if ($PSBoundParameters.ContainsKey("Expected") -and $resultText -cne $Expected) {
      throw "Expected exact result [$Expected], got [$resultText]."
    }
    if ($PSBoundParameters.ContainsKey("ExpectedRegex") -and $resultText -notmatch $ExpectedRegex) {
      throw "Result [$resultText] does not match regex [$ExpectedRegex]."
    }
  }
  Write-Host "RESULT: PASS"
  $exit = 0
} catch {
  Write-Host "RESULT: FAIL"
  Write-Host "[com] ERROR: $($_.Exception.Message)"
  $exit = 1
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
exit $exit
