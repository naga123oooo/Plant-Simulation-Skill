# Prove the socket assistant-copy mechanism cleanly: a mini-assistant (a frame with a
# Variable and a Method that uses it) is serialized to a string, sent over a socket to a
# second process, rebuilt, and the COPIED METHOD is executed there - returning the right value.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$port = 30066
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

  # A: build a mini-assistant: frame Mini { Variable Factor=10 ; Method Calc -> Factor*5 }
  $mk = @'
if existsObject(".Models.Model.Mini") then str_to_obj(".Models.Model.Mini").deleteObject end
var fr:object := .MaterialFlow.Frame.derive(.Models.Model,"Mini")
.InformationFlow.&Variable.derive(fr,"Factor")
fr.&Factor.DataType := "integer"
fr.Factor := 10
.InformationFlow.&Method.derive(fr,"Calc")
fr.&Calc.Program := to_str("->integer", strChr(10), "return current.Factor * 5")
'@
  STA $mk | Out-Null
  Write-Host "[A] mini built; Calc() locally = $($a.ExecuteSimTalk('->integer; return .Models.Model.Mini.Calc'))  (expect 50)"

  # B receiver: parent = .Models.Model ; start server
  STB 'if existsObject(".Models.Model.Mini") then str_to_obj(".Models.Model.Mini").deleteObject end' | Out-Null
  STB "$msc.TargetPath := `".Models.Model`"" | Out-Null
  STB "$msc.ServerPort := $port" | Out-Null
  STB "$msc.M_StartServer" | Out-Null
  Write-Host "[B] $(STB "->string; return $msc.LastError")"

  # A sender: send assistant Mini
  STA "$msc.SourcePath := `".Models.Model.Mini`"" | Out-Null
  STA "$msc.ServerHost := `"127.0.0.1`"" | Out-Null
  STA "$msc.ServerPort := $port" | Out-Null
  STA "$msc.M_StartClient" | Out-Null
  Start-Sleep -Milliseconds 600
  STA "$msc.M_Send" | Out-Null
  Write-Host "[A] $(STA "->string; return $msc.LastError")"

  $has = $false
  for ($i=0; $i -lt 25; $i++) { Start-Sleep -Milliseconds 300; if ($b.ExecuteSimTalk('->boolean; return existsObject(".Models.Model.Mini.Calc")')) { $has=$true; break } }
  Write-Host "[B] $(STB "->string; return $msc.LastError")"
  Write-Host "----------------------------------------"
  $factor = $b.ExecuteSimTalk('->integer; if not existsObject(".Models.Model.Mini.Factor") then return -1 end; return .Models.Model.Mini.Factor')
  $calc   = $b.ExecuteSimTalk('->integer; if not existsObject(".Models.Model.Mini.Calc") then return -999 end; return .Models.Model.Mini.Calc')
  Write-Host "[verify B] Mini.Factor (expect 10): $factor"
  Write-Host "[verify B] COPIED Mini.Calc() executed in B (expect 50): $calc"

  STA "$msc.M_Stop" | Out-Null; STB "$msc.M_Stop" | Out-Null
  if (($factor -eq 10) -and ($calc -eq 50)) { Write-Host "RESULT: PASS - assistant (method source + variable) copied over socket; copied method runs in the new instance" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $a.CloseModel() } catch {}; try { $a.Quit() } catch {}
  try { $b.CloseModel() } catch {}; try { $b.Quit() } catch {}
}
