# SPIKE v3: find the copy/move API (to wrap a dialog in a frame) + validate frame writeObject round-trip.
# Paths are backslash-escaped for SimTalk literals via .Replace('\','\\').
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$ff = Join-Path $env:TEMP "msc_wrap.psobj"
$ffE = $ff.Replace('\','\\')
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  Remove-Item $ff -ErrorAction SilentlyContinue
  # fresh frames + a station + a dialog source
  ST 'if existsObject(".Models.Model.Wrap") then str_to_obj(".Models.Model.Wrap").deleteObject end; .MaterialFlow.Frame.derive(.Models.Model,"Wrap")' | Out-Null
  ST 'if existsObject(".Models.Model.S0") then str_to_obj(".Models.Model.S0").deleteObject end; .MaterialFlow.Station.derive(.Models.Model,"S0")' | Out-Null

  Write-Host "(A) frame writeObject (escaped path): $(ST "->boolean; return .ModelAssistants.Namer.writeObject(`"$ffE`")")  size=$((Get-Item $ff -ErrorAction SilentlyContinue).Length)"

  Write-Host "--- copy/move API probes (move a Station S0 into Wrap) ---"
  Write-Host "moveObject(S0,Wrap)             : $(ST '.Models.Model.S0.moveObject(.Models.Model.Wrap)')   exists Wrap.S0=$(ST '->boolean; return existsObject(".Models.Model.Wrap.S0")')"
  ST 'if not existsObject(".Models.Model.S1") then .MaterialFlow.Station.derive(.Models.Model,"S1") end' | Out-Null
  Write-Host "S1.move(Wrap)                   : $(ST '.Models.Model.S1.move(.Models.Model.Wrap)')   exists Wrap.S1=$(ST '->boolean; return existsObject(".Models.Model.Wrap.S1")')"
  ST 'if not existsObject(".Models.Model.S2") then .MaterialFlow.Station.derive(.Models.Model,"S2") end' | Out-Null
  Write-Host "Wrap.moveNetwork? S2.moveToFrame: $(ST '.Models.Model.S2.moveToFrame(.Models.Model.Wrap)')   exists Wrap.S2=$(ST '->boolean; return existsObject(".Models.Model.Wrap.S2")')"
  Write-Host "Wrap.copyObjects(MakeArray(S0)) : $(ST '->string; return to_str(.Models.Model.Wrap.copyObjects(MakeArray(.Models.Model.S0)))')"
  Write-Host "duplicate station S0->Wrap.DUP  : $(ST '.Models.Model.S0.duplicate(.Models.Model.Wrap,"DUP")')   exists Wrap.DUP=$(ST '->boolean; return existsObject(".Models.Model.Wrap.DUP")')"

  Write-Host "--- dialog-specific: duplicate the DialogNamer into Wrap ---"
  Write-Host "DialogNamer.duplicate(Wrap,DN)  : $(ST '.ModelAssistants.Namer.DialogNamer.duplicate(.Models.Model.Wrap,"DN")')"
  Write-Host "  exists Wrap.DN               : $(ST '->boolean; return existsObject(".Models.Model.Wrap.DN")')"
  Write-Host "  Wrap.DN callback present     : $(ST '->boolean; if not existsObject(".Models.Model.Wrap.DN") then return false end; return strLen(.Models.Model.Wrap.DN.getAttribute("callback")) > 0')"
  Write-Host "  final Wrap children          : $(ST '->string; var s:string := ""
for var i := 1 to .Models.Model.Wrap.NumNodes
    s := to_str(s, .Models.Model.Wrap.node(i).Name, ":", .Models.Model.Wrap.node(i).InternalClassName, ", ")
next
return s')"
} catch { Write-Host "EXCEPTION: $($_.Exception.Message)" }
finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {} }
