# Plant Simulation / SimTalk 2.0 — Hard-Won Gotchas

Every item here cost real debugging time and was confirmed via COM on Plant Sim
2404. Most share a theme: **failures are silent.** Read this before debugging
anything "mysterious."

## Silent method breaks (no error, method just returns `void`)

`LoadModel` does NOT check method bodies. These all compile-break a method so it
returns `void` for **every** call, with no error and no load failure:

1. **Reserved var names.** `var root := ...` (model root) and `var ref := ...`
   (reference keyword) silently kill the whole method. Use `rootObj`, `ctrlRef`.
2. **Duplicate var declaration.** Declaring the same var name twice in one method
   (e.g. across two loops) silently breaks it. Hoist each var once at the top.
3. **Invalid type declarations.** `var p:array`, `var x:integer[2,*]` are not valid
   — silently break the method. Use `string[]`/`object[]` or infer (`var p := expr`).
4. **Bad block-scalar indentation** in the YAML `Program: |+1` field.

> **Tell-tale:** a string-building or value-returning method suddenly returns
> nothing/empty for ALL inputs. → Suspect one of the above. Test via
> `ExecuteSimTalk`, never trust LoadModel.

## The "mid-loop abort discards everything" trap

When a method throws mid-loop it returns `void` and the **entire locally
accumulated value is lost** — one throwing node nukes the whole result, not just
that iteration. A frame serializer silently truncated to ~nothing because one child
threw. Defenses:
- Skip non-material-flow classes explicitly before any `c.NumSucc` /
  `putAttributeNamesIntoTable` call: `Comment`, `NwComment`, `Method`, `NwData`,
  `NwList2D`, `NwDialog`, `NwArc`, `PythonModule`. A `.Class /= void` guard is NOT
  enough — `Comment` and `PythonModule` both HAVE a `.Class` but no `NumSucc`.
- Wrap risky reads (`getAttribute("Value")` throws on json/object-valued vars) in
  `executeSilent` + a sentinel check.

## Functions that throw instead of returning a sentinel

- `str_to_obj(path)` **THROWS** on a non-existent path (does NOT return void).
  Always `if existsObject(path) then ...` first (`existsObject` returns boolean).
- `getAttribute("OpenCtrl")` etc. **THROW** on an unknown control-method name —
  iterate a fixed list or wrap in `executeSilent`.
- `getAttribute` / `existsObject` / `str_to_obj` on a **method-type custom attr**
  (e.g. `OnOpen`) all THROW "source code contains syntax errors". Only
  `frame.&OnOpen.Program` works, and `&` needs a literal name.

## Naming things wrong (unknown identifiers)

These plausible names don't exist — verify before use:
- `to_int` / `to_real` → use `str_to_num`.
- `nil` → use `void`. `<>` → use `/=`.
- Frame contents are `NumNodes`/`node(i)`, **not** `NumChildren`/`childNo` (those
  are class instances).
- 3D names `Position3D`/`Orientation3D`/`Angle`/`Vertices` → real ones are
  `Coordinate3D`, `ObjectAngle`. Enumerate with `putAttributeNamesIntoTable`.
- Dialog-read APIs `NumElements`/`getElement`/`getCaption`/`getElementType` →
  none exist; use `duplicate` to copy a dialog.
- Icon-count `NumberOfIcons`/`NumIcons`/`IconCount` → none exist.
- Version: `getVersion`/`ProductVersion` → use the global `version` (integer).
- `move`/`moveObject`/`copyObjects` → none; `duplicate(destFrame, name)` is the
  only copy primitive.

## Context & quoting

- `executeSilent("...")` runs in a **neutral context** — `current`/`self`/
  `rootfolder` are undefined inside it; use absolute paths. It returns **void**
  (can't be assigned to a boolean) and swallows errors.
- At the top level of COM `ExecuteSimTalk`, `current` is undefined — call methods by
  absolute path.
- `setAttribute(name, val)` needs a **correctly typed** value — no string coercion.
  Same for table cells: parse with `str_to_*` before writing typed cells, or
  integer/real cells silently become 0.

## Geometry

- `Coordinate3D` Y is **negative downward**; positive Y → "Object would be located
  outside of the Frame". **X must be ≥ 0** too: a negative X (e.g. placing a feeder
  left of x=0) loads over COM but the GUI logs `<obj>: Invalid coordinate.` in
  `%TEMP%\TecnomatixPlantSimulation.log` and pops an "inconsistencies" warning. Keep
  every object in the **+X / −Y** quadrant.

