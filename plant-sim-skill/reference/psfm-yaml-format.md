# The `.psfm` Folder Model & Per-Object YAML

Plant Simulation can serialize a model as a **folder** (`.psfm`) of human-editable
YAML files — one file per object. This is what makes "vibe coding" possible: edit
the YAML directly, then validate over COM. All facts verified on Plant Sim 2404.

## Structure

```
Model.psfm/
  $.spp                 <- COM entry point: LoadModel("Model.psfm\$.spp")
  <Object>.yaml         <- one file per top-level object
  <Frame>/              <- a frame is a folder; its contents are files inside
    $.yaml              <- the frame object itself
    <Child>.yaml
    <SubFrame>/
      $.yaml
      ...
```

- The model loads by **scanning the folder — there is no manifest**. Adding or
  deleting an object `.yaml` file just adds/removes that object. This is why the
  edit→validate loop is fast and safe.
- `$.yaml` is always "the container object" (a frame/folder); siblings are its
  contents. `$.spp` is the COM open target.

## Required: base-class `Origin` UUID

Every object YAML must carry the **library-class UUID** in `Origin` — NOT the parent
frame's UUID. A wrong `Origin` can cause a `LoadModel` server exception **or make the
individual object disappear silently while the model still loads**. Run
`validate_psfm.ps1`, then probe `existsObject(...)` for every added/changed object.

> **CRITICAL — class UUIDs are per-MODEL, not universal.** Each `.psfm` carries its
> own copy of the library classes (`MaterialFlow/*.yaml`, `InformationFlow/*.yaml`,
> …), and each has a **different** UUID. Verified across three models on the same
> 2404 install: `Source` is `290c1326…` in `ExampleModel.psfm`, `6052003f…` in
> `ModelAssistantDevelopment.psfm`, `fbfa098c…` in `Small Parts Production.psfm`.
> **Never copy a UUID from another model.** An instance's `Origin` must equal the
> UUID of the class file **in the same model you are authoring into**.

### `Origin` is inheritance — the YAML stores only *deltas*

`Origin` doesn't just name a type; it is a **parent pointer**, and `.psfm` is an
**inheritance graph, not a flat snapshot**. At load time an object resolves each
attribute by walking *up* its `Origin` chain; **its YAML stores only the attributes
explicitly set on that object** (copy-on-write). Consequences:

- This is **universal — it applies to every attribute, not just geometry.** A `Method`
  can have **no `Program:` body** in its file (inherited from the class that defines the
  code — verified: in the Siemens demo most tool methods like `analyzeFrame` inherit their
  `Program` 1–3 hops up), a station can inherit `ProcTime`/controls, etc. (Empirically,
  **`$Data` table contents are the exception** — they're almost always stored locally,
  since table data is edited per instance.) Use
  `python/resolve_inherited.py --inherited Program` to see exactly what inherits what.
- An object can have **no `Coordinate3D` / `ProcTime` / `$CurveSegments` / `Program` at
  all** in its file and still be positioned/configured/coded — those are **inherited from
  the parent**.
  Real example: `Small Parts Production` → `Models/Assembly1/MS1.yaml` has *no*
  coordinate; its parent `UserObjects/Modules/Assembly_initialState/MS1.yaml`
  (`live.Origin == module.UUID`) defines `Coordinate3D: [4,6,0]`; *its* parent
  `UserObjects/Classes/MS.yaml` is the generic `[0,0,0]` template. Whole frames inherit
  too (the live `Assembly1` frame's `Origin` == the module frame's `UUID`).
- So **to read effective geometry, resolve inheritance** — read the nearest ancestor
  that *defines* the attribute (often a `UserObjects/Modules/<…_initialState>/` snapshot),
  not the live instance. The **runtime gives resolved values** (COM `obj.XPos`/`obj.YPos`),
  which is why COM reads positions the frame YAML omits.
- An attribute is serialized when **explicitly set on the instance** (a dirty bit), not
  strictly when it differs from the parent — so a few objects may store a value equal to
  the parent's (they were "touched").
