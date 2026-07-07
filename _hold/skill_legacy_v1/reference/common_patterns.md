# SimTalk 2.0 — Common Reusable Patterns

SimTalk 2.0 syntax, with **built-ins verified against the Help PDF (Plant Sim 2504)**.
See [`simtalk2_spec.md`](simtalk2_spec.md) for the language rules and the verified-built-in list.

## 1. Read a parameter from a global TableFile

```simtalk
-- TableFile "Params": col 1 = Name (string), col 2 = Value
param paramName: string
-> real
var t: object := .Params
for var i := 1 to t.yDim
    if t.cell(1, i) = paramName
        return t.cell(2, i)        -- numeric cell needs no conversion
    end
next
print "Param not found: ", paramName
return 0.0
```

## 2. Log a KPI row to a results table

```simtalk
param label: string, val: real
var t: object := .Results
var row: integer := t.yDim + 1
t.cell(1, row) := label
t.cell(2, row) := val
t.cell(3, row) := to_str(SimTime)     -- to_str: any -> string (verified)
```

## 3. Set processing time from a table (init method)

```simtalk
.SingleProc1.ProcTime := .Params.cell(2, 1)   -- already numeric
```

## 4. Conditional routing at a Connector (exit-port strategy)

```simtalk
param mu: object
-> integer
if mu.priority = 1
    return 1        -- fast lane
else
    return 2        -- standard lane
end
```

## 5. Iterate the objects contained in a frame

```simtalk
-- Frame contents iterate via NumNodes + node(i) (verified via COM, Plant Sim 2404).
-- NOTE: NumChildren / childNo return *class instances*, NOT a frame's contents.
var t: object := .Results
var i: integer := 1
var station: object
for var k := 1 to .ProductionFrame.NumNodes
    station := .ProductionFrame.node(k)
    if station = void then continue end
    if station.InternalClassName = "NwArc" then continue end   -- skip connectors
    t.cell(1, i) := station.Name
    i += 1
next
```

## 6. Schedule a recurring method call

```simtalk
-- self-reschedules every hour; needs an EventController
doYourCheck
&self.executeIn(1:0:0)                 -- executeIn(CallAt:time) (verified)
```

## 7. Random failure injection (attribute expressions)

```simtalk
-- distributions use the z_ prefix; optional leading stream number
-- SingleProc failure interval (MTBF), neg-exponential, stream 1:
z_negexp(1, 120:0)                     -- mean 120 min

-- SingleProc repair time, triangular, stream 2:  (c=mode, a=min, b=max)
z_triangle(2, 10:0, 5:0, 30:0)         -- mode 10, min 5, max 30
```

## 8. Warm-up statistics reset

```simtalk
-- call at end of warm-up via &Method.executeIn(warmupDuration)
var s: object
for var k := 1 to .ProductionFrame.NumNodes
    s := .ProductionFrame.node(k)
    if s /= void then s.initStat end   -- initStat resets statistics (verified)
next
print "Statistics reset at warm-up end: ", SimTime
```

> Built-in names above were confirmed in the Help PDF. When in doubt about a signature,
> consult [`help_pdf_index.md`](help_pdf_index.md) → SimTalk Reference (ch. 12) /
> Objects Reference (ch. 11).
