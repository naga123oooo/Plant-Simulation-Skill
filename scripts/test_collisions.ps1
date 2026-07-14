# Phase 2: collision policy (OnCollision = overwrite | rename | skip) on M_Paste.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  ST "$msc.SourcePath := `".ModelAssistants.Namer`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  ST 'if existsObject(".Models.Model.Namer") then str_to_obj(".Models.Model.Namer").deleteObject end' | Out-Null
  ST 'if existsObject(".Models.Model.Namer_1") then str_to_obj(".Models.Model.Namer_1").deleteObject end' | Out-Null
  ST "$msc.M_Copy" | Out-Null

  # --- overwrite (default): paste twice -> one copy, both succeed ---
  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  $ovErr = ST "->string; return $msc.LastError"
  $ovHas = ST '->boolean; return existsObject(".Models.Model.Namer")'
  $ovNo1 = ST '->boolean; return not existsObject(".Models.Model.Namer_1")'
  Write-Host "[overwrite] exists=$ovHas  no _1 copy=$ovNo1  status='$ovErr'"

  # --- rename: paste again -> Namer_1 appears, original untouched ---
  ST "$msc.OnCollision := `"rename`"" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  $rnErr = ST "->string; return $msc.LastError"
  $rnHas = ST '->boolean; return existsObject(".Models.Model.Namer_1")'
  $rnMeth = ST '->boolean; return existsObject(".Models.Model.Namer_1.AssignName")'
  Write-Host "[rename] Namer_1 created=$rnHas (AssignName=$rnMeth)  status='$rnErr'"

  # --- skip: paste again -> nothing changes, status says skipped ---
  ST "$msc.OnCollision := `"skip`"" | Out-Null
  $before = ST '->integer; return .Models.Model.NumNodes'
  ST "$msc.M_Paste" | Out-Null
  $skErr = ST "->string; return $msc.LastError"
  $after = ST '->integer; return .Models.Model.NumNodes'
  Write-Host "[skip] nodes before=$before after=$after  status='$skErr'"

  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  $ok = ($ovHas -eq "True") -and ($ovNo1 -eq "True") -and ($ovErr -like "Pasted frame:*") `
        -and ($rnHas -eq "True") -and ($rnMeth -eq "True") -and ($rnErr -like "*Namer_1*") `
        -and ($skErr -like "*skipped*") -and ($before -eq $after)
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - collision policies overwrite/rename/skip all behave correctly" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
