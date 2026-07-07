# SimTalk 2.0 — Official Spec Summary

Distilled from `references/Plant Simulation编程语言SimTalk2.0官方说明...pdf` (Siemens, English
body text). Full extracted text: `references/simtalk2_extract.txt`. This is the **authoritative**
syntax — prefer it over any older habit. SimTalk is **case-insensitive** for method/attribute names.

## Activating SimTalk 2.0

Click **New Syntax** on the Method's *Tools* ribbon tab, or set it on the `Method` class in the
Class Library for all new methods (attribute `UsingNewSyntax`). Clicking convert on a 1.0 method
auto-translates it. SimTalk 2.0 and 1.0 can be freely mixed across methods.

## What changed from 1.0 (the things to get right)

| Feature | SimTalk 2.0 | SimTalk 1.0 |
|---------|-------------|-------------|
| Statement end | **No semicolon** (one statement per line; `;` optional to chain) | `;` required |
| Method body | No `is do end` keywords | `is do … end` |
| Parameters | `param v1,v2: integer, name: string` | `(v1,v2:integer; name:string)` |
| Return type | `-> boolean` | `: boolean` |
| Local vars | `var s: string` | `local s: string` |
| Method/var reference | leading `&` → `.Models.Frame.&Method` | `.ref(.Models.Frame.Method)` |
| Integer division | `div` | `//` |
| Integer modulo | `mod` | `\\` |
| About-equal | `~=`, `<~=`, `>~=` | `==`, `<==`, `>==` |
| Compound assign | `x += y`, `x -= y`, `x *= y` | — |
| List/table ranges | curly braces `{}` | grave accent `` `[] `` |
| if | `if … else … end` (`then` optional) | `if … then … else … end;` |
| for | `for … next` (`to`/`loop` simplified) | `for … to … loop … next;` |
| switch | `switch … case … end` | `inspect … when … then … end;` |
| while | `while … end` (`loop` optional) | `while … loop … end;` |
| `continue` keyword | yes (skip to next iteration) | — |
| Time literal | `1:30` (digits + colons, optional decimals) | — |
| CardFile `[]` read | reads, **keeps** element; use `.remove(i)` to remove | read removed element |

## Core syntax

### Variables (type inference)
```simtalk
var myVariable := 42              -- type inferred as integer
var myDouble: real := 3.1415      -- explicit type when needed
```

### Arrays
```simtalk
var myIntegerArray: integer[]
myIntegerArray.append(3)
print myIntegerArray[1]           -- 1-based index
-- .dim gives element count; MakeArray(...) builds one inline
var ages := MakeArray(34,42,18,44,53,12,63)
```

### Conditionals
```simtalk
if ages[i] < 30
    countBelow30 := countBelow30 + 1
else
    countAbove29 := countAbove29 + 1
end
```

### switch
```simtalk
switch currentDay
case 1
    print "Monday"
case 2
    print "Tuesday"
end
```

### Loops
```simtalk
for var i := 1 to ages.dim
    print i
next

var n := 2
while n < 10
    n := n * 2
end

repeat
    n := n * 2
until n < 10        -- condition checked at end; body runs at least once
```

### Methods, parameters, return
```simtalk
-- parameters
param x: integer := 123          -- default argument
-- return type
-> boolean
```

### Default arguments rules
- Only **constant** values: numbers, string constants, `true`, `false`, `void`, `pi`.
- Once a parameter has a default, **all following** parameters must too.
- `object, table, list, stack, queue, any` → only `void` as default.
- `date, datetime`, array types, and `byref` parameters → **no** default allowed.

```simtalk
param a: string,
      b, c: string := "",
      d: boolean := true
