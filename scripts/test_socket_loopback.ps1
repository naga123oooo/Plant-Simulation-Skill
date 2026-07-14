# Socket loopback test for ModelSyncCopy.
# Server + client both on 127.0.0.1 in ONE instance. Client sends the serialized
# source frame; server callback (M_OnReceive) rebuilds it into the target frame.
$ErrorActionPreference = "Stop"
$model = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc   = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ return $rc.ExecuteSimTalk($c) }

try {
  $rc.LoadModel($model)
  Write-Host "[sock] model loaded"

  $build = @'
if existsObject(".Models.Model.MSC_Src") then str_to_obj(".Models.Model.MSC_Src").deleteObject end
if existsObject(".Models.Model.MSC_Dst") then str_to_obj(".Models.Model.MSC_Dst").deleteObject end
var src:object := .MaterialFlow.Frame.derive(.Models.Model,"MSC_Src")
.MaterialFlow.Frame.derive(.Models.Model,"MSC_Dst")
var s1:object := .MaterialFlow.Station.derive(src,"St1")
var s2:object := .MaterialFlow.Station.derive(src,"St2")
s1.Coordinate3D := [1,-2,0]
s2.Coordinate3D := [3,-4,0]
s1.createAttr("MyTag","string"); s1.setAttrValue(s1.getAttrNo("MyTag"),"sockhello")
.MaterialFlow.Connector.connect(s1,s2)
'@
  ST $build | Out-Null
  ST "$msc.SourcePath := `".Models.Model.MSC_Src`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model.MSC_Dst`"" | Out-Null
  ST "$msc.ServerPort := 30017" | Out-Null

  ST "$msc.M_StartServer" | Out-Null
  Write-Host "[sock] start server: $(ST "->string; return $msc.LastError")"
  Start-Sleep -Milliseconds 400
  ST "$msc.M_StartClient" | Out-Null
  Write-Host "[sock] start client: $(ST "->string; return $msc.LastError")"
  Start-Sleep -Milliseconds 600
  Write-Host "[sock] server On=$(ST "->boolean; return $msc.SocketServer.On")  client On=$(ST "->boolean; return $msc.SocketClient.On")"

  ST "$msc.M_Send" | Out-Null
  Write-Host "[sock] send: $(ST "->string; return $msc.LastError")"

  # poll for the async receive callback to land
  $nodes = 0
  for ($i=0; $i -lt 20; $i++) {
    Start-Sleep -Milliseconds 300
    $nodes = [int](ST '->integer; if not existsObject(".Models.Model.MSC_Dst") then return -1 end; return .Models.Model.MSC_Dst.MSC_Src.NumNodes')
    if ($nodes -ge 3) { break }
  }
  Write-Host "[sock] dst nodes after send (expect 3): $nodes"
  Write-Host "[sock] LastError: $(ST "->string; return $msc.LastError")"
  $tag = ST '->string; if not existsObject(".Models.Model.MSC_Dst.MSC_Src.St1") then return "no-st1" end; var o:=str_to_obj(".Models.Model.MSC_Dst.MSC_Src.St1"); if not o.hasAttribute("MyTag") then return "no-attr" end; return o.MyTag'
  Write-Host "[sock] dst St1.MyTag (expect sockhello): $tag"

  ST "$msc.M_Stop" | Out-Null
  if ($nodes -ge 3 -and $tag -eq "sockhello") { Write-Host "RESULT: PASS" } else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"
  Write-Host "[sock] ERROR: $($_.Exception.Message)"
  try { ST "$msc.M_Stop" } catch {}
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
}
