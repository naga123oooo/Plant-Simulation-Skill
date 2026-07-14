# Real two-PROCESS socket copy via ModelSyncCopy:
# Instance A serializes a source frame's objects (class+name+ALL params+connectors) to a
# string and sends it over a TCP socket; instance B's server receives, parses, and rebuilds
# the objects. No loadObject / no shared file - pure socket string transport.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$port = 30044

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
  $a.LoadModel($psfm); $b.LoadModel($psfm)
  Write-Host "[setup] A pid=$($a.GetCurrentProcessId())  B pid=$($b.GetCurrentProcessId())  (two processes)"

  # ----- Receiver (B): empty target frame + start server -----
  $bbuild = @'
if existsObject(".Models.Model.RX") then str_to_obj(".Models.Model.RX").deleteObject end
.MaterialFlow.Frame.derive(.Models.Model,"RX")
'@
  STB $bbuild | Out-Null
  STB "$msc.TargetPath := `".Models.Model.RX`"" | Out-Null
  STB "$msc.ServerPort := $port" | Out-Null
  STB "$msc.M_StartServer" | Out-Null
  Write-Host "[B] $(STB "->string; return $msc.LastError")"

  # ----- Sender (A): source frame with params + connector, start client, send -----
  $abuild = @'
if existsObject(".Models.Model.TX") then str_to_obj(".Models.Model.TX").deleteObject end
var src:object := .MaterialFlow.Frame.derive(.Models.Model,"TX")
var s1:object := .MaterialFlow.Station.derive(src,"M1")
var s2:object := .MaterialFlow.Station.derive(src,"M2")
s1.Coordinate3D := [2,-3,0]
s2.Coordinate3D := [6,-3,0]
s1.ProcTime := 1:20
s1.SetupTime := 0:15
s1.ObjectAngle := 90
s1.createAttr("Line","string"); s1.setAttrValue(s1.getAttrNo("Line"),"PressShop")
.MaterialFlow.Connector.connect(s1,s2)
-- a Method with real source
var mt:object := .InformationFlow.&Method.derive(src,"Calc")
mt.Coordinate3D := [2,-6,0]
mt.Program := "->integer\
return 6 * 7"
-- a control method on M1 referencing Calc (must rebase to the copy's Calc on the receiver)
s1.EntranceCtrl := mt
-- a DataTable with structure + cells
var dt:object := .InformationFlow.DataTable.derive(src,"Tab")
dt.Coordinate3D := [6,-6,0]
dt.ColumnIndex := true
dt.RowIndex := true
dt.setDataType(1,"string")
dt.setDataType(2,"integer")
dt[1,1] := "alpha"; dt[2,1] := 11
dt[1,2] := "beta";  dt[2,2] := 22
'@
  STA $abuild | Out-Null
  STA "$msc.SourcePath := `".Models.Model.TX`"" | Out-Null
  STA "$msc.ServerHost := `"127.0.0.1`"" | Out-Null
  STA "$msc.ServerPort := $port" | Out-Null
  STA "$msc.M_StartClient" | Out-Null
  Write-Host "[A] $(STA "->string; return $msc.LastError")"
  Start-Sleep -Milliseconds 600
  STA "$msc.M_Send" | Out-Null
  Write-Host "[A] $(STA "->string; return $msc.LastError")"

  # ----- poll B for the received/rebuilt objects -----
  $nodes = 0
  for ($i=0; $i -lt 25; $i++) {
    Start-Sleep -Milliseconds 300
    $nodes = [int](STB '->integer; if not existsObject(".Models.Model.RX") then return -1 end; return .Models.Model.RX.TX.NumNodes')
    if ($nodes -ge 5) { break }
  }
  Write-Host "[B] $(STB "->string; return $msc.LastError")"
  Write-Host "----------------------------------------"
  Write-Host "[verify B] RX nodes (expect 5 = M1,M2,connector,Calc,Tab): $nodes"
  $m1 = STB '->boolean; return existsObject(".Models.Model.RX.TX.M1")'
  $m2 = STB '->boolean; return existsObject(".Models.Model.RX.TX.M2")'
  $line = STB '->string; if not existsObject(".Models.Model.RX.TX.M1") then return "?" end; var o:=str_to_obj(".Models.Model.RX.TX.M1"); if not o.hasAttribute("Line") then return "no-attr" end; return o.Line'
  $proc = STB '->string; if not existsObject(".Models.Model.RX.TX.M1") then return "?" end; return to_str(str_to_obj(".Models.Model.RX.TX.M1").ProcTime)'
  $setup= STB '->string; if not existsObject(".Models.Model.RX.TX.M1") then return "?" end; return to_str(str_to_obj(".Models.Model.RX.TX.M1").SetupTime)'
  $succ = STB '->integer; if not existsObject(".Models.Model.RX.TX.M1") then return -1 end; return str_to_obj(".Models.Model.RX.TX.M1").NumSucc'
  $coord= STB '->string; if not existsObject(".Models.Model.RX.TX.M2") then return "?" end; return to_str(str_to_obj(".Models.Model.RX.TX.M2").Coordinate3D)'
  $angle= STB '->real; if not existsObject(".Models.Model.RX.TX.M1") then return -1 end; return str_to_obj(".Models.Model.RX.TX.M1").ObjectAngle'
  $entrc= STB '->string; if not existsObject(".Models.Model.RX.TX.M1") then return "?" end; return to_str(str_to_obj(".Models.Model.RX.TX.M1").getAttribute("EntranceCtrl"))'
  Write-Host "[verify B] M1=$m1 M2=$m2"
  Write-Host "[verify B] M1.Line (user attr, expect PressShop): $line"
  Write-Host "[verify B] M1.ProcTime (expect 1:20): $proc    M1.SetupTime (expect 15): $setup"
  Write-Host "[verify B] M1.NumSucc (expect 1, connector): $succ   M2.Coordinate3D (expect [6,-3,0]): $coord"
  Write-Host "[verify B] M1.ObjectAngle (rotation, expect 90): $angle"
  Write-Host "[verify B] M1.EntranceCtrl (expect .Models.Model.RX.TX.Calc, rebased): $entrc"

  # ----- Method copied with source? -----
  $hasCalc = STB '->boolean; return existsObject(".Models.Model.RX.TX.Calc")'
  $calcRun = STB '->integer; if not existsObject(".Models.Model.RX.TX.Calc") then return -1 end; return .Models.Model.RX.TX.Calc'
  $calcCo  = STB '->string; if not existsObject(".Models.Model.RX.TX.Calc") then return "?" end; return to_str(.Models.Model.RX.TX.&Calc.Coordinate3D)'
  Write-Host "[verify B] Calc method exists=$hasCalc  runs (expect 42)=$calcRun  coord (expect [2,-6,0])=$calcCo"

  # ----- DataTable copied with structure + cells? -----
  $hasTab = STB '->boolean; return existsObject(".Models.Model.RX.TX.Tab")'
  $c11 = STB '->string; if not existsObject(".Models.Model.RX.TX.Tab") then return "?" end; return to_str(.Models.Model.RX.TX.Tab[1,1])'
  $c21 = STB '->string; if not existsObject(".Models.Model.RX.TX.Tab") then return "?" end; return to_str(.Models.Model.RX.TX.Tab[2,1])'
  $c22 = STB '->string; if not existsObject(".Models.Model.RX.TX.Tab") then return "?" end; return to_str(.Models.Model.RX.TX.Tab[2,2])'
  $dty = STB '->string; if not existsObject(".Models.Model.RX.TX.Tab") then return "?" end; return .Models.Model.RX.TX.Tab.getDataType(2)'
  Write-Host "[verify B] Tab exists=$hasTab  [1,1] (expect alpha)=$c11  [2,1] (expect 11)=$c21  [2,2] (expect 22)=$c22  col2 type (expect integer)=$dty"

  STA "$msc.M_Stop" | Out-Null; STB "$msc.M_Stop" | Out-Null

  $ok = ($m1 -eq $true) -and ($m2 -eq $true) -and ($line -eq "PressShop") -and ($proc -match '1:20') -and ([int]$succ -ge 1) -and ($nodes -ge 5) `
        -and ($hasCalc -eq $true) -and ([int]$calcRun -eq 42) -and ($calcCo -match '\[2,\s*-6,\s*0\]') `
        -and ($hasTab -eq $true) -and ($c11 -eq "alpha") -and ($c21 -match '11') -and ($c22 -match '22') -and ($dty -match 'integer') `
        -and ([int]$angle -eq 90) -and ($entrc -eq ".Models.Model.RX.TX.Calc")
  if ($ok) { Write-Host "RESULT: PASS - objects + Method(source) + DataTable(structure+cells) copied across two instances via socket string serialization" }
  else     { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $a.CloseModel() } catch {}; try { $a.Quit() } catch {}
  try { $b.CloseModel() } catch {}; try { $b.Quit() } catch {}
}
