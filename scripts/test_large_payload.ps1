# Phase 2: chunked socket transfer. ChunkSize=2000 forces Namer (~5.6K chars) into MSCP chunks
# over the loopback socket; receiver reassembles and rebuilds the full assistant incl. dialog.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  ST 'if existsObject(".Models.Model.Namer") then str_to_obj(".Models.Model.Namer").deleteObject end' | Out-Null
  ST "$msc.SourcePath := `".ModelAssistants.Namer`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  ST "$msc.ChunkSize := 2000" | Out-Null
  ST "$msc.ServerPort := 30021" | Out-Null
  # confirm the payload is larger than ChunkSize so the chunked (MSCL stream) path is taken
  $plen = [int](ST "->integer; return strLen($msc.M_BuildFrame(str_to_obj(`".ModelAssistants.Namer`")))")
  $chunked = $plen -gt 2000
  Write-Host "[setup] payload=$plen chars  ChunkSize=2000  -> chunked path used=$chunked"
  ST "$msc.M_StartServer" | Out-Null
  Start-Sleep -Milliseconds 400
  ST "$msc.M_StartClient" | Out-Null
  Start-Sleep -Milliseconds 600
  ST "$msc.M_Send" | Out-Null
  # NOTE: in single-process loopback the async receive overwrites LastError, so we verify by content

  $has = "False"
  for ($i=0; $i -lt 25; $i++) {
    Start-Sleep -Milliseconds 300
    $has = ST '->boolean; return existsObject(".Models.Model.Namer.AssignName")'
    if ($has -eq "True") { break }
  }
  $recvMsg = ST "->string; return $msc.LastError"
  $hasDlg = ST '->boolean; return existsObject(".Models.Model.Namer.DialogNamer")'
  $hasTab = ST '->boolean; return existsObject(".Models.Model.Namer.TabCandidate")'
  $srcOk  = ST '->boolean; if not existsObject(".Models.Model.Namer.AssignName") then return false end; return strLPos("TabCandidate", .Models.Model.Namer.&AssignName.Program) > 0'
  Write-Host "[recv] $recvMsg"
  Write-Host "[verify] AssignName=$has (source ok=$srcOk)  DialogNamer=$hasDlg  TabCandidate=$hasTab"
  ST "$msc.M_Stop" | Out-Null
  ST "$msc.ChunkSize := 100000" | Out-Null

  $ok = $chunked -and ($has -eq "True") -and ($srcOk -eq "True") -and ($hasDlg -eq "True") -and ($hasTab -eq "True") -and ($recvMsg -like "Received frame:*")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - chunked (MSCP) payload reassembled; full assistant incl. dialog rebuilt" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
