# COM validation harness for the Model Assistant model (Plant Simulation 2404).
# Loads the model headless, optionally runs a SimTalk probe, reports PASS/FAIL.
#
# Usage:
#   powershell -File com_validate.ps1                      # load baseline model
#   powershell -File com_validate.ps1 -SimTalk "return 2+3"
#   powershell -File com_validate.ps1 -Model "C:\path\$.spp"
param(
  [string]$Model  = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp",
  [string]$SimTalk = "",
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"
$rc = $null
try {
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)          # suppress dialogs (autoexec opens one)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}
  Write-Host "[com] loading $Model"
  $rc.LoadModel($Model)
  Write-Host "[com] LoadModel OK"
  if ($SimTalk -ne "") {
    # ExecuteSimTalk needs a declared return type for values, e.g. "->string; return ..."
    $res = $rc.ExecuteSimTalk($SimTalk)
    Write-Host "[com] SimTalk result: $res"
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
