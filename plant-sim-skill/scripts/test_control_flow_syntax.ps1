param(
    [string]$Model = (Join-Path $PSScriptRoot '..\templates\empty.psfm\$.spp'),
    [string]$ProgID = 'Tecnomatix.PlantSimulation.RemoteControl.24.4',
    [switch]$TrustModel
)

$ErrorActionPreference = 'Stop'
$cases = [System.Collections.Generic.List[object]]::new()

function Add-ControlFlowCase {
    param(
        [string]$Name,
        [string]$Program,
        [string]$Expected
    )

    $cases.Add([pscustomobject]@{
        Name = $Name
        Program = $Program
        Expected = $Expected
    })
}

Add-ControlFlowCase 'ForDeclaredBefore' @'
-> string
var i:integer
var total:integer := 0
for i := 1 to 3
    total += i
next
return to_str("OK:", total)
'@ 'OK:6'

Add-ControlFlowCase 'ForLocal' @'
-> string
var total:integer := 0
for var i := 1 to 3
    total += i
next
return to_str("OK:", total)
'@ 'OK:6'

Add-ControlFlowCase 'ForUndeclared' @'
-> string
var total:integer := 0
for i := 1 to 3
    total += i
next
return to_str("OK:", total)
'@ ''

Add-ControlFlowCase 'ForLocalTwice' @'
-> string
var total:integer := 0
for var i := 1 to 3
    total += i
next
for var i := 1 to 3
    total += i
next
return to_str("OK:", total)
'@ 'OK:12'

Add-ControlFlowCase 'ForLocalAfterLoop' @'
-> string
for var i := 1 to 3
next
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'ForNestedSameName' @'
-> string
var total:integer := 0
for var i := 1 to 2
    for var i := 1 to 2
        total += i
    next
next
return to_str("OK:", total)
'@ ''

Add-ControlFlowCase 'ForNestedDifferentNames' @'
-> string
var total:integer := 0
for var i := 1 to 2
    total += i * 10
    for var j := 1 to 2
        total += j
    next
next
return to_str("OK:", total)
'@ 'OK:36'

Add-ControlFlowCase 'MethodVarThenForLocalSameName' @'
-> string
var i:integer := 0
for var i := 1 to 2
next
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'ForLocalThenMethodVarSameName' @'
-> string
for var i := 1 to 2
next
var i:integer := 9
return to_str("OK:", i)
'@ 'OK:9'

Add-ControlFlowCase 'WhileDeclared' @'
-> string
var i:integer := 0
while i < 3
    i += 1
end
return to_str("OK:", i)
'@ 'OK:3'

Add-ControlFlowCase 'WhileUndeclared' @'
-> string
while i < 3
    i += 1
end
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'RepeatDeclared' @'
-> string
var i:integer := 0
repeat
    i += 1
until i >= 3
return to_str("OK:", i)
'@ 'OK:3'

Add-ControlFlowCase 'RepeatUndeclared' @'
-> string
repeat
    i += 1
until i >= 3
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'IfDeclaredCondition' @'
-> string
var enabled:boolean := true
if enabled
    return "OK:true"
else
    return "BAD"
end
'@ 'OK:true'

Add-ControlFlowCase 'IfUndeclaredCondition' @'
-> string
if enabled
    return "OK:true"
else
    return "BAD"
end
'@ ''

Add-ControlFlowCase 'IfBodyVarAfter' @'
-> string
if true
    var branchValue:integer := 7
end
return to_str("OK:", branchValue)
'@ 'OK:7'

Add-ControlFlowCase 'IfSkippedVarDefault' @'
-> string
if false
    var branchValue:integer := 7
end
return to_str("OK:", branchValue)
'@ 'OK:0'

Add-ControlFlowCase 'IfDuplicateBranchVar' @'
-> string
if true
    var branchValue:integer := 7
else
    var branchValue:integer := 8
end
return to_str("OK:", branchValue)
'@ ''

Add-ControlFlowCase 'ElseIfCorrect' @'
-> string
var value:integer := 2
if value = 1
    return "BAD:1"
elseif value = 2
    return "OK:2"
else
    return "BAD:else"
end
'@ 'OK:2'

Add-ControlFlowCase 'SwitchDeclared' @'
-> string
var selector:integer := 2
switch selector
case 1
    return "BAD"
case 2
    return "OK:2"
else
    return "BAD"
end
'@ 'OK:2'

Add-ControlFlowCase 'SwitchUndeclared' @'
-> string
switch selector
case 2
    return "OK:2"
else
    return "BAD"
end
'@ ''

Add-ControlFlowCase 'SwitchCaseVarAfter' @'
-> string
var selector:integer := 2
switch selector
case 1
    var caseValue:integer := 7
case 2
    caseValue := 8
end
return to_str("OK:", caseValue)
'@ 'OK:8'

Add-ControlFlowCase 'SwitchDuplicateCaseVar' @'
-> string
var selector:integer := 2
switch selector
case 1
    var caseValue:integer := 7
case 2
    var caseValue:integer := 8
end
return to_str("OK:", caseValue)
'@ ''

