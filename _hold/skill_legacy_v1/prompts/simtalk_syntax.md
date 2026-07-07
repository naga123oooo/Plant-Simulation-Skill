# SimTalk 2.0 — Language Reference Prompt

Use SimTalk **2.0** syntax. The authoritative summary is
[`reference/simtalk2_spec.md`](../reference/simtalk2_spec.md); consult it when unsure.
Key rule: **no trailing semicolons, one statement per line, no `is do end` body.**
SimTalk is case-insensitive for method/attribute names.

## Variables & Types

```simtalk
var count := 0                  -- type inferred (integer)
var name: string := "Line1"
var rate: real := 0.5
var flag: boolean := true
var proc: object := .SingleProc1
-- null check
if proc = void
    return
end
```

## Control Flow

```simtalk
-- if / else (then is optional, no semicolons, closed by end)
if x > 10
    doSomething
elseif x > 5
    doOther
else
    doDefault
end

-- for ... next
for var i := 1 to 10
    -- body
next

-- while ... end
while i <= 10
    i += 1
end

-- repeat ... until (runs at least once)
repeat
    i += 1
until i > 10

-- switch ... case ... end
switch mode
case 1
    handleOne
case 2
    handleTwo
end
```

## Operators

| Purpose | SimTalk 2.0 |
|---------|-------------|
| Integer division | `div` |
| Integer modulo | `mod` |
| About-equal (with tolerance) | `~=`, `<~=`, `>~=` |
| Compound assignment | `+=`, `-=`, `*=` |
| Method/variable reference | leading `&` |

## Methods, Parameters, Return

```simtalk
-- parameters with the param keyword; return type with ->
param demand: integer
-> time
return demand * 30  -- seconds via time arithmetic
```

```simtalk
-- default arguments (constants only; trailing params must also default)
param a: string,
      b: string := ""
```

## Object Navigation & Message Passing

```simtalk
var ec: object := .EventController        -- absolute path
var s:  object := .Frame1.SingleProc2     -- nested path
.SingleProc1.reset                         -- call built-in method
var st: time := .SingleProc1.statWorkingTime
var m:  object := .Models.Frame.&Method    -- reference a method with &
```

## Tables (TableFile)

```simtalk
var t: object := .DataTable
var rows: integer := t.yDim
var val:  real    := t.cell(1, 2)      -- (column, row)
t.cell(1, rows + 1) := 99.0             -- write to new row
```

## Arrays & Lists

```simtalk
var arr: integer[]
arr.append(3)
print arr[1]                            -- 1-based
print arr.dim                           -- element count
var ages := MakeArray(34, 42, 18)       -- inline array
-- list ranges use curly braces {} in 2.0
```

## Time Literals

| Literal | Meaning |
|---------|---------|
| `1:30`  | 1 min 30 s |
| `1:0:0:0.5` | 1 day + 0.5 s |
| `SimTime` | current simulation clock |

## Logging & Dialogs

```simtalk
print "Value: ", x                       -- console output
@log("Value: " + to_str(x))              -- event log (where supported)
```
