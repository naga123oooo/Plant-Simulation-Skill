# Version-gated dialog transfer: the MSCF header now carries the source Plant version (field 4).
# A dialog is duplicated only when target version >= source version; if the source is NEWER than the
# target, the dialog is skipped (a lower Plant can't safely accept a higher-version dialog object).
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$msc  = ".ModelAssistants.ModelSyncCopy"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false); $rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }
try {
  $rc.LoadModel($psfm)
  $localVer = [int](ST "->integer; return version")
  Write-Host "[env] local Plant version = $localVer"

  # header now carries the source version?
  $hdrVer = ST "->string; var p:string := $msc.M_BuildFrame(.ModelAssistants.Namer); var h:string[] := $msc.M_Split($msc.M_Split(p, strChr(2))[1], strChr(1)); if h.Dim < 4 then return `"none`" end; return h[4]"
  Write-Host "[build] MSCF header source version field = $hdrVer (expect $localVer)"

  # craft two payloads with a single Y(dialog) record, differing only in source version
  $mkApply = @'
->string
var FS:string := strChr(1)
var RS:string := strChr(2)
if existsObject(".Models.Model.VLOW") then str_to_obj(".Models.Model.VLOW").deleteObject end
if existsObject(".Models.Model.VHIGH") then str_to_obj(".Models.Model.VHIGH").deleteObject end
-- LOW source version (1) -> target(local) >= source -> dialog SHOULD copy
var pLow:string := to_str("MSCF", FS, "v1", FS, "VLOW", FS, "1", RS, "Y", FS, "", FS, "DlgX", FS, ".ModelAssistants.Namer.DialogNamer")
.ModelAssistants.ModelSyncCopy.M_ApplyFrame(pLow, .Models.Model)
var sLow:string := .ModelAssistants.ModelSyncCopy.LastSummary
-- HIGH source version (99999999) -> target < source -> dialog SHOULD be skipped
var pHigh:string := to_str("MSCF", FS, "v1", FS, "VHIGH", FS, "99999999", RS, "Y", FS, "", FS, "DlgX", FS, ".ModelAssistants.Namer.DialogNamer")
.ModelAssistants.ModelSyncCopy.M_ApplyFrame(pHigh, .Models.Model)
var sHigh:string := .ModelAssistants.ModelSyncCopy.LastSummary
return to_str("LOW:[", sLow, "]  HIGH:[", sHigh, "]")
'@
  Write-Host "[apply] $(ST $mkApply)"
  $lowHasDlg  = ST '->boolean; return existsObject(".Models.Model.VLOW.DlgX")'
  $highHasDlg = ST '->boolean; return existsObject(".Models.Model.VHIGH.DlgX")'
  Write-Host "[verify] target>=source (LOW src): dialog present = $lowHasDlg (expect True)"
  Write-Host "[verify] target<source  (HIGH src): dialog present = $highHasDlg (expect False = skipped)"

  # cross-version attribute tolerance: a standard attr the target version lacks must be skipped
  # harmlessly (executeSilent guard) while valid attrs still apply.
  $mkTol = @'
->string
var FS:string := strChr(1)
var RS:string := strChr(2)
if existsObject(".Models.Model.VTOL") then str_to_obj(".Models.Model.VTOL").deleteObject end
var pay:string := to_str("MSCF", FS, "v1", FS, "VTOL", FS, to_str(version),
    RS, "O", FS, "", FS, ".MaterialFlow.Station", FS, "S1", FS, "1", FS, "-2", FS, "0",
    RS, "P", FS, "", FS, "S1", FS, "ProcTime", FS, "time", FS, "0", FS, "90",
    RS, "P", FS, "", FS, "S1", FS, "NoSuchAttr_v99", FS, "real", FS, "0", FS, "3.5",
    RS, "P", FS, "", FS, "S1", FS, "MyTag", FS, "string", FS, "1", FS, "hello")
.ModelAssistants.ModelSyncCopy.M_ApplyFrame(pay, .Models.Model)
return "ok"
'@
  ST $mkTol | Out-Null
  $tolProc = ST '->string; if not existsObject(".Models.Model.VTOL.S1") then return "?" end; return to_str(.Models.Model.VTOL.S1.ProcTime)'
  $tolTag  = ST '->string; if not existsObject(".Models.Model.VTOL.S1") then return "?" end; if not .Models.Model.VTOL.S1.hasAttribute("MyTag") then return "no-attr" end; return .Models.Model.VTOL.S1.MyTag'
  $tolNo   = ST '->boolean; if not existsObject(".Models.Model.VTOL.S1") then return true end; return .Models.Model.VTOL.S1.hasAttribute("NoSuchAttr_v99")'
  Write-Host "[verify] attr tolerance: ProcTime=$tolProc (expect 1:30)  MyTag=$tolTag (expect hello)  unknown-attr-present=$tolNo (expect False)"

  $ok = ($hdrVer -eq "$localVer") -and ($lowHasDlg -eq "True") -and ($highHasDlg -eq "False") `
        -and ($tolProc -match "1:30") -and ($tolTag -eq "hello") -and ($tolNo -eq "False")
  Write-Host "----------------------------------------"
  if ($ok) { Write-Host "RESULT: PASS - version in header; dialog gated (>=copies, <skips); cross-version attribute tolerance (unknown attrs skipped, valid applied)" }
  else { Write-Host "RESULT: FAIL" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}; try { $rc.Quit() } catch {}
}