Add-ControlFlowCase 'SwitchNoFallthrough' @'
-> string
var outputText:string := ""
switch 1
case 1
    outputText += "A"
case 2
    outputText += "B"
end
return to_str("OK:", outputText)
'@ 'OK:A'

Add-ControlFlowCase 'SwitchGroupedCases' @'
-> string
switch 2
case 1, 2
    return "OK:group"
else
    return "BAD"
end
'@ 'OK:group'

Add-ControlFlowCase 'WhileBodyVarAfter' @'
-> string
var i:integer := 0
while i < 1
    var loopValue:integer := 7
    i += 1
end
return to_str("OK:", loopValue)
'@ 'OK:7'

Add-ControlFlowCase 'WhileSkippedVarDefault' @'
-> string
var i:integer := 0
while i < 0
    var loopValue:integer := 7
end
return to_str("OK:", loopValue)
'@ 'OK:0'

Add-ControlFlowCase 'RepeatBodyVarAfter' @'
-> string
var i:integer := 0
repeat
    var loopValue:integer := 7
    i += 1
until i >= 1
return to_str("OK:", loopValue)
'@ 'OK:7'

Add-ControlFlowCase 'ForOptionalLoopKeyword' @'
-> string
var total:integer := 0
for var i := 1 to 3 loop
    total += i
next
return to_str("OK:", total)
'@ 'OK:6'

Add-ControlFlowCase 'WhileOptionalLoopKeyword' @'
-> string
var i:integer := 0
while i < 3 loop
    i += 1
end
return to_str("OK:", i)
'@ 'OK:3'

Add-ControlFlowCase 'ForWrongEnd' @'
-> string
var total:integer := 0
for var i := 1 to 3
    total += i
end
return to_str("OK:", total)
'@ ''

Add-ControlFlowCase 'WhileWrongNext' @'
-> string
var i:integer := 0
while i < 3
    i += 1
next
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'RepeatWrongEnd' @'
-> string
var i:integer := 0
repeat
    i += 1
end
return to_str("OK:", i)
'@ ''

Add-ControlFlowCase 'ContinueInsideFor' @'
-> string
var total:integer := 0
for var i := 1 to 3
    if i = 2 then continue; end
    total += i
next
return to_str("OK:", total)
'@ 'OK:4'

Add-ControlFlowCase 'ContinueOutsideLoop' @'
-> string
continue
return "OK"
'@ ''

Add-ControlFlowCase 'ExitLoopInsideWhile' @'
-> string
var i:integer := 0
while true
    i += 1
    if i = 2 then exitLoop; end
end
return to_str("OK:", i)
'@ 'OK:2'

Add-ControlFlowCase 'ExitLoopOutsideLoop' @'
-> string
exitLoop
return "OK"
'@ ''

Add-ControlFlowCase 'VarResultIsInvalid' @'
-> string
var result:string := "OK"
return result
'@ ''

Add-ControlFlowCase 'ImplicitResultIsValid' @'
-> string
result := "OK:implicit"
'@ 'OK:implicit'

$resolvedModel = [System.IO.Path]::GetFullPath($Model)
if (-not (Test-Path -LiteralPath $resolvedModel)) {
    throw "Model entry point not found: $resolvedModel"
}

$remote = $null
$failures = 0

try {
    $remote = New-Object -ComObject $ProgID
    $remote.SetNoMessageBox($true)
    $remote.SetVisible($false)
    $remote.SetSuppressStartOf3D($true)
    $remote.SetSuppressOpenGL($true)
    if ($TrustModel) {
        try { $remote.SetTrustModels($true) } catch {}
    }

    $remote.LoadModel($resolvedModel)

    foreach ($case in $cases) {
        $methodName = "ControlFlow_$($case.Name)"
        $create = "->string; var methodObj:object := .InformationFlow.&Method.derive(.Models.Model, `"$methodName`"); return methodObj.Name"
        $createdName = [string]$remote.ExecuteSimTalk($create)
        if ($createdName -ne $methodName) {
            Write-Host "FAIL $($case.Name): method creation returned '$createdName'"
            $failures += 1
            continue
        }

        $remote.SetValue(".Models.Model.&$methodName.Program", $case.Program)
        $actual = [string]$remote.ExecuteSimTalk("->string; return .Models.Model.$methodName")
        if ($actual -ceq $case.Expected) {
            $shown = if ($actual -eq '') { '<EMPTY>' } else { $actual }
            Write-Host "PASS $($case.Name): $shown"
        } else {
            $shownActual = if ($actual -eq '') { '<EMPTY>' } else { $actual }
            $shownExpected = if ($case.Expected -eq '') { '<EMPTY>' } else { $case.Expected }
            Write-Host "FAIL $($case.Name): expected '$shownExpected', got '$shownActual'"
            $failures += 1
        }
    }
}
finally {
    if ($null -ne $remote) {
        try { $remote.CloseModel() } catch {}
        try { $remote.Quit() } catch {}
        try { [void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($remote) } catch {}
    }
}

if ($failures -gt 0) {
    Write-Host "RESULT: FAIL ($failures/$($cases.Count) failed)"
    exit 1
}

Write-Host "RESULT: PASS ($($cases.Count)/$($cases.Count))"
