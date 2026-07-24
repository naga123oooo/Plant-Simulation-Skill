# SimTalk 2.0 — Language & Built-in Quick Reference

SimTalk **2.0** (not 1.0). Verified against Plant Simulation Help + COM probing.
For conventions and object APIs see [simtalk-house-style.md](simtalk-house-style.md).

## SimTalk 2.0 ≠ 1.0 (common mistakes)

| Don't (1.0 / wrong) | Do (2.0) |
|---------------------|----------|
| trailing `;` on every line | `;` only as inline statement separator |
| `is ... do ... end` | `param`/`var`/`->`, body, `end` |
| `methodname` to take a ref | `&methodname` for a method reference |
| `to_int(x)` / `to_real(x)` | `str_to_num(x)` (then it's numeric) |
| `nil` | `void` |
| `<>` | `/=` |

## Method shape

```simtalk
param a:integer, b:string := "x"   -- params with optional defaults
-> real                            -- declared return type (omit if no value returned)
var sum:real := 0
... 
return sum
```

`->type` is the return-type declaration. **For COM `ExecuteSimTalk` you MUST
declare a return type to get a value back** (`"->integer; return 2+3"`); a bare
`return` errors. `result` is the implicit return variable: `result := value` is
valid, but `var result:type` silently breaks the method.

## Types

`integer`, `real`, `boolean`, `string`, `time`, `length`, `speed`, `weight`,
`date`, `dateTime`, `object`, `json`, `<type>[]` (array), `table`.

Literals: `time` as `1:30` (=90s) or `1:0:0` (1h); numbers plain; strings `"..."`.

## Operators

`:=` assign · `=` `/=` `<` `>` `<=` `>=` · `and` `or` `not` · `+ - * /` ·
`div` (int div) · `mod` · `~=` (regex match) · `+=` `-=` etc.

## Control flow

```simtalk
if cond then ...; end
if cond
    ...
elseif cond2
    ...
else
    ...
end

for var i := 1 to n ... next          -- declares loop-local i
var i:integer
for i := 1 to n ... next              -- reuses predeclared i
for var i := n downto 1 ... next
while cond ... end
repeat ... until cond
switch x case a, b ... case c ... else ... end
continue        exitLoop [levels]      return [value]      debug
```

`for i := ...` without a prior declaration silently fails. A `for var` counter
exists only through its matching `next`; sequential loops may reuse its name,
but nested loops must use different names. Declarations inside `if`/`switch`/
`while`/`repeat` bodies are method-scoped, so declaring the same name in two
branches or cases silently fails. Match terminators exactly: `for`→`next`,
`while`→`end`, `repeat`→`until`, `if`/`switch`→`end`. `continue` and `exitLoop`
are loop-only.

## Verified built-ins

### Conversions / strings
```
to_str(...)            -- any... -> concatenated string
str_to_num(s)          -- string -> number   (NO to_int / to_real)
num_to_str(n)
str_to_obj(path)       -- THROWS on bad path; guard with existsObject(path)
str_to_time / str_to_length / str_to_speed / str_to_weight / str_to_date / str_to_dateTime
strChr(n)  strAscii(s,i)  strLen(s)  strCopy(s,pos,n)
strLPos(find,in)  strRpos(find,in)  strToUpper(s)
existsObject(path) -> boolean
```

### Distributions (note the `z_` prefix; optional leading stream number)
```
z_negexp([stream,] Beta:time [,lo,hi])
z_normal([stream,] Mu, Sigma [,lo,hi])
z_triangle([stream,] c, a, b)        -- c=mode, a=min, b=max
z_uniform([stream,] lo, hi)
```

### Scheduling / events
```
&Method.executeIn(CallAt:time [,args])     -- schedule a call (NOT createSimTalkEvent)
&self.executeIn(1:0:0)                       -- self-reschedule in 1h
deleteMethCall                               -- cancel a scheduled call
```

### Statistics / model
```
obj.initStat            -- reset statistics for an object
EventController.SimTime -- current simulation time; bare `SimTime` is unknown in 2404
obj.NumNodes  obj.node(i)            -- frame contents
obj.NumSucc   obj.succ(i)            -- material-flow successors
writeExcelFile(...) / writeExcelXMLFile(...)   -- export
```

### Tables
```
tab[col,row]   tab.cell(col,row)   tab.xdim  tab.ydim  tab.XDimIndex  tab.YDimIndex
tab.appendRow(...)  tab.cutRow(i)  tab.deleteContents  tab.delete({1,1}..{*,*})
tab.RowIndex := true   tab.ColumnIndex := true     -- ACTIVATE index addressing
tab.getDataType(col)   tab.setDataType(col, "string"|"integer"|"object"|...)
arr.copyToTableColumn(tab,c)   arr.copyFromTableColumn(tab,c)
```

### Arrays
```
var a:string[]
a.append(x)  a.contains(x)  a.deleteValue(x)  a.Dim   a[1]   -- 1-based
MakeArray(v1, v2, ...)        -- inline literal
```

## Small worked patterns

Iterate a frame's contents, skipping connectors:
```simtalk
for var k := 1 to .ProductionFrame.NumNodes
    var s:object := .ProductionFrame.node(k)
    if s = void then continue end
    if s.InternalClassName = "NwArc" then continue end
    print s.Name
next
```

Log a KPI row:
```simtalk
param label:string, val:real
var t:object := .Results
var row:integer := t.ydim + 1
t[1,row] := label
t[2,row] := val
t[3,row] := to_str(SimTime)
```

Failure / repair on a SingleProc:
```simtalk
-- Availability tab: MTBF interval, MTTR repair
z_negexp(1, 120:0)              -- mean 120 min between failures (stream 1)
z_triangle(2, 10:0, 5:0, 30:0)  -- repair: mode 10, min 5, max 30 (stream 2)
```

Reset stats at end of warm-up:
```simtalk
for var k := 1 to .ProductionFrame.NumNodes
    var s:object := .ProductionFrame.node(k)
    if s /= void then s.initStat end
next
```
