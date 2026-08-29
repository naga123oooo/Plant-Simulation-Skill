# SimTalk 2.0 — House Style & Verified APIs

Conventions and APIs extracted from real Plant Simulation 24.4 code and **verified
by COM-probing the live engine**. When writing SimTalk, match these patterns. When
an API isn't here, verify it before relying on it — many plausible names are wrong.

## Method header block (always)

```simtalk
------------------------------------------------------------
--| Function   : short description of what it does
--| Parameter  : name:type := default, ...
--| Return     : type / empty
--| Called     : who calls this (e.g. Dialog.callback)
--| Call       : what this calls
--| Date       : YYYY.MM.DD
--| Programmer : name@example.com
------------------------------------------------------------
```

## Parameters & variables

```simtalk
param namestr:string := "Station", connectStr:string := "", noName:integer := 1
var objArr:string[]                 -- typed array
var obj:object
var j:json                          -- json type for LLM responses
```

- Declare every method-scoped local ONCE. **Re-declaring the same method-scoped
  `var` name silently breaks the method** (returns void/empty, no error). This
  includes declarations placed in separate `if` branches or `switch` cases.
- `for var i := ...` is different: the counter is local to that loop. Separate
  sequential loops may each declare `i`; nested loops may not declare the same
  counter name.
- `var p:array` and `var x:integer[2,*]` are **invalid type declarations** that
  silently break the method. Use `string[]`/`object[]`, or let it infer:
  `var p := c.Coordinate3D`.
- `result` is the implicit return variable. Assign `result := value` or use
  `return value`; never declare `var result`.

## Object references — `current` and `rootfolder`

```simtalk
current.TabCandidate                 -- sibling object in the SAME network/frame
current.M_Response                   -- call a sibling method (bare name = call)
rootfolder.AutoSave.Dialog.callback("Apply")   -- absolute path from model root
```

## Null / guard clauses

Use `void` (not `nil`). Inline `then ... ; end` with semicolons as separators:

```simtalk
if rootObj = void then return; end
if FolderObj = void or FolderObj.InternalClassName /= "NwObjFolder" then return; end
```

`/=` is "not equal".

## Control flow

```simtalk
-- Form 1: declare a method-scoped counter first, then reuse it.
var i:integer
for i := 1 to current.TabCandidate.YDimIndex
    ...
next

-- Form 2: declare a counter local to this loop.
for var i := 1 to current.TabCandidate.YDimIndex
    ...
next
for var i := current.TabCandidate.ydimIndex downto 1   -- reverse (safe row deletion)
    ...
next

while not loc.isNameUnique(str)
    noName += 1
end

switch obj.InternalClassName
case "NwObjFolder", "Network"        -- multiple labels per case
    ...
case "NwToolbar"
    continue                          -- skip iteration
else
    debug                             -- breakpoint / unexpected case
end
```

Extra keywords: `continue`, `exitLoop [n]`, `div`, `mod`, `~=` (regex match).

### Declarations and scope in control structures (verified 2404)

Only `for` can declare a variable in its header:

```simtalk
for var i := 1 to 10       -- correct: i is local to this loop
    ...
next

var i:integer
for i := 1 to 10           -- correct: i was declared before the loop
    ...
next
```

`for i := ...` with no prior declaration silently breaks the method. A
`for var` counter is not visible after `next`. Sequential, non-overlapping loops
may each use `for var i`; a nested `for var i` conflicts with the active outer
counter and silently breaks the method. A method-scoped `var i` also cannot be
shadowed by a later `for var i`. Plant 2404 accepts a method-scoped `var i`
declared only after an earlier loop-local `i` has ended, but do not depend on
this asymmetric edge case; use distinct names or declare once. Use a different
nested name such as `j`.

Variables declared inside an `if`, `elseif`, `else`, `switch case`, `while`, or
`repeat` body are **method-scoped**, not block-scoped:

```simtalk
if enabled
    var branchValue:integer := 7
end
-- branchValue is known here; if the branch did not run, it has integer default 0.
```

Therefore do not declare the same name independently in two branches/cases:

```simtalk
-- WRONG: duplicate method-scoped declaration; whole method returns empty.
if enabled
    var value:integer := 1
else
    var value:integer := 2
end
```

Prefer declaring shared locals once near the method header, then assigning them
inside branches. `while`, `repeat`, `if`, and `switch` do not support a
`for var`-style header declaration; declare every condition/selector variable
before using it.

Use the matching terminator:

