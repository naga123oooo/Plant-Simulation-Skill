# SPIKE v5: socket dialog transfer. writeObject needs the wrapper in the CLASS LIBRARY.
# Wrap dialog in a class-library temp frame -> writeObject -> base64 roundtrip -> loadObjectAs -> duplicate out -> cleanup.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$ff  = (Join-Path $env:TEMP "msc_wrap.psobj").Replace('\','/')
$ff2 = (Join-Path $env:TEMP "msc_wrap_b64.psobj").Replace('\','/')
$rawPath  = $ff  -replace '/','\'
$rawPath2 = $ff2 -replace '/','\'
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  Remove-Item $rawPath,$rawPath2 -ErrorAction SilentlyContinue

  # wrapper in the CLASS LIBRARY (.ModelAssistants), dialog duplicated into it
  ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end; .MaterialFlow.Frame.derive(.ModelAssistants,"MSC_TmpWrap")' | Out-Null
  $dup = ST '.ModelAssistants.Namer.DialogNamer.duplicate(.ModelAssistants.MSC_TmpWrap,"DialogNamer")'
  Write-Host "wrap created + dialog duplicated: dupErr='$dup'  hasDlg=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap.DialogNamer")')"

  $w = ST "->boolean; return .ModelAssistants.MSC_TmpWrap.writeObject(`"$ff`")"
  $sz = (Get-Item $rawPath -ErrorAction SilentlyContinue).Length
  Write-Host "writeObject(class-lib wrapper) ok=$w  size=$sz bytes"

  if ($sz -gt 0) {
    $bytes = [System.IO.File]::ReadAllBytes($rawPath)
    $b64 = [Convert]::ToBase64String($bytes)
    [System.IO.File]::WriteAllBytes($rawPath2, [Convert]::FromBase64String($b64))
    Write-Host "base64 len=$($b64.Length)  hashMatch=$((Get-FileHash $rawPath).Hash -eq (Get-FileHash $rawPath2).Hash)"

    # delete the original wrapper to simulate a clean RECEIVER, then load the round-tripped bytes
    ST 'str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject' | Out-Null
    Write-Host "loadObjectAs(file)         : ret='$(ST "loadObjectAs(`"$ff2`")")'  wrapBack=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap")')  dlgBack=$(ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap.DialogNamer")')"

    # extract the dialog into a model-side clone, then clean up the temp wrapper
    ST 'if existsObject(".Models.Model.RxClone") then str_to_obj(".Models.Model.RxClone").deleteObject end; .MaterialFlow.Frame.derive(.Models.Model,"RxClone")' | Out-Null
    $ex = ST '.ModelAssistants.MSC_TmpWrap.DialogNamer.duplicate(.Models.Model.RxClone,"DialogNamer")'
    $rxEx = ST '->boolean; return existsObject(".Models.Model.RxClone.DialogNamer")'
    $rxCb = ST '->boolean; if not existsObject(".Models.Model.RxClone.DialogNamer") then return false end; return strLPos("AssignName", .Models.Model.RxClone.DialogNamer.&callback.Program) >= 0'
    $rxOpen = ST '.Models.Model.RxClone.DialogNamer.Open'
    Write-Host "extract->RxClone: exists=$rxEx  callback-present=$rxCb  Open-error='$rxOpen'"
    ST 'if existsObject(".ModelAssistants.MSC_TmpWrap") then str_to_obj(".ModelAssistants.MSC_TmpWrap").deleteObject end' | Out-Null
    $cleanup = ST '->boolean; return existsObject(".ModelAssistants.MSC_TmpWrap")'
    Write-Host "cleanup temp wrapper gone = $($cleanup -eq 'False')"

    if ($rxEx -eq 'True' -and $rxCb -eq 'True' -and $rxOpen -eq '') { Write-Host "RESULT: PASS - socket dialog transfer mechanism A is viable" }
    else { Write-Host "RESULT: FAIL" }
  } else { Write-Host "RESULT: FAIL (writeObject produced no file)" }
} catch { Write-Host "EXCEPTION: $($_.Exception.Message)" }
finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {} }
