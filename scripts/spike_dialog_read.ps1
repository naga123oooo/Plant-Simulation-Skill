# SPIKE: can SimTalk ENUMERATE an existing dialog's elements at runtime?
# If any of these work, mechanism B (pure declarative rebuild via Dialog.create*) is viable & lossless.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  $d = ".ModelAssistants.ModelSyncCopy.DialogModelSyncCopy"
  Write-Host "=== element-count / enumeration probes on $d ==="
  foreach($p in @("NumElements","numElements","ElementCount","NumberOfElements","getNumberOfElements",
                  "NumControls","NumChildren","NumNodes","NumAttr")){
    Write-Host ("{0,-22} = {1}" -f $p, (ST "->string; return to_str($d.$p)"))
  }
  Write-Host "=== indexed accessors (element 1) ==="
  foreach($p in @("element(1)","getElement(1)","getElementName(1)","getElementType(1)",
                  "control(1)","getControl(1)","node(1)","childNo(1)","getValue(1)","getCaption(1)")){
    Write-Host ("{0,-22} = {1}" -f $p, (ST "->string; return to_str($d.$p)"))
  }
  Write-Host "=== known-name reads (we KNOW SrcEdit/Src_txt exist) ==="
  Write-Host ("getValue(SrcEdit)     = {0}" -f (ST "->string; return to_str($d.getValue(`"SrcEdit`"))"))
  foreach($p in @("getCaption","getElementType","getType","getRect","getDataType","hasElement","existsElement")){
    Write-Host ("{0,-22}(Src_txt) = {1}" -f $p, (ST "->string; return to_str($d.$p(`"Src_txt`"))"))
  }
  Write-Host "=== does the dialog expose attributes listing elements? ==="
  Write-Host ("NumAttr               = {0}" -f (ST "->integer; return $d.NumAttr"))
  Write-Host ("attr names            = {0}" -f (ST "->string; var s:string:=`"`"; for var i:=1 to $d.NumAttr; s:=to_str(s,$d.getAttrName(i),`",`"); next; return s"))
} catch { Write-Host "EXCEPTION: $($_.Exception.Message)" }
finally { try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {} }