| Structure | Form | Terminator |
|---|---|---|
| `for` | `for [var] i := a to b [loop]` | `next` |
| `while` | `while condition [loop]` | `end` |
| `repeat` | `repeat ...` | `until condition` |
| `if` | `if ... elseif ... else ...` | `end` |
| `switch` | `switch ... case ... else ...` | `end` |

`loop` is optional for `for` and `while`. `switch` cases do not fall through and
need no `break`; multiple labels use `case 1, 2`. Use `continue` and `exitLoop`
only inside loops. These rules are pinned by
`scripts/test_control_flow_syntax.ps1`.

## Tables (DataTable) — bracket indexing

```simtalk
tab[col, row]                         -- read/write a cell; col 0 / row 0 are headers
tab.YDimIndex     tab.XDimIndex       -- index extents (incl. used header)
tab.ydim          tab.xdim            -- content dimensions
tab.appendRow(a, b, c)                -- append a row
tab.cutRow(i)                         -- remove row i
tab.deleteContents
tab.delete({1,1}..{*,*})              -- range delete; {} cells, .. range, * = all
arr.copyToTableColumn(tab, 1)         -- array -> column
arr.copyFromTableColumn(tab, 1)       -- column -> array
```

**Index addressing** `t[0,i]` (row-index col) and `t[i,0]` (column-index row) only
work when the index is **ACTIVATED**: `t.RowIndex := true` / `t.ColumnIndex := true`
(booleans, default false on a fresh table). Column types:
`t.getDataType(col)` / `t.setDataType(col, "string"|"integer"|"object"|...)`;
also `t.DataType` (default), `t.DataTypeColumnIndex`, `t.MaxXDim`. A row-index
column typed `"string"` can hold object PATH strings that coerce to objects when
read into an object var. There is **no string→typed coercion for cells** — parse
with `str_to_*` before writing integer/real/time cells or they become 0.

## Arrays

```simtalk
var a:string[]
a.append(x)        a.contains(x)      a.deleteValue(x)
a.Dim              a[1]               -- 1-based
var ages := MakeArray(34, 42, 18)     -- inline
```

## Object / class introspection (heavily used)

```simtalk
obj.InternalClassName                 -- see the map below
obj.NumNodes        obj.node(i)        -- iterate a frame's/folder's contained objects
obj.NumSucc         obj.succ(i)        -- successors (material-flow wiring)
obj.Class                              -- the class an instance derives from
obj.Name            obj.setName(str)   obj.isNameUnique(str)
obj.Location                          -- containing object/frame
obj.hasAttribute(name)  obj.getAttribute(name)  obj.setAttribute(name, val)
obj.NumAttr  obj.getAttrName(i)  obj.getAttrType(i)  obj.getAttrValue(i)  -- user attrs
obj.createAttr(name, type)  obj.getAttrNo(name)  obj.setAttrValue(idx, val)
obj.putAttributeNamesIntoTable(t, true, false)   -- enumerate settable attrs -> 2-col name|datatype
existsObject(path)                    -- boolean; use BEFORE str_to_obj (which THROWS on bad path)
<class>.derive(destFrame, name)        -- instantiate a class into a frame
<obj>.duplicate(destFrame, name)       -- COPY any node (incl. dialogs); only copy primitive
.MaterialFlow.Connector.connect(a, b)  -- wire two objects
```

`setAttribute` needs a **correctly-typed value** — no string coercion.

### Creating objects programmatically (verified, 2404)

```simtalk
.MaterialFlow.Frame.derive(parent, "F")             -- a sub-frame (Network)
.InformationFlow.&Method.derive(fr, "M")            -- a Method (NOTE the & operator)
fr.&M.Program := "<simtalk source>"                  -- set/get method source (& needs a LITERAL name)
.InformationFlow.&Variable.derive(fr, "V")          -- a Variable (NOTE the &); set .&V.DataType then fr.V := value
.InformationFlow.DataTable.derive(fr, "T")          -- a DataTable (NO &); cells via t[col,row]
```

**Method & Variable need the `&` operator; DataTable does not.**

### InternalClassName map (what `obj.InternalClassName` returns)

| You think | InternalClassName |
|-----------|-------------------|
| Frame | `Network` |
| Station / SingleProc | `Place` |
| Connector | `NwArc` |
| Method | `Method` |
| Variable | `NwData` |
| DataTable / DataList | `NwList2D` |
| Dialog | `NwDialog` |
| Folder | `NwObjFolder` |
| Comment | `Comment` (**not** `NwComment`) |
| PythonModule | `PythonModule` |

### Frame contents vs class instances (common confusion)

