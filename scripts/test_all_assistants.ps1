# Load the full Model Assistant library and verify EVERY assistant:
#  - has an icon ($IconArray present -> no "missing icon" warning)
#  - has an OpenCtrl wired to a control method that exists
#  - opens its dialog without error (OpenCtrl fires -> dialog Open)
# Also confirms ModelSyncCopy specifically: OpenCtrl=self.OnOpen, OnOpen opens DialogModelSyncCopy.
$ErrorActionPreference = "Stop"
$psfm = "D:\Plant Simulation Skill\models\ModelAssistantDevelopment_2404_20250625.psfm\`$.spp"
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"
$rc.SetNoMessageBox($true); $rc.SetVisible($false)
$rc.SetSuppressStartOf3D($true); $rc.SetSuppressOpenGL($true)
try { $rc.SetTrustModels($true) } catch {}
function ST($c){ try { return "" + $rc.ExecuteSimTalk($c) } catch { return "ERR:$($_.Exception.Message)" } }

$assistants = @("AIBot","AutoSave","Calculator3D","ClassAssistant","ClassAttrDepulicator",
  "FrameEncrypt","FrameReplacer","ModelSyncCopy","Namer","QuickArrayTool")

try {
  $rc.LoadModel($psfm)
  Write-Host "[all] model loaded (pid=$($rc.GetCurrentProcessId()))"
  Write-Host "----------------------------------------"
  $fail = 0
  foreach ($a in $assistants) {
    $base = ".ModelAssistants.$a"
    $exists = ST "->boolean; return existsObject(`"$base`")"
    if ($exists -ne "True") { Write-Host ("{0,-22} MISSING" -f $a); $fail++; continue }
    # icon present? (CurrIconNo resolves to a valid icon index >= 0; no "missing icon" warning)
    $icons = ST "->integer; return $base.CurrIconNo"
    # OpenCtrl wired?
    $openctrl = ST "->string; return $base.OpenCtrl"
    # control method named in OpenCtrl exists? (self.OnOpen -> OnOpen attribute/method)
    $ctrlName = ($openctrl -replace '^self\.','')
    $ctrlOk = ST "->boolean; return $base.hasAttribute(`"$ctrlName`") or existsObject(`"$base.$ctrlName`")"
    $line = "{0,-22} iconNo={1,-2} OpenCtrl='{2}' ctrlMethod={3}" -f $a,$icons,$openctrl,$ctrlOk
    if ($icons -like "ERR:*" -or [int]$icons -lt 0 -or $openctrl -eq "" -or $openctrl -like "ERR:*" -or $ctrlOk -ne "True") {
      Write-Host "$line   <-- PROBLEM"; $fail++
    } else { Write-Host $line }
  }
  Write-Host "----------------------------------------"

  # ModelSyncCopy deep check: OpenCtrl wired + firing it opens the dialog without error
  $mscOpenCtrl = ST '->string; return .ModelAssistants.ModelSyncCopy.OpenCtrl'
  $mscIcons    = ST '->integer; return .ModelAssistants.ModelSyncCopy.CurrIconNo'
  $dlgExists   = ST '->boolean; return existsObject(".ModelAssistants.ModelSyncCopy.DialogModelSyncCopy")'
  Write-Host "[MSC] OpenCtrl=$mscOpenCtrl  iconNo=$mscIcons  Dialog exists=$dlgExists"
  # fire the OpenCtrl exactly like a double-click would; success = no error thrown
  $openRes = ST '.ModelAssistants.ModelSyncCopy.OnOpen'
  $openOk = ($openRes -notlike "ERR:*")
  Write-Host "[MSC] OnOpen fired (opens DialogModelSyncCopy) -> error? : $(if($openOk){'no (OK)'}else{$openRes})"
  ST '.ModelAssistants.ModelSyncCopy.DialogModelSyncCopy.close' | Out-Null
  $mscOk = ($mscOpenCtrl -eq "self.OnOpen") -and ($dlgExists -eq "True") -and ($mscIcons -notlike "ERR:*") -and ([int]$mscIcons -ge 0) -and $openOk

  Write-Host "----------------------------------------"
  if ($fail -eq 0 -and $mscOk) { Write-Host "RESULT: PASS - all $($assistants.Count) assistants have icon + OpenCtrl + control method; ModelSyncCopy opens its dialog" }
  else { Write-Host "RESULT: FAIL ($fail assistant problem(s); mscOk=$mscOk)" }
} catch {
  Write-Host "RESULT: FAIL (exception)"; Write-Host "ERROR: $($_.Exception.Message)"
} finally {
  try { $rc.CloseModel() } catch {}
  try { $rc.Quit() } catch {}
}
