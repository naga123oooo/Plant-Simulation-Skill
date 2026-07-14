# Phase 1: dialogs now transfer via duplicate. Local Copy/Paste of Namer (1 dialog) and
# ClassAssistant (2 dialogs: DialogClassAssistant + DialogBsc); verify dialogs exist, callback
# program survived, and the copied dialog opens without error.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
function Clone($src,$name){
  ST "->string; if existsObject(`".Models.Model.$name`") then str_to_obj(`".Models.Model.$name`").deleteObject end; return `"ok`"" | Out-Null
  ST "$msc.SourcePath := `"$src`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  ST "$msc.M_Copy" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  return ST "->string; return $msc.LastError"
}
try {
  $rc.LoadModel($psfm)
  Write-Host "[dlg] model loaded"

  # ---- Namer (1 dialog: DialogNamer) ----
  Write-Host "[Namer] $(Clone '.ModelAssistants.Namer' 'Namer')"
  $nEx  = ST '->boolean; return existsObject(".Models.Model.Namer.DialogNamer")'
  $nCb  = ST '->boolean; if not existsObject(".Models.Model.Namer.DialogNamer") then return false end; return strLen(.Models.Model.Namer.DialogNamer.&callback.Program) > 0'
  $nOpenErr = ST '.Models.Model.Namer.DialogNamer.Open'
  ST '.Models.Model.Namer.DialogNamer.close' | Out-Null
  Write-Host "[verify Namer] DialogNamer exists=$nEx  callback-program-present=$nCb  Open-error='$nOpenErr'"

  # ---- ClassAssistant (2 dialogs: DialogClassAssistant + DialogBsc) ----
  Write-Host "[ClassAssistant] $(Clone '.ModelAssistants.ClassAssistant' 'ClassAssistant')"
  $cEx1 = ST '->boolean; return existsObject(".Models.Model.ClassAssistant.DialogClassAssistant")'
  $cEx2 = ST '->boolean; return existsObject(".Models.Model.ClassAssistant.DialogBsc")'
  $cOpenErr = ST '.Models.Model.ClassAssistant.DialogClassAssistant.Open'
  ST '.Models.Model.ClassAssistant.DialogClassAssistant.close' | Out-Null
  Write-Host "[verify ClassAssistant] DialogClassAssistant=$cEx1  DialogBsc=$cEx2  Open-error='$cOpenErr'"

  $ok = ($nEx -eq "True") -and ($nCb -eq "True") -and ($nOpenErr -eq "") -and ($cEx1 -eq "True") -and ($cEx2 -eq "True") -and ($cOpenErr -eq "")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - dialogs transfer via duplicate (callback + elements intact, copy opens)" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
