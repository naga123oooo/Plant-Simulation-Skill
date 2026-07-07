# PASS/FAIL functional-test TEMPLATE for a SimTalk method/behavior (portable).
# Copy to scripts/test_<thing>.ps1, fill in the SETUP / EXERCISE / ASSERT blocks.
# Prints exactly one "RESULT: PASS ..." or "RESULT: FAIL ..." line so a runner can grep it.
#
# Run the whole suite:
#   Get-ChildItem scripts\test_*.ps1 | % { Write-Host "=== $($_.Name) ==="; powershell -File $_.FullName }

$ErrorActionPreference = "Stop"

# ---- configure -------------------------------------------------------------
$Model  = "D:\path\to\Model.psfm\`$.spp"     # escape $ as `$
$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"

$rc = New-Object -ComObject $ProgID
$rc.SetNoMessageBox($true); $rc.SetVisible($false)
$rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}

# Helper: run SimTalk, return the string result (or "ERR:<msg>" on throw).
function ST($code) { try { return "" + $rc.ExecuteSimTalk($code) } catch { return "ERR:$($_.Exception.Message)" } }

try {
  $rc.LoadModel($Model)

  # ---- SETUP (build fixtures) ----------------------------------------------
  # Example: create a station and set a value.
  ST '
    if existsObject(".Models.Model.S1") then str_to_obj(".Models.Model.S1").deleteObject end
    .MaterialFlow.SingleProc.derive(.Models.Model, "S1")
    .Models.Model.S1.ProcTime := 30
  ' | Out-Null

  # ---- EXERCISE (call the method under test) -------------------------------
  $got = ST '->string; return to_str(.Models.Model.S1.ProcTime)'

  # ---- ASSERT --------------------------------------------------------------
  $ok = ($got -match "30")

  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - ProcTime read back as $got" }
  else     { Write-Host "RESULT: FAIL - expected 30, got [$got]" }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
}
