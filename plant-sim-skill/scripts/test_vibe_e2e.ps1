# End-to-end proof for a from-scratch .psfm model: it loads, the source reaches the
# drain through the wiring graph, and a simulated day produces real throughput.
# Portable — point it at any model built with scaffold_model.ps1 + authored YAML.
#
# Usage:
#   powershell -File test_vibe_e2e.ps1 -Model "D:\work\MyLine.psfm\`$.spp" -Source Source -Drain Drain
#   powershell -File test_vibe_e2e.ps1 -Model "..." -Frame ".Models.Model" -Source Source_Parts -Drain Drain -MinThroughput 50
param(
  [Parameter(Mandatory = $true)][string]$Model,
  [string]$Frame   = ".Models.Model",
  [string]$Source  = "Source",
  [string]$Drain   = "Drain",
  [int]$MinThroughput = 1,
  [string]$EndTime = "24:00:00",
  [string]$ProgID  = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
)

$ErrorActionPreference = "Stop"

Get-Process -Name "PlantSimulation*" -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch {} }
Start-Sleep -Milliseconds 400
$rc = New-Object -ComObject $ProgID
$rc.SetNoMessageBox($true); $rc.SetVisible($false)
$rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }

try {
  $rc.LoadModel($Model)

  # 1) Topology: can we walk from the source to the named drain via succ(1..n)?
  $reach = ST "->string; var o:object := $Frame.$Source; var s:string := o.Name; var n:integer := 0; while o.NumSucc >= 1 and n < 50; o := o.succ(1); s := to_str(s, `">`", o.Name); n += 1; if o.Name = `"$Drain`" then n := 999 end; end; return s"
  $reachOK = ($reach -match (">{0}$" -f [regex]::Escape($Drain))) -or ($reach -match (">{0}>" -f [regex]::Escape($Drain)))

  # 2) Run one simulated day.
  ST "->boolean; $Frame.EventController.Realtime := false; $Frame.EventController.End := str_to_time(`"$EndTime`"); return true" | Out-Null
  $rc.StartSimulation("$Frame.EventController")
  $n = 0; while ($rc.IsSimulationRunning() -and $n -lt 600) { Start-Sleep -Milliseconds 500; $n++ }
  $ended = -not $rc.IsSimulationRunning()

  # 3) Throughput at the drain.
  $thru = [int](ST "->integer; return $Frame.$Drain.StatNumIn")

  $ok = $reachOK -and $ended -and ($thru -ge $MinThroughput)

  Write-Host "path       : $reach"
  Write-Host "reaches    : $Drain -> $reachOK"
  Write-Host "ended      : $ended"
  Write-Host "throughput : $Drain.StatNumIn = $thru (min $MinThroughput)"
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - model wired source->drain and produced $thru units/day"; $exit = 0 }
  else     { Write-Host "RESULT: FAIL - reach=$reachOK ended=$ended thru=$thru"; $exit = 1 }
} catch {
  Write-Host "RESULT: FAIL (exception) - $($_.Exception.Message)"; $exit = 1
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
  [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rc) | Out-Null
}
exit $exit