- A frame's CONTENTS: `frame.NumNodes` + `frame.node(i)`.
- `NumChildren` / `childNo` return **class INSTANCES**, NOT a frame's contents.

## Reserved identifiers (silent killers)

Do **NOT** name a var `root` (model root), `ref` (reference keyword), or `pos`.
`var root := ...` / `var ref := ...` / `var pos := ...` silently breaks the
**whole method** at compile — it returns `void` for every call, no error, and
LoadModel won't flag it. Use `rootObj`/`rootFrame`, `ctrlRef`, `coords`, etc. Tell-tale: a string-building method
suddenly returns ~nothing for ALL inputs.

`result` is also special: it is the implicit return variable. `result := value`
is valid for a method with `-> type`; `var result:type` silently breaks it.

## `executeSilent` — runs SimTalk, swallows errors, NEUTRAL context

```simtalk
executeSilent("<src>")     -- runs the source, swallows any error, returns VOID
```

- It runs in a **neutral context**: `current` / `self` / `rootfolder` / `?` are
  NOT defined inside it → use **absolute paths** (`.Models...`, `.ModelAssistants...`).
- It returns void — you **cannot** do `var ok:boolean := executeSilent(...)`.
  To detect success, set a sentinel var first, run `executeSilent` as a statement,
  then check whether the sentinel changed.
- Set method source / quoted strings through a scratch Variable (absolute path) to
  avoid quote-escaping hell.

## Strings & output

```simtalk
to_str(a, b, c)                       -- concatenate any values -> string
print to_str("prefix: ", s_message)   -- console output
-- literal newline inside a string via backslash line-continuation:
s_message += "\\
"
```

String ops: `strChr(n)`, `strAscii(s,i)`, `strCopy(s,pos,n)`, `strLPos(find,in)`,
`strRpos`, `strLen`, `strToUpper`. **No `explode`/`tokenize`** — split manually.

## JSON (LLM integration)

```simtalk
var j:json
current.JsOutput := j.parse(current.Output)   -- parse string -> json
switch j["AutoSave"] ... end                   -- index by key
```

## Python integration

```simtalk
-- PythonModule object exposing def llm_request_to_string(x)
current.Output := current.Py_SendRequest.call("llm_request_to_string", current.InputText)
setPythonDLLPath("C:\\...\\python313.dll")     -- make this CONFIGURABLE, never hardcode
```

A PythonModule stores its source in **`PythonCode` (string)** and derives from
`.…BasicObjects.InformationFlow.PythonModule`. It HAS a `.Class` but **no
`NumSucc`** — a connector pass doing `c.NumSucc` will throw on it.

## Geometry / 3D attributes (verified 2404)

Guessed names (`Position3D`/`Orientation3D`/`Angle`/`Vertices`) are all unknown.
Enumerate real names with `obj.putAttributeNamesIntoTable(t,true,false)`. Actual:
- Position: `Coordinate3D` (array `[x,y,z]`). In a zero-origin frame, Y is negative
  downward and positive Y can be outside the frame. Existing centered layouts may use
  negative X/positive Y when their frame's non-zero `AxesOrigin` is preserved.
- 2D rotation: **`ObjectAngle`** (real degrees) — a scalar, rides any real-attr copy.
- Icon index: `CurrIconNo` (integer) — runtime/animation state; copy with care.
- Connector bend points: **`CornerPointsArray`** typed `integer[2,*]` (empty for a
  straight connector). You can't declare `var x:integer[2,*]` and a literal is
  rejected — bend-point geometry is cosmetic, defer unless needed.

## Sockets (verified 2404)

```simtalk
sock.On := true                       -- activate
sock.write(channelNo, msg)            -- send
-- receiver callback method signature:
param channelNo:integer, message:string
```

TCP may **coalesce or split** writes, so "one write == one message" framing is
unsafe for large payloads. Use a **length-prefixed stream**: sender prepends
`MARKER <FS> totalLen <FS>` and writes in fixed-size slices; receiver accumulates
into a buffer var and processes only once `strLen(buffered) >= need`. (A per-chunk
seq/total scheme is NOT enough — adjacent chunks can arrive merged in one callback.)
In single-process loopback, the async receive callback **overwrites** send-side
status vars — assert on rebuilt content, not on the send status.

## Object-file transfer: writeObject / loadObjectAs (verified two-instance)

```simtalk
var ok:boolean := <obj>.writeObject("C:\path\file.psobj")   -- METHOD, returns boolean
loadObjectAs("C:\path\file.psobj")                          -- GLOBAL function, call BARE
```

