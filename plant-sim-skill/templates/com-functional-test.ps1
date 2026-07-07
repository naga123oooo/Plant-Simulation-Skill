# Template only. Replace every __PLACEHOLDER__ before running.
# The test must print one RESULT line for easy suite collection.

$ErrorActionPreference = "Stop"

$Model = "__MODEL_FOLDER_PATH__\`$.spp"
$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"

$rc = New-Object -ComObject $ProgID
$rc.SetNoMessageBox($true); $rc.SetVisible($false)
$rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}

function Invoke-SimTalk($code) {
  try { return "" + $rc.ExecuteSimTalk($code) }
  catch { return "ERR:$($_.Exception.Message)" }
}

try {
  $rc.LoadModel($Model)

  # SETUP: create/reset fixture state if needed.
  Invoke-SimTalk '__SETUP_SIMTALK__' | Out-Null

  # EXERCISE: call the behavior under test. Declare a return type.
  $got = Invoke-SimTalk '->__RETURN_TYPE__; return __SIMTALK_EXPRESSION__'

  # ASSERT: keep this deterministic and narrow.
  $ok = (__POWERSHELL_ASSERTION__)

  if ($ok) { Write-Host "RESULT: PASS - __PASS_MESSAGE__" }
  else { Write-Host "RESULT: FAIL - expected __EXPECTED__, got [$got]" }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
}