# Run an arbitrary SimTalk probe against a model and print the result (portable).
# Use this to FUNCTIONALLY TEST a method - LoadModel does NOT catch method-body errors,
# so a method that returns empty here is silently broken (see reference/gotchas.md).
#
# Usage:
#   powershell -File run_simtalk.ps1 -Model "D:\path\Model.psfm\`$.spp" -SimTalk "->integer; return version"
#   powershell -File run_simtalk.ps1 -Model "..." -SimTalk "->string; return .Models.Model.S1.Name"
#
# Remember: ExecuteSimTalk needs a -> return type to return a value; `current` is
# undefined at top level (call methods by absolute path). Escape $ as `$ on the CLI.
param(
  [Parameter(Mandatory = $true)][string]$Model,
  [Parameter(Mandatory = $true)][string]$SimTalk,
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4",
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
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  if ($TrustModel) { try { $rc.SetTrustModels($true) } catch {} }
  $rc.LoadModel($Model)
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
