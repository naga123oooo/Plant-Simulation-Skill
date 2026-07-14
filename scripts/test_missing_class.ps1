# Phase 2: missing-class guard. Hand-craft a payload with one bogus class (O record) plus a
# valid method; apply must build the rest and report missing=1 with the class path.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  ST 'if existsObject(".Models.Model.MissT") then str_to_obj(".Models.Model.MissT").deleteObject end' | Out-Null
  # craft payload: header + bogus O + good O + good M
  $mk = @'
var FS:string := strChr(1)
var RS:string := strChr(2)
.ModelAssistants.ModelSyncCopy.LastPayload := to_str("MSCF", FS, "v1", FS, "MissT",
    RS, "O", FS, "", FS, ".MaterialFlow.NoSuchClass99", FS, "X1", FS, "1", FS, "-2", FS, "0",
    RS, "O", FS, "", FS, ".MaterialFlow.Station", FS, "St1", FS, "3", FS, "-2", FS, "0",
    RS, "M", FS, "", FS, "Ok1", FS, "5", FS, "-2", FS, "0", FS, "->integer\
return 7")
'@
  Write-Host "[craft] $(ST $mk)"
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  $err = ST "->string; return $msc.LastError"
  $sum = ST "->string; return $msc.LastSummary"
  $hasF = ST '->boolean; return existsObject(".Models.Model.MissT")'
  $hasSt = ST '->boolean; return existsObject(".Models.Model.MissT.St1")'
  $mRun = ST '->integer; if not existsObject(".Models.Model.MissT.Ok1") then return -1 end; return .Models.Model.MissT.Ok1'
  $noX = ST '->boolean; return not existsObject(".Models.Model.MissT.X1")'
  Write-Host "[verify] frame=$hasF  St1=$hasSt  Ok1 runs(expect 7)=$mRun  bogus X1 absent=$noX"
  Write-Host "[status] LastError='$err'"
  Write-Host "[status] LastSummary='$sum'"
  $ok = ($hasF -eq "True") -and ($hasSt -eq "True") -and ([int]$mRun -eq 7) -and ($noX -eq "True") `
        -and ($sum -like "*missing=1*") -and ($sum -like "*NoSuchClass99*")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - missing class skipped + reported; valid content still rebuilt" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
