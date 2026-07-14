# Object control methods (EntranceCtrl etc.) + method code + datatable format must all copy.
# Key check: the copied Station's EntranceCtrl must reference the COPIED method (rebased into the
# clone), not the original source method.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  $build = @'
->string
if existsObject(".Models.Model.SRCC") then str_to_obj(".Models.Model.SRCC").deleteObject end
if existsObject(".Models.Model.DSTC") then str_to_obj(".Models.Model.DSTC").deleteObject end
var f:object := .MaterialFlow.Frame.derive(.Models.Model,"SRCC")
.MaterialFlow.Frame.derive(.Models.Model,"DSTC")
var s1:object := .MaterialFlow.Station.derive(f,"St1")
var s2:object := .MaterialFlow.Station.derive(f,"St2")
s1.Coordinate3D := [2,-2,0]
s2.Coordinate3D := [8,-2,0]
var m:object := .InformationFlow.&Method.derive(f,"M_Entry")
m.Coordinate3D := [2,-6,0]
f.&M_Entry.Program := "->void\
@.move"
s1.EntranceCtrl := f.&M_Entry
s1.ExitCtrl := f.&M_Entry
s1.createAttr("Watch","object")
s1.Watch := s2
var t:object := .InformationFlow.DataTable.derive(f,"Tab")
t.ColumnIndex := true
t.RowIndex := true
t.setDataType(1,"string")
t.setDataType(2,"integer")
t[1,1] := "a"; t[2,1] := 7
.MaterialFlow.Connector.connect(s1,s2)
return "built"
'@
  Write-Host "[build] $(ST $build)"
  Write-Host "[src] St1.EntranceCtrl = $(ST '->string; return to_str(.Models.Model.SRCC.St1.getAttribute("EntranceCtrl"))')"

  ST "$msc.SourcePath := `".Models.Model.SRCC`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model.DSTC`"" | Out-Null
  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  ST "$msc.M_Copy" | Out-Null
  Write-Host "[paste] $(ST "$msc.M_Paste")"
  Write-Host "[summary] $(ST "->string; return $msc.LastSummary")"

  $cp = ".Models.Model.DSTC.SRCC"
  # method code copied?
  $mCode = ST "->boolean; if not existsObject(`"$cp.M_Entry`") then return false end; return strLPos(`"@.move`", $cp.&M_Entry.Program) > 0"
  # control copied AND rebased to the COPY's method (not the source's)?
  $entr = ST "->string; if not existsObject(`"$cp.St1`") then return `"?`" end; return to_str(.Models.Model.DSTC.SRCC.St1.getAttribute(`"EntranceCtrl`"))"
  $exit = ST "->string; if not existsObject(`"$cp.St1`") then return `"?`" end; return to_str(.Models.Model.DSTC.SRCC.St1.getAttribute(`"ExitCtrl`"))"
  # datatable format
  $dty  = ST "->string; if not existsObject(`"$cp.Tab`") then return `"?`" end; return $cp.Tab.getDataType(2)"
  $cell = ST "->string; if not existsObject(`"$cp.Tab`") then return `"?`" end; return to_str($cp.Tab[2,1])"
  # object-reference (observer-style) attribute rebased to the clone's sibling?
  $watch = ST "->string; if not existsObject(`"$cp.St1`") then return `"?`" end; if not .Models.Model.DSTC.SRCC.St1.hasAttribute(`"Watch`") then return `"no-attr`" end; return to_str(.Models.Model.DSTC.SRCC.St1.Watch)"
  Write-Host "[verify] M_Entry code copied = $mCode"
  Write-Host "[verify] St1.EntranceCtrl (expect $cp.M_Entry) = $entr"
  Write-Host "[verify] St1.ExitCtrl     (expect $cp.M_Entry) = $exit"
  Write-Host "[verify] St1.Watch (object ref, expect $cp.St2) = $watch"
  Write-Host "[verify] Tab col2 type = $dty   Tab[2,1] = $cell"

  $entrOk = ($entr -eq "$cp.M_Entry")
  $exitOk = ($exit -eq "$cp.M_Entry")
  $watchOk = ($watch -eq "$cp.St2")
  $ok = ($mCode -eq "True") -and $entrOk -and $exitOk -and $watchOk -and ($dty -eq "integer") -and ($cell -match "7")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - control methods + object-reference attrs copied & rebased to the clone; method code + datatable format intact" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
