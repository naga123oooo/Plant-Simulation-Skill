# SPIKE: payload sizes (input for chunking decision). Real assistant payloads already transfer
# over a single socket .write in test_two_instance_assistant.ps1, so this just quantifies sizes.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  foreach($a in @("Namer","ClassAssistant","AutoSave","QuickArrayTool","AIBot")){
    $len = ST "->integer; return strLen($msc.M_BuildFrame(.ModelAssistants.$a))"
    Write-Host ("{0,-16} payload length = {1} chars" -f $a, $len)
  }
} catch { Write-Host "EXCEPTION: $($_.Exception.Message)" }
finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {} }
