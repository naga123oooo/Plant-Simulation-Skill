# Functional test for ModelSyncCopy: local Copy -> Paste round trip.
# Builds a source frame (2 stations, one with a user attribute, + connector),
# copies it into a destination frame, and verifies the reconstruction.
$ErrorActionPreference = "Stop"
$model = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc   = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ return $rc.ExecuteSimTalk($c) }

try {
  $rc.LoadModel($model)
  Write-Host "[test] model loaded"

  $build = @'
if existsObject(".Models.Model.MSC_Src") then str_to_obj(".Models.Model.MSC_Src").deleteObject end
if existsObject(".Models.Model.MSC_Dst") then str_to_obj(".Models.Model.MSC_Dst").deleteObject end
var src:object := .MaterialFlow.Frame.derive(.Models.Model,"MSC_Src")
.MaterialFlow.Frame.derive(.Models.Model,"MSC_Dst")
var s1:object := .MaterialFlow.Station.derive(src,"St1")
var s2:object := .MaterialFlow.Station.derive(src,"St2")
s1.Coordinate3D := [1,-2,0]
s2.Coordinate3D := [3,-4,0]
s1.ProcTime := 2:30
s1.SetupTime := 0:45
s1.createAttr("MyTag","string")
s1.setAttrValue(s1.getAttrNo("MyTag"),"hello")
.MaterialFlow.Connector.connect(s1,s2)
'@
  ST $build | Out-Null
  Write-Host "[test] source built; nodes=$(ST '->integer; return .Models.Model.MSC_Src.NumNodes') (expect 3)"

  ST "$msc.SourcePath := `".Models.Model.MSC_Src`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model.MSC_Dst`"" | Out-Null
  ST "$msc.M_Copy" | Out-Null
  Write-Host "[test] M_Copy: $(ST "->string; return $msc.LastError")"
  ST "$msc.M_Paste" | Out-Null
  Write-Host "[test] M_Paste: $(ST "->string; return $msc.LastError")"

  $dstNodes = ST '->integer; return .Models.Model.MSC_Dst.MSC_Src.NumNodes'
  $hasSt1   = ST '->boolean; return existsObject(".Models.Model.MSC_Dst.MSC_Src.St1")'
  $hasSt2   = ST '->boolean; return existsObject(".Models.Model.MSC_Dst.MSC_Src.St2")'
  $tagChk = @'
->string
if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St1") then return "no-st1" end
var o:object := str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St1")
if not o.hasAttribute("MyTag") then return "no-attr" end
return o.MyTag
'@
  $tag    = ST $tagChk
  $coord  = ST '->string; if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St2") then return "?" end; return to_str(str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St2").Coordinate3D)'
  $succ   = ST '->integer; if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St1") then return -1 end; return str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St1").NumSucc'
  $proc   = ST '->string; if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St1") then return "?" end; return to_str(str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St1").ProcTime)'
  $setup  = ST '->string; if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St1") then return "?" end; return to_str(str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St1").SetupTime)'

  Write-Host "----------------------------------------"
  Write-Host "[verify] dst nodes (expect 3): $dstNodes"
  Write-Host "[verify] St1 exists: $hasSt1   St2 exists: $hasSt2"
  Write-Host "[verify] St1.MyTag (expect hello): $tag"
  Write-Host "[verify] St2.Coordinate3D (expect [3,-4,0]): $coord"
  Write-Host "[verify] St1.NumSucc (expect 1, connector rebuilt): $succ"
  Write-Host "[verify] St1.ProcTime (expect 150 = 2:30): $proc"
  Write-Host "[verify] St1.SetupTime (expect 45 = 0:45): $setup"

  $ok = ($hasSt1 -eq $true) -and ($hasSt2 -eq $true) -and ($tag -eq "hello") -and ([int]$dstNodes -ge 3) -and ([int]$succ -ge 1) -and ($proc -match '2:30') -and ($setup -match '45')
  if ($ok) { Write-Host "RESULT: PASS" } else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"
  Write-Host "[test] ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
}
