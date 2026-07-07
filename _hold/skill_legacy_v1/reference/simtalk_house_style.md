# SimTalk 2.0 — House Style (from the Model Assistant codebase)

Conventions extracted from the user's own code (`ModelAssistantDevelopment_2404`, Plant Sim 24.4).
When writing SimTalk for this user, match these patterns.

## Method header block (always)

Every method starts with this comment banner:

```simtalk
------------------------------------------------------------
--| Function   : short description of what it does
--| Parameter  : name:type := default, ...
--| Return     : type / empty
--| Called     : who calls this (e.g. Dialog.callback)
--| Call       : what this calls
--| Date       : YYYY.MM.DD
--| Programmer : yizhu@siemens.com
------------------------------------------------------------
```

## Parameters & variables

```simtalk
param namestr:string := "Station", connectStr:string := "", noName:integer := 1
var objArr:string[]                 -- typed array
var obj:object
var j:json                          -- json type for LLM responses
```

## Object references — `current` and `rootfolder`

```simtalk
current.TabCandidate                 -- sibling object in the SAME network/frame
current.M_Response                   -- call a sibling method (bare name = call)
rootfolder.AutoSave.Dialog.callback("Apply")   -- absolute path from model root
```

## Null / guard clauses

Use `void` (not `nil`). Inline `then ... ; end` with semicolons as statement separators:

```simtalk
if rootObj = void then return; end
if FolderObj = void or FolderObj.InternalClassName /= "NwObjFolder" then return; end
```

Note `/=` is "not equal".

## Control flow

```simtalk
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

## Arrays

```simtalk
var a:string[]
a.append(x)        a.contains(x)      a.deleteValue(x)
a.Dim              a[1]               -- 1-based
var ages := MakeArray(34, 42, 18)     -- inline
```

## Object / class introspection (heavily used)

```simtalk
obj.InternalClassName                 -- "Network"(frame), "NwObjFolder", "NwToolbar",
                                       --   "Place"(=Station!), "NwArc"(=Connector!), ...
obj.NumNodes        obj.node(i)        -- iterate a frame's/folder's contained objects
obj.NumSucc         obj.succ(i)        -- successors (material-flow wiring)
obj.Class                              -- the class an instance derives from
obj.Name            obj.setName(str)   obj.isNameUnique(str)
obj.Location                          -- containing object/frame
obj.getLibraryInfo                    -- is it a library folder
obj.hasAttribute(name)  obj.getAttribute(name)  obj.setAttribute(name, val)
obj.NumAttr  obj.getAttrName(i)  obj.getAttrType(i)  obj.getAttrValue(i)  -- user attrs
obj.createAttr(name, type)  obj.getAttrNo(name)  obj.setAttrValue(idx, val)
existsObject(path)                    -- boolean; use BEFORE str_to_obj (which THROWS on bad path)
<class>.derive(destFrame, name)        -- instantiate a class into a frame
.MaterialFlow.Connector.connect(a, b)  -- wire two objects

-- Creating objects programmatically (verified via COM, 2404):
.MaterialFlow.Frame.derive(parent, "F")             -- a sub-frame (Network)
.InformationFlow.&Method.derive(fr, "M")            -- a Method (NOTE the & operator)
fr.&M.Program := "<simtalk source>"                  -- set/get method source
.InformationFlow.&Variable.derive(fr, "V")          -- a Variable (NOTE the &); set .&V.DataType, then fr.V := value
.InformationFlow.DataTable.derive(fr, "T")          -- a DataTable (no &); cells via t[col,row]

-- InternalClassName values (what obj.InternalClassName returns):
--   Frame=Network  Station=Place  Connector=NwArc  Method=Method
--   Variable=NwData  DataTable/DataList=NwList2D  Dialog=NwDialog  folder=NwObjFolder

