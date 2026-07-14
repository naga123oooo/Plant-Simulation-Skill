# Runs BOTH the source Assembly1 and the hand-built ExampleModel for one simulated day
# and prints their KPIs side by side, to verify ExampleModel behaves like a real line.
$ErrorActionPreference = "Stop"
$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"

function RunModel($path, $frame, $drainName) {
  Get-Process -Name "PlantSimulation*" -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
  Start-Sleep -Milliseconds 600
  $rc = New-Object -ComObject $ProgID
  $rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
  try { $rc.SetTrustModels($true) } catch {}
  function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
  $res = @{}
  try {
    $rc.LoadModel($path)
    $res.nodes = ST "->integer; return $frame.NumNodes"
    ST "->boolean; $frame.EventController.Realtime := false; $frame.EventController.End := str_to_time(`"24:00:00`"); return true" | Out-Null
    $rc.StartSimulation("$frame.EventController")
    $n=0; while ($rc.IsSimulationRunning() -and $n -lt 400) { Start-Sleep -Milliseconds 500; $n++ }
    $res.simtime = ST "->string; return to_str($frame.EventController.SimTime)"
    $res.drain = ST "->integer; if existsObject(`"$frame.$drainName`") then return $frame.$drainName.StatNumIn else return -1 end"
  } catch { $res.err = $_.Exception.Message }
  finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}; [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null }
  return $res
}

Write-Host "Running source Small Parts Production / Assembly1 (1 day)..."
$src = RunModel 'D:\Plant Simulation Skill\models\Small Parts Production.psfm\$.spp' '.Models.Assembly1' 'Drain'
Write-Host "Running hand-built ExampleModel (1 day)..."
$ex  = RunModel 'D:\Plant Simulation Skill\models\ExampleModel.psfm\$.spp' '.Models.Model' 'Drain'

Write-Host ""
Write-Host "============================ COMPARISON ============================"
Write-Host ("{0,-26}{1,-22}{2}" -f "metric", "Assembly1 (source)", "ExampleModel (built)")
Write-Host ("{0,-26}{1,-22}{2}" -f "objects (top frame)", $src.nodes, $ex.nodes)
Write-Host ("{0,-26}{1,-22}{2}" -f "simulated time", $src.simtime, $ex.simtime)
Write-Host ("{0,-26}{1,-22}{2}" -f "Drain throughput / day", $src.drain, $ex.drain)
Write-Host "==================================================================="
if ($src.err) { Write-Host "source error: $($src.err)" }
if ($ex.err)  { Write-Host "example error: $($ex.err)" }