- Path is a **normal single-backslash literal** — do NOT double-escape (`\\` →
  "syntax errors").
- `loadObjectAs` is a **global** — `.frame.loadObjectAs(...)` → "Unknown identifier".
- It restores the object to its **SAVED library path** (a saved `.ModelAssistants.X`
  reappears at `.ModelAssistants.X`) — you cannot redirect it into an arbitrary
  destination frame.
- `writeObject` only saves **class-library objects** ("Only objects contained in
  the class library can be saved") — NOT a model-tree frame, a model line, or a
  lone dialog. To copy a dialog into a chosen frame use `duplicate` (same-library
  only).
- Carries the WHOLE object incl. its dialog. Forward-compat: a target can load a
  `.psobj` written by an **equal-or-lower** source `version`, never a higher one.

## Versions

The global `version` is an integer like `24004012` (= 24.4 build 12). Use integer
compare for cross-version gating. `getVersion`/`ProductVersion`/etc. are unknown
identifiers.

## Dialogs

Plant can **build** dialogs at runtime but provides **NO API to read an existing
dialog's elements** (`NumElements`/`getElement`/`getCaption`/`getElementType` are
all unknown identifiers). So dialogs can't be auto-serialized declaratively — to
copy one, use `<dialog>.duplicate(destFrame, "name")` (callback + all elements
survive; the copy `.Open`s clean).

Build APIs: `Dialog.createButton/createEditTextBox/createListView/createCheckBox/`
`createRadioButton/setCaption/setCallbackArgument/setList/setTable/open`.

### Dialog callbacks

Buttons route through a `callback` method, invoked by string id:

```simtalk
rootfolder.AutoSave.Dialog.callback("OffAutoSave")
<frame>.<Dialog>.Open        -- open programmatically
<frame>.<Dialog>.close       -- close
```

Inside the callback (`param action:string; switch action ... end`):
- `self.~` = **the Dialog** → `setCaption(name,str)`, `getValue(name)`,
  `getCheckBox/setCheckBox`, `getIndex(listView)`, `setTable(listView, dataTable)`,
  and `self.~.callback("Other")` to chain.
- `current` = **the frame containing the dialog** → its Variables and `M_*` methods.
- Standard buttons fire `"Open"`/`"Apply"`/`"Close"`.
- A dialog has **no readable open-state** (`IsOpen`/`Visible` are unknown). In
  headless COM (`SetVisible(false)`), `.Open` runs without rendering — success =
  the call does not throw.

## Frame custom attributes & method-type attributes (OnOpen/OnCreate)

- Enumerate: `frame.NumAttr`, `frame.getAttrName(i)`, `frame.getAttrType(i)`
  (`"method"` for control methods). These are the FRAME's own custom attrs,
  distinct from contained Method nodes.
- A **method-type custom attr is NOT path-addressable**: `existsObject(".../OnOpen")`,
  `str_to_obj(...)`, and `getAttribute("OnOpen")` all THROW. The only access is
  `frame.&OnOpen.Program`, and `&` needs a **literal** name. For a name in a
  variable, bounce through `executeSilent`:
  - read: `executeSilent(to_str(".path.TmpStr := ", framePath, ".&", nm, ".Program"))`
    then read `TmpStr`.
  - create+write: `frame.createAttr(nm,"method")` (accepts `"method"`), then
    `executeSilent(to_str(framePath, ".&", nm, ".Program := .path.TmpStr"))`.
- Control-method strings (`OpenCtrl`/`ConstructorCtrl`/…) read by name with
  `getAttribute(name)` → `"self.OnOpen"` or void/`"VOID"` when unset. **Unknown
  ctrl names THROW** — iterate a fixed list or wrap the read in `executeSilent`.
- Object control methods (`EntranceCtrl`/`ExitCtrl`/`FailCtrl`/…) and object
  references store as the **referenced object's PATH** (via `getAttribute`); unset =
  void. To copy them, capture the path and (if the target lives inside a copied
  subtree) rebase it to the clone.

## The "any node abort discards everything" trap

When a method aborts mid-loop it returns void and the **entire locally-accumulated
string is lost** — one throwing node nukes the whole result, not just that node.
Defend risky reads (`getAttribute("Value")` throws on json/object-valued `NwData`
vars; nodes without `NumSucc` like Comment/Method/PythonModule throw in a
material-flow pass) with `executeSilent` + a sentinel, and skip non-material-flow
classes explicitly (a `.Class /= void` guard is NOT enough — Comment/PythonModule
both have a `.Class`).