-- callable with 1–4 args (a is required)
```

### Hello world / printing
```simtalk
print "Hello, World!"
print "Below 30: ", countBelow30   -- comma-separated args
```

### Time literals
```simtalk
wait 1:30                          -- 1 min 30 s
&Method.methCall(1:0:0:0.5)        -- in 1 day and half a second
```

## Reference operator `&`
```simtalk
var o: object := &Method                 -- reference a method
.Models.Frame.&Method                     -- qualified method reference
```

## Verified built-ins (checked against Help PDF, Plant Sim 2504)

These were confirmed by reading the Objects/SimTalk Reference. **Common wrong guesses are
called out** — use the verified name.

### Type conversion (there is no `to_int`/`to_real`)
| Function | Purpose |
|----------|---------|
| `str_to_num(s)` | string → real (use this, **not** `to_real`/`to_int`) |
| `num_to_str(x)` | number → string |
| `to_str(any, ...)` | any/many values → concatenated string ✅ exists |
| `str_to_obj(s)` | string → object path |
| `str_to_time(s)`, `str_to_date(s)`, `str_to_dateTime(s)` | parse temporal |
| `bool_to_num`, `num_to_bool`, `bool_to_str`, `obj_to_str`, `time_to_str` | as named |

> TableFile cells are typed; if a column is already real/integer you usually **don't** need a
> conversion at all. Use `str_to_num` only when the value is actually a string.

### Random distributions — all use a `z_` prefix (NOT `negExp`/`uniform`/`triangular`)
```simtalk
z_negexp([Stream:integer, ]Beta:time[, LowerBound:real, UpperBound:real])
z_normal ([Stream:integer, ]Mu:time, Sigma:time[, LowerBound:real, UpperBound:real])
z_triangle([Stream:integer, ]c:real, a:real, b:real)   -- c = MODE, a = MIN, b = MAX
z_uniform([Stream:integer, ]LowerBound:real, UpperBound:real)
```
Also available: `z_beta z_binomial z_cEmp z_emp z_erlang z_gamma z_geom z_hypgeom z_lognorm
z_poisson z_weibull` … The optional leading integer is the random-stream number.

### Scheduling a method call (NOT `createSimTalkEvent`)
```simtalk
<&>Method.executeIn(CallAt:time[, Arg1, ...])   -- run after CallAt elapses (needs EventController)
&MyMethod.executeIn(8.5)                          -- in 8.5 s
&MyMethod.executeIn(1:0:0, 0.85)                  -- in 1 h, passing an argument
&MyMethod.deleteMethCall                          -- cancel scheduled calls
&MyMethod.executeNewCallChain                     -- like executeIn(0) without an EventController
```

### Children / instances vs. frame contents (don't confuse them)
| Name | Purpose |
|------|---------|
| `<class>.NumChildren` / `childNo(i)` | number of / i-th **instance of a class** (NOT a frame's contents) |
| `<frame>.NumNodes` / `node(i)` | number of / i-th **object contained in a frame** (incl. connectors) |

> Verified via COM (2404): to walk the objects placed in a frame use `NumNodes`+`node(i)`.
> A Station's `InternalClassName` is `"Place"`; a Connector's is `"NwArc"`.

### Path resolution (str_to_obj throws)
`str_to_obj(path)` **raises** "is not a valid path" if the path doesn't exist — it does NOT
return void. Guard first with `existsObject(path)` (returns boolean).

### Coordinate3D
`obj.Coordinate3D := [x, y, z]` — **Y is negative downward** in 2D. A positive Y can raise
"Object would be located outside of the Frame".

### Run a SimTalk string / swallow errors
`executeSilent("<simtalk source>")` executes a SimTalk string and suppresses errors.

### Statistics reset
```simtalk
<obj>.initStat        -- reset statistics for an object (NOT statReset/resetStatistics)
```

### File export
```simtalk
<list>.writeExcelFile(FileName[, Sheet, NoDebugger:boolean=false]) -> boolean
<list>.writeExcelXMLFile(...)   -- faster; no Excel install required
```

### EventController
`start`, `stop`, `init` (predefined Init control), `GetNextEventTime`.

### Extra control-flow keywords
`continue` (skip to next iteration) and `exitLoop [n]` (exit n loops).