- **When authoring from scratch**, your objects' `Origin` is a base library class (whose
  geometry default is `[0,0,0]`), so there is no ancestor layout to inherit — you **must
  set `Coordinate3D` (and `$CurveSegments` for curves) explicitly on every object.**

**The robust rule:** read the `Origin` you need straight from the target model's own
library folder — `<model>.psfm/MaterialFlow/<Type>.yaml` (or `InformationFlow/…`),
the top-level `UUID:` line:

```powershell
# harvest every class UUID from a model's libraries
Get-ChildItem "<model>.psfm\MaterialFlow","<model>.psfm\InformationFlow" -Filter *.yaml |
  ForEach-Object { "{0,-18} {1}" -f $_.BaseName, ((Select-String '^UUID:' $_.FullName).Line -replace 'UUID:\s*','') }
```

### UUID table for the shipped skeleton (`templates/empty.psfm/`)

The scaffold skeleton's libraries are taken from `ExampleModel.psfm`, so when you
author into a model created by `scripts/scaffold_model.ps1`, these are the exact
`Origin` values to stamp (do not use them for any other model):

| `InternalClassType` | `Origin` (skeleton UUID) | Library file |
|---------------------|--------------------------|--------------|
| Source          | `290c1326-a7fe-4562-9acc-e33f80b85de0` | MaterialFlow/Source.yaml |
| Station (SingleProc) | `5cdcfda0-aa22-413c-be9d-584ce54d1904` | MaterialFlow/Station.yaml |
| Conveyor        | `160d9eeb-feb9-45b7-970e-8fafda287bd9` | MaterialFlow/Conveyor.yaml |
| Buffer          | `dd39b8c9-9e3c-41b2-a2e7-1ca67c2c555e` | MaterialFlow/Buffer.yaml |
| AssemblyStation | `cac30d0d-6a0b-4a25-848d-6a6e56a283f9` | MaterialFlow/AssemblyStation.yaml |
| ParallelStation | `300afeb6-bf59-441a-b6d6-48b7f61cb871` | MaterialFlow/ParallelStation.yaml |
| DismantleStation| `dc2aa436-c7ff-4d31-ab01-1e2a950e5cb4` | MaterialFlow/DismantleStation.yaml |
| Store           | `0464b150-fa3f-4528-b2fb-32d91c20fa53` | MaterialFlow/Store.yaml |
| Drain           | `83ea6789-70da-420d-88f3-e81570cd4876` | MaterialFlow/Drain.yaml |
| FlowControl     | `11f798d7-ce6a-403c-9230-0bd8a82797d6` | MaterialFlow/FlowControl.yaml |
| Sorter          | `7c1e49e8-6268-4efd-834d-f8b1e32114f4` | MaterialFlow/Sorter.yaml |
| Track           | `06e495f2-6ab3-4f21-906a-47984e891534` | MaterialFlow/Track.yaml |
| PickAndPlace    | `076b90af-8049-4671-bb2e-9a7a585da441` | MaterialFlow/PickAndPlace.yaml |
| **Connector**   | `612f95de-cd47-416c-8822-5587b5c7cf26` | MaterialFlow/Connector.yaml |
| Method          | `e9640074-f663-4598-b36d-6ef4ce367e09` | InformationFlow/Method.yaml |
| Variable        | `c3f73d39-d7ac-41db-a87a-218352941aff` | InformationFlow/Variable.yaml |
| DataTable       | `fd5fbd6d-29be-4174-9f58-18c067b4d996` | InformationFlow/DataTable.yaml |

(`Chart` and other UserInterface objects live under `UserInterface/<Type>.yaml` —
harvest the same way if you need them.)

## Method YAML

```yaml
InternalClassType: Method
Origin: e9640074-f663-4598-b36d-6ef4ce367e09   # skeleton Method class UUID
Coordinate3D: [8, -8, 0]              # X, Y(neg=down), Z
Program: |+1
 ------------------------------------------------------------
 --| Function   : ...
 ------------------------------------------------------------
 param x:integer
 -> integer
 return x * 2
```