## Object positions aren't always in the .psfm YAML

- A frame's **live** per-object YAML often **omits `Coordinate3D`** — in "Small Parts
  Production" the `.Models.Assembly1` copies of `MS1`, the `F*` conveyors, `LoadStation`,
  etc. have no coordinate (only a few stray ones do), and the frame `$.yaml` holds only
  dashboard graphics. So you can't read the layout from the *frame* files.
- **But the full geometry usually lives in the model's module snapshot** under
  `UserObjects/Modules/<Something_initialState>/` — there every object has its real
  `Coordinate3D`, and every conveyor has `Length`, optional `ObjectAngle`, and the actual
  **`$CurveSegments`** (the curved track). That YAML is readable and can be copied verbatim
  into your from-scratch objects (geometry data, not whole objects). Real curve example
  (`F0`): `$CurveSegments:` then `- 0` / `- [-90,5,0]` / `- [0,90,2,0]` / `- [0,3,0]`
  (a 90° bend of radius 5, etc.). `$CurveSegments` are **relative** to the object's
  `Coordinate3D`, so translating the layout only changes `Coordinate3D`.
- **Coordinate-frame caveat:** a module's coords are centered (uses −X and +Y), but a
  fresh frame's valid region is the **+X / −Y quadrant only** — copying centered coords
  verbatim triggers `Invalid coordinate` (GUI) on every −X/+Y object. Apply a uniform
  offset (e.g. `+10` X, `−9` Y) to bring all coords into +X/−Y; the curve shape is
  preserved (segments are relative).
- Alternatively, read positions from the **running** model over COM: `obj.XPos`/`obj.YPos`
  (pixels, 20 px = 1 unit), `obj.Length`, and the graph via `obj.NumSucc` /
  `obj.succ(i).Name`. (`$CurveSegments` is **not** COM-readable — get it from the module
  YAML. Position attr is `XPos`/`YPos`; `PosX`/`X`/`Position` are wrong.)

## Control methods: where the logic actually lives

- A station's control hooks are `*Ctrl` attributes (`EntranceCtrl`, `ExitCtrl`, `FailCtrl`,
  …). Most plain stations leave them **empty** — they just process. Before replicating a
  model's "station logic", resolve those attributes (`resolve_inherited.py`): in the
  Siemens demo only `AS5`/`MS5`/`LoadStation` have controls; `MS1–4`, `AS1–4`, `MS3`,
  `Unload` have none. Don't add `EntranceCtrl`/`ExitCtrl` the original lacks.
- A control method is often **not a separate `Method` object**. It can be stored **inline
  as a method-typed `$CustomAttributes` entry** on the object itself and referenced as
  `"self.<name>"`. Example — `AS5.ExitCtrl: "self.pickUpCarrier"`, with (in **SimTalk 2.0**,
  `UsingNewSyntax: true` — no `is/do/…end;` wrapper):
  ```
  $CustomAttributes:
  - { Name: waitingCarrier, DataType: object, Value: "" }
  - { Name: pickUpCarrier,  DataType: method, Value: |+1
        if ?.waitingCarrier /= void and ?.waitingCarrier.move(?)
            ?.waitingCarrier := void
        end ,
      UsingNewSyntax: true }
  ```
  So `grep`-ing for a `Method` file named `pickUpCarrier` finds nothing — read the owning
  object's `$CustomAttributes` block. Such methods frequently depend on the object's other
  custom attributes / a surrounding framework (here a carrier/cross-transfer mechanism);
  copying them into an object that lacks that context yields dead code. **The demo's own
  controls are 1.0** (`UsingNewSyntax: false`, `is/do/…end;`) — re-author the mechanism in
  clean 2.0, don't transplant the 1.0 source.

## MU type: a `Source` emits a `Part` unless you tell it otherwise

