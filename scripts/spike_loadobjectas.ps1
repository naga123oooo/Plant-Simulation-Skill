# SPIKE v6: pin down loadObjectAs path format (writeObject + wrap already proven).
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$raw = (Join-Path $env:TEMP "msc_loadtest.psobj")
$fwd = $raw.Replace('\','/')
$dbl = $raw.Replace('\','\\')
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  Remove-Item $raw -ErrorAction SilentlyContinue
  # build a class-lib wrapper with the dialog and write it
  ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end; .MaterialFlow.Frame.derive(.ModelAssistants,"MSC_TmpWrap")' | Out-Null
  ST '.ModelAssistants.Namer.DialogNamer.duplicate(.ModelAssistants.MSC_TmpWrap,"DialogNamer")' | Out-Null
  ST "->boolean; return .ModelAssistants.MSC_TmpWrap.writeObject(`"$fwd`")" | Out-Null
  Write-Host "file written: $((Test-Path $raw))  size=$((Get-Item $raw -ErrorAction SilentlyContinue).Length)"
  # remove original to simulate receiver
  ST 'str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject' | Out-Null

  Write-Host "--- loadObjectAs path-format probes ---"
  Write-Host "forward-slash   : ret='$(ST "loadObjectAs(`"$fwd`")")'  wrapBack=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap")')"
  ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end' | Out-Null
  Write-Host "double-backslash: ret='$(ST "loadObjectAs(`"$dbl`")")'  wrapBack=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap")')"
  ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end' | Out-Null
  # via a string variable (avoids any literal-escape parsing) - set TmpStr then call with it
  ST "->void; .ModelAssistants.ModelSyncCopy.TmpStr := `"$dbl`"" | Out-Null
  Write-Host "via TmpStr var  : ret='$(ST 'loadObjectAs(.ModelAssistants.ModelSyncCopy.TmpStr)')'  wrapBack=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap")')"
  $dlgBack = ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap.DialogNamer")'
  Write-Host "dialog inside loaded wrapper = $dlgBack"
  ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end' | Out-Null
} catch { Write-Host "EXCEPTION: $($_.Exception.Message)" }
finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {} }