- `Program: |+1` declares a block scalar whose YAML content indent is one space.
  Every nonblank body line needs **at least** that one YAML space; nested SimTalk
  indentation adds more spaces after it. Top-level statements normally start with
  one space. Do not flatten every line to exactly one space.
- Coordinates: `[x, y, z]`. In a zero-origin frame, Y negative = downward and positive
  Y can throw "Object would be located outside of the Frame". Centered coordinates are
  valid when the frame's corresponding non-zero `AxesOrigin` is preserved.

## Variable YAML

```yaml
InternalClassType: Variable
Origin: c3f73d39-d7ac-41db-a87a-218352941aff   # skeleton Variable class UUID
Coordinate3D: [4, -8, 0]
DataType: string         # integer | real | boolean | string | time | object | json | ...
Value: ""
```

For independently authored instances derived from the seed Variable class, use direct
**`DataType:`**. This is COM-verified in `SmallPartsCarrierLoopSkillTest.psfm`:
`$DataType: string` alone inherited integer in Plant Simulation 2404, while
`DataType: string` accepted and returned a string. Some Plant-generated inherited
objects serialize `$DataType`; do not assume that form is a portable authoring override.
Custom-attribute records are a separate format and may legitimately use `$DataType`.

## DataTable YAML

A table carries structure + cells. Index addressing needs the booleans:
`RowIndex`/`ColumnIndex` (default false), per-column `getDataType`, `MaxXDim`.
Cells are typed — write `"integer"`/`"real"`/`"time"` cells with parsed values,
not strings (no coercion).

## Dialog YAML (verified)

```yaml
InternalClassType: Dialog
Origin: 85b4d70d-218d-492f-9936-1f54a4b06dfa   # skeleton Dialog class UUID (per-model; harvest yours)
ShowStandardButtons: true                       # adds OK/Apply/Cancel -> callback Open/Apply/Close
$CustomAttributes:
- {Name: callback, ID: 1, $DataType: method, Value: "<simtalk>"}   # NOTE $DataType (with $)
- {Name: a_someState, ID: 2, DataType: string, Value: ""}          # dialog-local state
$Elements:
- {Type: StaticText, Name: "lbl",   Caption: "X:"}
- {Type: EditText,   Name: "xEdit", Rect: [16,0,40,0], DataType: 1, Password: false}  # 1=string,4=integer
- {Type: Button,     Name: "goBtn", Caption: "Go", Rect: [16,3,12,0], CallbackArgument: "Go"}
# also: CheckBox(IsChecked), RadioButton(GroupID/IsSelected), ListView. Rect = [col,row,w,h]
```

- The `callback` is a **method-type custom attribute** — note `$DataType: method`
  (with the `$`). EditText `DataType`: `1` = string, `4` = integer.
- Open/close: `<frame>.<Dialog>.Open` / `.close`. See house-style for the callback
  context (`self.~` = dialog, `current` = containing frame).

## Assistant frame wiring (so double-click opens its dialog, no icon warning)

A frame meant to act as a tool needs THREE things in its `$.yaml`:

```yaml
OpenCtrl: "self.OnOpen"                # fires on double-click
$CustomAttributes:
- {Name: OnOpen, DataType: method, Value: "current.<Dialog>.Open"}   # the control method OpenCtrl targets
$IconAttributes:
  CurrIconNo: 0
$IconArray:                            # WITHOUT this, Plant warns "lacks icon information" at load
- {Name: Default, ...}                 # at least a Default icon entry
```

Runtime introspection: `<frame>.OpenCtrl` (string), `<frame>.CurrIconNo` (integer).
There is **no icon-count API** (`NumberOfIcons`/`NumIcons`/`IconCount` are unknown).

## Editing rules of thumb

- Match the exact indentation of neighboring files; YAML is whitespace-sensitive and
  a bad indent in a `Program:` block silently breaks the method.
- When repositioning many objects, edit only the **top-level** `Coordinate3D:` line
  (anchor to column 0) so you don't touch `c.Coordinate3D` references inside
  `Program:` blocks.
- After any edit: `com_validate.ps1` (loads?) → `run_simtalk.ps1` (method works?).