-- Dialogs can be BUILT at runtime but NOT read back:
--   build: Dialog.createButton/createEditTextBox/createListView/createCheckBox/createRadioButton/
--          setCaption/setCallbackArgument/setList/setTable/open  (see "Create a Dialog Dynamically")
--   there is NO API to enumerate an existing dialog's elements (NumElements/getElement/getCaption
--   etc. are all unknown identifiers - verified 2404). To COPY a dialog use duplicate:
--     <dialog>.duplicate(destFrame, "name")   -- callback + ALL elements survive; copy .Open()s fine
--   duplicate(destFrame, name) works for ANY node (Station, Method, Dialog...). There is NO
--   move/moveObject/copyObjects in SimTalk 2404 - duplicate is the only copy primitive.
-- Plant version: the global `version` is an integer like 24004012 (= 24.4 build 12). Use it for
--   forward-compat gating: a target can load a .psobj written by an EQUAL-OR-LOWER source version,
--   never a HIGHER one. (`getVersion`/`ProductVersion`/etc. are unknown identifiers.)
-- Object-file transfer (VERIFIED working two-instance, 2404):
--   <obj>.writeObject("C:\path\file.psobj")  -> METHOD, returns boolean. Path is a NORMAL
--     single-backslash literal (do NOT double-escape \\ -> that gives "syntax errors").
--   loadObjectAs("C:\path\file.psobj")        -> GLOBAL function, call BARE (NOT .frame.loadObjectAs
--     -> "Unknown identifier"). It RESTORES the object to its SAVED library path (e.g. a saved
--     .ModelAssistants.Namer reappears at .ModelAssistants.Namer) — you canNOT redirect it into an
--     arbitrary destination frame. Carries the WHOLE object incl. its dialog.
--   writeObject works on class-library objects (e.g. .ModelAssistants.X and its children).
--   For copying a dialog INTO a chosen frame use duplicate (same-library only); cross-library /
--   cross-version dialog placement into an arbitrary frame is not supported by the API.

-- executeSilent("<src>") runs SimTalk and swallows errors. It runs in a NEUTRAL context:
--   current / self / rootfolder / ? are NOT defined inside it -> use absolute paths (.Models..., .ModelAssistants...).
-- str_to_obj THROWS on a bad path; existsObject(path) first.
-- Transfer arbitrary object/assistant subtree between models: obj.writeObject("x.psobj") then loadObjectAs("x.psobj").

