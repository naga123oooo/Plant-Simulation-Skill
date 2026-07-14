# Two-instance test: copy the Namer assistant from the Model Assistant model (instance A)
# into a brand-new model (instance B) via writeObject/loadObjectAs, then prove Namer
# performs its batch-rename function in B.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$tmp  = Join-Path $env:TEMP "namer_transfer.psobj"

function New-RC {
  $rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
  $rc.SetNoMessageBox($true); $rc.SetVisible($false)
  $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}
  return $rc
}

$a = New-RC; $b = New-RC
function STA($c){ try { return "" + $a.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
function STB($c){ try { return "" + $b.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }

try {
  # ---------- Instance A : the user's Model Assistant model ----------
  $a.LoadModel($psfm)
  Write-Host "[A] pid=$($a.GetCurrentProcessId()) loaded; has Namer=$($a.ExecuteSimTalk('->boolean; return existsObject(".ModelAssistants.Namer")'))"
  $save = '->boolean' + "`n" + 'return .ModelAssistants.Namer.writeObject("' + $tmp + '")'
  Write-Host "[A] writeObject Namer -> psobj : $(STA $save)  (file size=$((Get-Item $tmp -ErrorAction SilentlyContinue).Length))"

  # ---------- Instance B : brand new empty model ----------
  $b.NewModel()
  Write-Host "[B] pid=$($b.GetCurrentProcessId()) NewModel; has Namer BEFORE=$($b.ExecuteSimTalk('->boolean; return existsObject(".ModelAssistants.Namer")'))"

  # load the assistant object file into B (loadObjectAs returns non-boolean; call bare)
  STB ('loadObjectAs("' + $tmp + '")') | Out-Null
  $hasNamer = $b.ExecuteSimTalk('->boolean; return existsObject(".ModelAssistants.Namer")')
  $hasAssign = $b.ExecuteSimTalk('->boolean; return existsObject(".ModelAssistants.Namer.AssignName")')
  $hasDlg = $b.ExecuteSimTalk('->boolean; return existsObject(".ModelAssistants.Namer.DialogNamer")')
  Write-Host "[B] has Namer AFTER load = $hasNamer  (AssignName=$hasAssign, DialogNamer=$hasDlg)"

  # ---------- Functional test of the copied Namer in B ----------
  $mk = @'
var m:object := .Models.Model
.MaterialFlow.Station.derive(m,"AAA")
.MaterialFlow.Station.derive(m,"BBB")
.MaterialFlow.Station.derive(m,"CCC")
'@
  STB $mk | Out-Null
  Write-Host "[B] created 3 stations: AAA/BBB/CCC ; Model nodes=$($b.ExecuteSimTalk('->integer; return .Models.Model.NumNodes'))"

  $feed = @'
var n:object := .ModelAssistants.Namer
n.Objects.deleteContents
n.Objects[1,1] := ".Models.Model.AAA"
n.Objects[1,2] := ".Models.Model.BBB"
n.Objects[1,3] := ".Models.Model.CCC"
'@
  STB $feed | Out-Null
  STB '.ModelAssistants.Namer.transformObjects' | Out-Null
  Write-Host "[B] Namer candidates after transform = $($b.ExecuteSimTalk('->integer; return .ModelAssistants.Namer.TabCandidate.YDimIndex')) (expect 3)"

  # open the copied dialog (AssignName refreshes it at the end) then run the rename
  STB '.ModelAssistants.Namer.DialogNamer.Open' | Out-Null
  $run = STB '.ModelAssistants.Namer.AssignName("Machine","_",1)'
  Write-Host "[B] AssignName result: $run"

  # verify the renames took effect (same function as in A)
  $m1 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Machine_1")')
  $m2 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Machine_2")')
  $m3 = $b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Machine_3")')
  $oldGone = $b.ExecuteSimTalk('->boolean; return (not existsObject(".Models.Model.AAA")) and (not existsObject(".Models.Model.BBB"))')
  Write-Host "----------------------------------------"
  Write-Host "[verify] Machine_1=$m1  Machine_2=$m2  Machine_3=$m3   old names gone=$oldGone"

  $ok = ($hasNamer -eq $true) -and ($hasAssign -eq $true) -and ($m1 -eq $true) -and ($m2 -eq $true) -and ($m3 -eq $true) -and ($oldGone -eq $true)
  if ($ok) { Write-Host "RESULT: PASS - Namer copied to new instance and works identically" }
  else     { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"
  Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $a.CloseModel() } catch {}; try { $a.Quit() } catch {}
  try { $b.CloseModel() } catch {}; try { $b.Quit() } catch {}
}
