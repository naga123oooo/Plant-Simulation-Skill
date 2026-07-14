# Phase 4: PythonModule coverage. AIBot has a PythonModule (Py_SendRequest) whose generic-else
# attribute walk used to ABORT M_BuildNodes (payload truncated to 145 chars). With the dedicated
# Q-record case, the whole AIBot frame should clone: methods, variables, dialogs, AND the Python source.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  $plen = [int](ST "->integer; return strLen($msc.M_BuildFrame(.ModelAssistants.AIBot))")
  Write-Host "[AIBot] payload length now = $plen (was 145 = truncated)"

  ST 'if existsObject(".Models.Model.AIBot") then str_to_obj(".Models.Model.AIBot").deleteObject end' | Out-Null
  ST "$msc.SourcePath := `".ModelAssistants.AIBot`"" | Out-Null
  ST "$msc.TargetPath := `".Models.Model`"" | Out-Null
  ST "$msc.OnCollision := `"overwrite`"" | Out-Null
  ST "$msc.M_Copy" | Out-Null
  ST "$msc.M_Paste" | Out-Null
  $status = ST "->string; return $msc.LastError"
  Write-Host "[AIBot] $status"

  $cp = ".Models.Model.AIBot"
  $nodes = ST "->integer; if not existsObject(`"$cp`") then return -1 end; return $cp.NumNodes"
  $hasM  = ST "->boolean; return existsObject(`"$cp.M_SendRequest`")"
  $mSrc  = ST "->boolean; if not existsObject(`"$cp.M_SendRequest`") then return false end; return strLPos(`"Py_SendRequest`", $cp.&M_SendRequest.Program) > 0"
  $hasV  = ST "->boolean; return existsObject(`"$cp.InputText`")"
  $hasDlg= ST "->boolean; return existsObject(`"$cp.Dialog`")"
  $hasPy = ST "->boolean; return existsObject(`"$cp.Py_SendRequest`")"
  $pyIcn = ST "->string; if not existsObject(`"$cp.Py_SendRequest`") then return `"absent`" end; return $cp.Py_SendRequest.InternalClassName"
  $srcPyLen = [int](ST "->integer; return strLen(.ModelAssistants.AIBot.Py_SendRequest.PythonCode)")
  $cpPyLen  = [int](ST "->integer; if not existsObject(`"$cp.Py_SendRequest`") then return -1 end; return strLen($cp.Py_SendRequest.PythonCode)")
  Write-Host "[verify] nodes=$nodes (src 9)  M_SendRequest=$hasM (src ok=$mSrc)  InputText=$hasV  Dialog=$hasDlg"
  Write-Host "[verify] Py_SendRequest=$hasPy  ICN=$pyIcn  PythonCode len src=$srcPyLen copy=$cpPyLen"

  $ok = ($plen -gt 1000) -and ([int]$nodes -ge 8) -and ($hasM -eq "True") -and ($mSrc -eq "True") -and ($hasV -eq "True") `
        -and ($hasDlg -eq "True") -and ($hasPy -eq "True") -and ($pyIcn -eq "PythonModule") -and ($cpPyLen -eq $srcPyLen) -and ($srcPyLen -gt 0)
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - AIBot fully cloned incl. PythonModule + PythonCode (generic-else abort fixed)" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
