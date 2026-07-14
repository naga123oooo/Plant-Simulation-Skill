# Template only. Replace every __PLACEHOLDER__ before running.
# The test must print one RESULT line for easy suite collection.

$ErrorActionPreference = "Stop"

$Model = "__MODEL_FOLDER_PATH__\`$.spp"
$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$TrustModel = $false  # Set true only for reviewed/local model code.

$rc = $null
$exit = 1

function Invoke-SimTalk($code) {
  $value = $rc.ExecuteSimTalk($code)
  if ($null -eq $value) { return "" }
  return "" + $value
}

try {
  if (-not (Test-Path -LiteralPath $Model)) { throw "Model entry point not found: $Model" }
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true); $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  if ($TrustModel) { try { $rc.SetTrustModels($true) } catch {} }
  $rc.LoadModel($Model)

  # SETUP: create/reset fixture state if needed.
  Invoke-SimTalk '__SETUP_SIMTALK__' | Out-Null

  # EXERCISE: call the behavior under test. Declare a return type.
  $got = Invoke-SimTalk '->__RETURN_TYPE__; return __SIMTALK_EXPRESSION__'

  # ASSERT: keep this deterministic and narrow.
  $ok = (__POWERSHELL_ASSERTION__)

  if ($ok) { Write-Host "RESULT: PASS - __PASS_MESSAGE__"; $exit = 0 }
  else { Write-Host "RESULT: FAIL - expected __EXPECTED__, got [$got]"; $exit = 1 }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"; $exit = 1
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
exit $exit