-- RESERVED identifiers: do NOT name a var `root` (model root) OR `ref` (reference keyword) —
--   `var root := ...` / `var ref := ...` silently breaks the WHOLE method at compile (it returns
--   void for every call, no error; LoadModel won't flag it). Use rootObj/rootFrame, ctrlRef, etc.
--   Tell-tale: a string-building method suddenly returns ~nothing for ALL inputs.
-- LoadModel does NOT catch method-body syntax errors; a broken method just returns void at
--   call time. Always functionally test methods via COM (ExecuteSimTalk), not only LoadModel.

-- DataTable index addressing: t[0,i] (row-index col) and t[i,0] (column-index row) only work
--   when the index is ACTIVATED: t.RowIndex := true / t.ColumnIndex := true (booleans, default false).
--   Column types: t.getDataType(col) / t.setDataType(col, "string"|"integer"|"object"|...);
--   t.DataType (default), t.DataTypeColumnIndex, t.MaxXDim. A row-index column typed "string" can
--   hold object PATH strings that coerce to objects when read into an object var.
```

## Strings & output

```simtalk
to_str(a, b, c)                       -- concatenate any values -> string
print to_str("^o^y: ", s_message)     -- console; AIBot persona prefix
s_message += "text"
-- literal newline inside a string via backslash line-continuation:
s_message += "\\
"
```

## JSON (LLM integration)

```simtalk
var j:json
current.JsOutput := j.parse(current.Output)   -- parse string -> json
switch j["AutoSave"] ... end                   -- index by key
```

## Python integration

```simtalk
-- PythonModule object named e.g. Py_SendRequest, exposing def llm_request_to_string(x)
current.Output := current.Py_SendRequest.call("llm_request_to_string", current.InputText)
setPythonDLLPath("C:\\...\\python313.dll")     -- set interpreter (make this configurable!)
```

## Geometry / 3D attributes (verified 2404)

Guessed names like `Position3D`/`Orientation3D`/`Angle`/`NumPoints`/`Vertices` are all unknown.
Enumerate real names with `obj.putAttributeNamesIntoTable(t,true,false)`. The actual ones:
- Object position: `Coordinate3D` (array [x,y,z]). 2D rotation: **`ObjectAngle`** (real degrees) —
  a scalar, so it already rides any attribute-copy that allows `real` types.
- Object icon index: `CurrIconNo` (integer) — usually runtime/animation state; copy with care.
- Connector routing bend points: **`CornerPointsArray`** typed **`integer[2,*]`** (2-col x,y matrix;
  empty `[ ]`/Dim 0 for a straight connector). You CANNOT declare a `var x:integer[2,*]`
  (parse error) and a `[[x,y],...]` literal is rejected — so writing it back is awkward; bend-point
  geometry is cosmetic and low-value, defer unless needed.

## Socket transport (verified 2404)

`.write(channelNo, msg)` sends; the receiver callback `param channelNo:integer, message:string`
fires per delivery. TCP may **coalesce or split** writes, so a fixed framing that assumes one
write == one message is unsafe for large payloads. For chunked transfer use a **length-prefixed
stream**: sender prepends `MSCL <FS> totalLen <FS>` and writes the whole thing in `ChunkSize`
slices; receiver accumulates into a buffer var and processes only once `strLen(buffered) >= need`.
Reset the reassembly buffer in start/stop. (A per-chunk `seq/total` scheme is NOT enough — adjacent
chunks can arrive merged in one callback, so parse by accumulated length, not write boundaries.)
In single-process loopback the sender and receiver share one instance, so the async receive callback
**overwrites** `LastError`/status vars set by send — assert on rebuilt content, not the send status.

## Dialog callbacks

Dialog buttons route through a `callback` method; methods are invoked by string id:

```simtalk
rootfolder.AutoSave.Dialog.callback("OffAutoSave")
rootfolder.QuickArrayTool.DialogArraryTool.Open
```

## Dialog object YAML (verified via COM, 2404)

A Dialog is its own object with a `callback` custom-attribute method and an `$Elements` list:

```yaml
InternalClassType: Dialog
Origin: a608f77a-b84b-4671-b9de-7b93b3914798   # Dialog base class UUID (required)
ShowStandardButtons: true                       # adds OK/Apply/Cancel -> callback Open/Apply/Close
$CustomAttributes:
- {Name: callback, ID: 1, $DataType: method, Value: "<simtalk>"}   # note $DataType (with $)
- {Name: a_someState, ID: 2, DataType: string, Value: ""}          # dialog-local state
$Elements:
- {Type: StaticText, Name: "lbl",  Caption: "X:"}
- {Type: EditText,   Name: "xEdit", Rect: [16,0,40,0], DataType: 1, Password: false}  # 1=string,4=integer
- {Type: Button,     Name: "goBtn", Caption: "Go", Rect: [16,3,12,0], CallbackArgument: "Go"}
# also: CheckBox(IsChecked), RadioButton(GroupID/IsSelected), ListView. Rect = [col,row,w,h]
```

Inside the callback (`param action:string; switch action ... end`):
- `self.~` = **the Dialog** → `setCaption(name,str)`, `getValue(name)`, `getCheckBox/setCheckBox`,
  `getIndex(listView)`, `setTable(listView, dataTable)`, and `self.~.callback("Other")` to chain.
- `current` = **the frame containing the dialog** → its Variables and `M_*` methods.
- Buttons fire `callback(CallbackArgument)`; standard buttons fire `"Open"`/`"Apply"`/`"Close"`.
- Open/close programmatically: `<frame>.<Dialog>.Open` / `.close`. A dialog has NO readable
  open-state property (`IsOpen`/`Visible` etc. are unknown identifiers); in headless COM mode
  (`SetVisible(false)`) `.Open` runs without rendering — success = the call does not throw.

## Assistant frame wiring (so double-click opens the dialog + no "missing icon" warning)

An assistant Frame's `$.yaml` needs THREE things for normal GUI behavior:
- `OpenCtrl: "self.OnOpen"` — fires on double-click of the assistant icon.
- a `$CustomAttributes` entry `{Name: OnOpen, DataType: method, Value: "current.<Dialog>.Open"}`
  (the control method the OpenCtrl targets — if missing, double-click does nothing).
- `$IconAttributes:` (`CurrIconNo: <n>`) + `$IconArray:` with at least a `Default` icon entry;
  WITHOUT an `$IconArray` Plant warns "lacks icon information" at model load.
Runtime introspection: `<frame>.OpenCtrl` (string), `<frame>.CurrIconNo` (integer, the active
icon index — proves an icon array exists). There is no icon-count API
(`NumberOfIcons`/`NumIcons`/`IconCount` are all unknown identifiers).

### Frame custom attributes & method-type attributes (e.g. OnOpen/OnCreate)
- Enumerate: `frame.NumAttr`, `frame.getAttrName(i)`, `frame.getAttrType(i)` ("method" for
  control methods). These are the FRAME's own custom attrs, distinct from contained Method nodes.
- A method-type custom attr is NOT path-addressable (`existsObject(".../OnOpen")` and
  `str_to_obj(".../OnOpen")` THROW "source code contains syntax errors"). `getAttribute("OnOpen")`
  also throws (it tries to run it). The ONLY way in/out is `frame.&OnOpen.Program` — but `&` needs
  a LITERAL name. To read/write with a name held in a VARIABLE, bounce through executeSilent:
  - read:  `executeSilent(to_str(".path.TmpStr := ", framePath, ".&", nm, ".Program"))` then read TmpStr
  - create+write: `frame.createAttr(nm,"method")` (accepts "method"); then
    `executeSilent(to_str(framePath, ".&", nm, ".Program := .path.TmpStr"))`
- Read control-method strings (OpenCtrl/ConstructorCtrl/...) by name with `getAttribute(name)`
  ("self.OnOpen" or void/"VOID" when unset); unknown ctrl names THROW, so iterate a fixed list
  or wrap the read in executeSilent.

### Comment nodes
A frame comment's `InternalClassName` is **"Comment"** (NOT "NwComment") and it HAS a `.Class`,
but no `NumSucc`/material-flow attrs. Any pass that calls `c.NumSucc`/`putAttributeNamesIntoTable`
must skip `"Comment"` (and `"NwComment"`) explicitly — a `.Class /= void` guard is NOT enough.

### PythonModule nodes & the "any node abort discards everything" trap
A `PythonModule` (e.g. AIBot's `Py_SendRequest`) holds its source in **`PythonCode` (string)** and
derives from `.…BasicObjects.InformationFlow.PythonModule`. Two gotchas, both of which silently
truncated a whole-frame serializer to ~nothing:
- It HAS a `.Class` but **no `NumSucc`** → a connector pass doing `c.NumSucc` aborts on it. Skip
  `"PythonModule"` alongside Comment/Method/etc. (same class of bug as Comment).
- **When a method aborts mid-loop it returns void and the ENTIRE locally-accumulated string is
  lost** — so one throwing node nukes the whole frame, not just that node. Defend risky reads:
  `getAttribute("Value")` throws on json/object-valued `NwData` vars; read via a helper that uses
  `executeSilent` + a sentinel (`executeSilent` returns void here — you CANNOT do
  `var ok:boolean := executeSilent(...)`; set TmpStr to a sentinel, run executeSilent as a
  statement, then check whether TmpStr changed).
