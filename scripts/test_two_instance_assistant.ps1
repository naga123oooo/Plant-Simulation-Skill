# Copy the Namer assistant ACROSS TWO PROCESSES via socket string serialization
# (methods incl. source + tables). No loadObject, no shared file.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$port = 30055
function New-RC {
  $rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
  $rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}; return $rc
}
$a = New-RC; $b = New-RC
function STA($c){ try { return "" + $a.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
function STB($c){ try { return "" + $b.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $a.LoadModel($psfm); $b.LoadModel($psfm)
  Write-Host "[setup] A pid=$($a.GetCurrentProcessId())  B pid=$($b.GetCurrentProcessId())"

  # Receiver B: build assistant under .Models.Model ; start server
  STB 'if existsObject(".Models.Model.Namer") then str_to_obj(".Models.Model.Namer").deleteObject end' | Out-Null
  STB "$msc.TargetPath := `".Models.Model`"" | Out-Null
  STB "$msc.ServerPort := $port" | Out-Null
  STB "$msc.M_StartServer" | Out-Null
  Write-Host "[B] $(STB "->string; return $msc.LastError")"

  # Sender A: send the Namer assistant
  STA "$msc.SourcePath := `".ModelAssistants.Namer`"" | Out-Null
  STA "$msc.ServerHost := `"127.0.0.1`"" | Out-Null
  STA "$msc.ServerPort := $port" | Out-Null
  STA "$msc.M_StartClient" | Out-Null
  Write-Host "[A] $(STA "->string; return $msc.LastError")"
  Start-Sleep -Milliseconds 600
  STA "$msc.M_Send" | Out-Null
  Write-Host "[A] $(STA "->string; return $msc.LastError")"

  # poll B for the rebuilt assistant
  $has = $false
  for ($i=0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 300
    if ($b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer")')) { $has = $true; break }
  }
  Write-Host "[B] $(STB "->string; return $msc.LastError")"
  Write-Host "----------------------------------------"
  Write-Host "[verify B] .Models.Model.Namer exists: $has"
  $hasAssign = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer.AssignName")')
  $hasTrans  = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer.transformObjects")')
  $progLen   = $b.ExecuteSimTalk('->integer; if not existsObject(".Models.Model.Namer.AssignName") then return -1 end; var s:string := .Models.Model.Namer.&AssignName.Program; return strLPos("AssignName", s)')
  $hasObjs   = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer.Objects")')
  $hasCand   = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer.TabCandidate")')
  Write-Host "[verify B] methods: AssignName=$hasAssign transformObjects=$hasTrans  (AssignName source contains banner pos=$progLen)"
  Write-Host "[verify B] tables: Objects=$hasObjs TabCandidate=$hasCand"

  # method source actually transferred? (AssignName Program should mention TabCandidate)
  $srcOk = $b.ExecuteSimTalk('->boolean; if not existsObject(".Models.Model.Namer.AssignName") then return false end; return strLPos("TabCandidate", .Models.Model.Namer.&AssignName.Program) > 0')
  Write-Host "[verify B] AssignName SOURCE transferred (mentions TabCandidate): $srcOk"
  # coordinates correspond? compare source vs copy for AssignName and TabCandidate
  $srcCoordA = $a.ExecuteSimTalk('->string; return to_str(.ModelAssistants.Namer.&AssignName.Coordinate3D)')
  $dstCoordA = $b.ExecuteSimTalk('->string; if not existsObject(".Models.Model.Namer.AssignName") then return "?" end; return to_str(.Models.Model.Namer.&AssignName.Coordinate3D)')
  $srcCoordT = $a.ExecuteSimTalk('->string; return to_str(.ModelAssistants.Namer.TabCandidate.Coordinate3D)')
  $dstCoordT = $b.ExecuteSimTalk('->string; if not existsObject(".Models.Model.Namer.TabCandidate") then return "?" end; return to_str(.Models.Model.Namer.TabCandidate.Coordinate3D)')
  Write-Host "[verify B] AssignName coord  src=$srcCoordA  copy=$dstCoordA"
  Write-Host "[verify B] TabCandidate coord src=$srcCoordT  copy=$dstCoordT"
  $coordOk = ($srcCoordA -eq $dstCoordA) -and ($srcCoordT -eq $dstCoordT)

  # frame control method (OpenCtrl) + OnOpen custom-attr method transferred over socket?
  $bOpenCtrl = $b.ExecuteSimTalk('->string; if not existsObject(".Models.Model.Namer") then return "?" end; return .Models.Model.Namer.OpenCtrl')
  $bNumAttr  = $b.ExecuteSimTalk('->integer; if not existsObject(".Models.Model.Namer") then return -1 end; return .Models.Model.Namer.NumAttr')
  $bOnOpen   = STB '->string; executeSilent(".ModelAssistants.ModelSyncCopy.TmpStr := .Models.Model.Namer.&OnOpen.Program"); return .ModelAssistants.ModelSyncCopy.TmpStr'
  Write-Host "[verify B] OpenCtrl='$bOpenCtrl'  NumAttr=$bNumAttr  OnOpen prog='$bOnOpen'"
  $ctrlOk = ($bOpenCtrl -eq "self.OnOpen") -and ([int]$bNumAttr -ge 1) -and ($bOnOpen -like "*DialogNamer.Open*")

  # dialog transferred over socket (receiver has the same library, so the source path resolves -> duplicate)
  $bDlg = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Namer.DialogNamer")')
  $bDlgOpen = STB '.Models.Model.Namer.DialogNamer.Open'
  if ($bDlg -eq $true) { STB '.Models.Model.Namer.DialogNamer.close' | Out-Null }
  Write-Host "[verify B] DialogNamer transferred=$bDlg  Open-error='$bDlgOpen'"
  $dlgOk = ($bDlg -eq $true) -and ($bDlgOpen -eq "")

  # FUNCTIONAL: drive the COPIED Namer in B - feed objects, run copied transformObjects,
  # then run copied AssignName to actually rename (table structure now transfers, so this works)
  $feed = @'
.MaterialFlow.Station.derive(.Models.Model,"AAA")
.MaterialFlow.Station.derive(.Models.Model,"BBB")
.MaterialFlow.Station.derive(.Models.Model,"CCC")
var n:object := .Models.Model.Namer
n.Objects.deleteContents
n.Objects[1,1] := ".Models.Model.AAA"
n.Objects[1,2] := ".Models.Model.BBB"
n.Objects[1,3] := ".Models.Model.CCC"
'@
  Write-Host "[B] feed objects: $(STB $feed)"
  Write-Host "[B] copied transformObjects: $(STB '.Models.Model.Namer.transformObjects')"
  $cand = $b.ExecuteSimTalk('->integer; return .Models.Model.Namer.TabCandidate.YDimIndex')
  Write-Host "[verify B] TabCandidate rows after copied transformObjects (expect 3): $cand"
  # run the copied rename (DialogNamer wasn't copied, so the trailing dialog-refresh line errors;
  # renaming itself happens before that, so verify the result regardless)
  $ar = STB '.Models.Model.Namer.AssignName("Cell","_",1)'
  if ($ar -like 'ERR:*') { Write-Host "[B] AssignName (trailing dialog refresh skipped): $ar" }
  $r1 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Cell_1")')
  $r2 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Cell_2")')
  $r3 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Cell_3")')
  Write-Host "[verify B] copied Namer renamed AAA/BBB/CCC -> Cell_1=$r1 Cell_2=$r2 Cell_3=$r3"

  STA "$msc.M_Stop" | Out-Null; STB "$msc.M_Stop" | Out-Null
  $ok = $has -and ($hasAssign -eq $true) -and ($hasTrans -eq $true) -and ($hasObjs -eq $true) -and ($hasCand -eq $true) -and ($srcOk -eq $true) -and ($coordOk -eq $true) -and ($ctrlOk -eq $true) -and ($dlgOk -eq $true) -and ([int]$cand -ge 3) -and ($r1 -eq $true) -and ($r2 -eq $true) -and ($r3 -eq $true)
  if ($ok) {
    Write-Host "RESULT: PASS - Namer copied over socket: method source+coords, table structure+coords; RENAMES correctly in the new instance"
    Write-Host "       (only the GUI dialog is not transferred - no API to read dialog elements; logic+data fully work)"
  } else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $a.CloseModel() } catch {}; try { $a.Quit() } catch {}
  try { $b.CloseModel() } catch {}; try { $b.Quit() } catch {}
}
