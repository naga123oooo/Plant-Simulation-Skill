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
  [string]$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"
$rc = $null
try {
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true)
  $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true)
  $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}
  $rc.LoadModel($Model)
  $res = $rc.ExecuteSimTalk($SimTalk)
  Write-Host "RESULT: [$res]"
} catch {
  Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  if ($rc -ne $null) {
    try { $rc.CloseModel() } catch {}
    try { $rc.Quit() } catch {}
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
  }
}
