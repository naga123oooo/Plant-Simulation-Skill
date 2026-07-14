# PASS/FAIL test for ExampleModel.psfm - a small-parts assembly line built entirely
# from scratch as .psfm YAML (no ModelAssistant, no copy/paste). Asserts the
# engineering features: conveyor geometry, a conveyor entry sensor, inter-object
# control methods (entrance counter + exit routing to scrap), and a live output chart.
$ErrorActionPreference = "Stop"
$Model  = "D:\Plant Simulation Skill\models\ExampleModel.psfm\`$.spp"
$ProgID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"

Get-Process -Name "PlantSimulation*" -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 400
$rc = New-Object -ComObject $ProgID
$rc.SetNoMessageBox($true); $rc.SetVisible($false)
$rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }

try {
  $rc.LoadModel($Model)

  # topology: main line wired Source_Parts ... -> Drain ; Assembly fed by 2 lines
  $path = ST '->string; var o:object := .Models.Model.Source_Parts; var s:string := o.Name; var n:integer := 0; while o.NumSucc >= 1 and n < 20; o := o.succ(1); s := to_str(s, ">", o.Name); n += 1; end; return s'
  $topoOK  = ($path -eq "Source_Parts>Conv1>MS1>MS2>MS3>Buffer1>Assembly>MS4>MS5>Conv2>Drain")
  $asmPred = [int](ST '->integer; return .Models.Model.Assembly.NumPred')

  # run one simulated day
  ST '->boolean; .Models.Model.EventController.Realtime := false; .Models.Model.EventController.End := str_to_time("24:00:00"); return true' | Out-Null
  $rc.StartSimulation('.Models.Model.EventController')
  $n=0; while ($rc.IsSimulationRunning() -and $n -lt 400) { Start-Sleep -Milliseconds 500; $n++ }
  $ended = -not $rc.IsSimulationRunning()

  $convLen  = ST '->string; return to_str(.Models.Model.Conv1.Length)'        # conveyor geometry
  $sensor   = [int](ST '->integer; return .Models.Model.SensorCount')          # conveyor entry sensor control
  $assembled= [int](ST '->integer; return .Models.Model.AssembledCount')       # Assembly EntranceCtrl
  $scrap    = [int](ST '->integer; return .Models.Model.ScrapCount')           # MS5 ExitCtrl routing
  $chartRows= [int](ST '->integer; return .Models.Model.UtilData.YDim')        # output chart data
  $drain    = [int](ST '->integer; return .Models.Model.Drain.StatNumIn')

  $ok = $topoOK -and ($asmPred -eq 2) -and $ended -and ($convLen -match "10") `
        -and ($sensor -gt 100) -and ($assembled -gt 100) -and ($scrap -gt 0) `
        -and ($chartRows -ge 6) -and ($drain -gt 100)

  Write-Host "topology     : $path"
  Write-Host "assembly pred: $asmPred (expect 2)"
  Write-Host "conveyor len : $convLen (expect 10)"
  Write-Host "entry sensor : SensorCount=$sensor"
  Write-Host "ctrl entrance: AssembledCount=$assembled"
  Write-Host "ctrl routing : ScrapCount=$scrap"
  Write-Host "output chart : UtilData rows=$chartRows"
  Write-Host "throughput   : Drain=$drain  Scrap=$scrap"
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - line + conveyor geometry + entry sensor + 2 control methods + live chart all work; $drain units/day" }
  else     { Write-Host "RESULT: FAIL - topo=$topoOK pred=$asmPred ended=$ended len=$convLen sensor=$sensor asm=$assembled scrap=$scrap chart=$chartRows drain=$drain" }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
}
