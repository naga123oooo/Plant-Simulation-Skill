# Copy ClassAssistant (has a Comment node + frame control methods OnOpen/OnCreate)
# locally via the frame-clone. Verifies:
#  - no "Comment has no NumSucc" error (bug #1)
#  - the pasted frame has OpenCtrl/ConstructorCtrl + the OnOpen/OnCreate control methods (bug #2)
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  Write-Host "[CA] model loaded"
  ST '->string; if existsObject(".Models.Model.ClassAssistant") then str_to_obj(".Models.Model.ClassAssistant").deleteObject end; return "ok"' | Out-Null

  ST "$msc.SourcePath := `".ModelAssistants.ClassAssistant`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  Write-Host "[CA] copy: $(ST "$msc.M_Copy")"
  Write-Host "[CA] LastError after copy: '$(ST "->string; return $msc.LastError")'"
  Write-Host "[CA] paste: $(ST "$msc.M_Paste")"
  $lastErr = ST "->string; return $msc.LastError"
  Write-Host "[CA] LastError after paste: '$lastErr'"
  Write-Host "----------------------------------------"

  $cp = ".Models.Model.ClassAssistant"
  $exists = ST "->boolean; return existsObject(`"$cp`")"
  $nodes  = ST "->integer; if not existsObject(`"$cp`") then return -1 end; return $cp.NumNodes"
  Write-Host "[verify] copy exists=$exists  NumNodes=$nodes (src=20; minus 2 dialogs + 1 comment)"

  # bug #1: a method + table survived (no crash on Comment)
  $hasMethod = ST "->boolean; return existsObject(`"$cp.AddNewLibrary`")"
  $methodSrc = ST "->boolean; if not existsObject(`"$cp.AddNewLibrary`") then return false end; return strLen($cp.&AddNewLibrary.Program) > 20"
  $hasTable  = ST "->boolean; return existsObject(`"$cp.TabCandidate`")"
  $hasSub    = ST "->boolean; return existsObject(`"$cp.Frame`")"
  Write-Host "[verify] AddNewLibrary method=$hasMethod (has source=$methodSrc)  TabCandidate=$hasTable  sub-frame Frame=$hasSub"

  # bug #2: control methods + custom-attr methods copied
  $openctrl = ST "->string; return $cp.OpenCtrl"
  $ctorctrl = ST "->string; return $cp.ConstructorCtrl"
  $numAttr  = ST "->integer; return $cp.NumAttr"
  $onOpenSrc = ST "->string; var ok:boolean := false; executeSilent(`"$msc.TmpStr := $cp.&OnOpen.Program`"); return $msc.TmpStr"
  $onCreateExists = ST "->boolean; return $cp.NumAttr >= 2"
  Write-Host "[verify] OpenCtrl='$openctrl'  ConstructorCtrl='$ctorctrl'  NumAttr=$numAttr"
  Write-Host "[verify] copied OnOpen program: '$onOpenSrc'"

  $ok = ($exists -eq "True") -and ([int]$nodes -ge 15) -and ($lastErr -like "Pasted frame:*") `
        -and ($hasMethod -eq "True") -and ($methodSrc -eq "True") -and ($hasTable -eq "True") `
        -and ($openctrl -eq "self.OnOpen") -and ($ctorctrl -eq "self.OnCreate") `
        -and ([int]$numAttr -ge 2) -and ($onOpenSrc -like "*DialogClassAssistant.Open*")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - ClassAssistant cloned (Comment skipped, no NumSucc error); pasted frame has OpenCtrl + OnOpen/OnCreate control methods" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