- An MU class is one of three `InternalClassType`s: **`Part`** (a workpiece — `.MUs.Entity`
  is the default; can't carry other MUs), **`Container`** (a pallet/box/carrier that *holds*
  other MUs — e.g. the demo's `Pallet`/`Carrier`), or **`Transporter`** (a self-driving AGV,
  `AutomaticRouting: true`, drives on `Track`s under its own power).
- A `Source` with no `Path:` set **inherits the default `.MUs.Entity` (a Part).** So a
  "pallet line" or a "carrier merge" built without setting `Path` silently runs on Parts and
  never behaves like pallets. Set it explicitly:
  ```yaml
  MUSelection: "Constant"
  Path: <Container-class UUID>     # or a string path like ".MUs.Container"
  ```
  `Path` accepts either the MU class **UUID** (how the class default stores it) or a string
  path; both load. Confirm over COM with `<source>.Path` (returns e.g. `.MUs.Container`).
  Note `<source>.MU` is **not** a valid attribute (returns void) — read `Path`.

## Inserting a Conveyor / routing past it

- A `Conveyor` is a **flow node**, not an edge: insert it as `A →conn→ Conveyor →conn→ B`
  (give it a `UUID`, `Length`, `Speed`, `Accumulating: true`; an `Accumulating` belt
  with `Capacity: -1` doubles as the inter-station buffer). Reuse the old `A→B`
  connector for `A→Conv` and add one new connector for `Conv→B`; mirror every link in
  the target's `$Predecessors`.
- **Corners use `ObjectAngle` (0/90/180/270), not hand-written `$CurveSegments`.**
  Multi-point `$CurveSegments` (e.g. `0,[p],[p]` or `0,[p],0,[p]`) makes `LoadModel`
  fail with `-2147023170`. Build loops/corners from straight belts rotated via
  `ObjectAngle`, and close a loop by pointing the last belt's `$Succ` at the first
  (the first belt then has two `$Predecessors`). Cap the feed with `Source.Number: N`
  so pallets recirculate instead of flooding. See `resources-and-advanced-objects.md`.
- **`@.move(target)` jumps the MU straight to `target`, skipping anything between.**
  So when a station's `ExitCtrl` routes with an explicit `@.move(current.Drain)` and you
  insert a conveyor before that Drain, the part **teleports past the belt** (the
  conveyor stays empty and its transit time is skipped). Fix: point the move at the new
  first hop — `@.move(current.ConvOut)`. Plain `@.move` (no arg, follows the normal
  successor path) does not have this problem.

## Sockets

- TCP **coalesces/splits** writes; "one write == one message" is unsafe. Use a
  length-prefixed stream and accumulate by total length, not write boundaries (a
  per-chunk seq/total scheme fails — adjacent chunks merge into one callback).
- In single-process loopback, the async receive callback **overwrites** send-side
  status vars — assert on rebuilt content.

## writeObject / loadObjectAs

- `writeObject` only saves **class-library** objects — not model-tree frames, model
  lines, or lone dialogs ("Only objects contained in the class library can be
  saved").
- `loadObjectAs` is a **global** (call bare; `.frame.loadObjectAs` → unknown
  identifier) and restores to the **saved library path** — can't redirect into an
  arbitrary frame.
- Paths are **single-backslash** literals; double-escaping (`\\`) → "syntax errors".
- Forward-compat: a target loads a `.psobj` from an **equal-or-lower** `version`
  only, never higher.

## Headless quirks

- **`EventController.RealTime` can default to `true` — then a headless run executes at
  WALL-CLOCK speed.** A 24 h sim then takes ~24 h, and a polling loop just hits its
  timeout with mid-run counters that look like the model "stalled" (e.g. only ~520
  sim-seconds elapse in 300 s of waiting). Always set it off before starting:
  `EventController.RealTime := false` (re-assert it *after* `ResetSimulation`, which can
  restore model defaults). With it off, a simulated day finishes in ~2 s wall. Confirm
  with `to_str(EventController.RealTime)`.
- `SetVisible($false)`: a dialog `.Open` runs without rendering; success = no throw
  (no readable open-state). Set `SetNoMessageBox($true)` or an autoexec dialog hangs
  the load.
- Always `CloseModel`+`Quit`+`ReleaseComObject` in `finally`, or the Plant process
  lingers and locks the model folder.
