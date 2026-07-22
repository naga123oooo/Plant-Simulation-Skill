# Building a Model From Scratch as `.psfm` YAML

How to author a **working production line** directly as `.psfm` folder YAML — no
GUI, no ModelAssistant, no copy/paste. Verified end-to-end on Plant Sim 24.4 by
building a 13-object small-parts assembly line that loads, wires itself, and
simulates (see `scripts/test_examplemodel.ps1` in the project that produced this).

> **Why YAML and not COM `derive`/`connect`?** RemoteControl `SaveModel` always
> writes a **packed single file** (`.spp`) regardless of extension — it cannot
> produce the `.psfm` **folder** format. So to populate a folder model you author
> the YAML. (COM is still how you *validate* — see `com-testing.md`.)

## The two-layer pattern (the key idea)

Split persisted model state from runtime-only behavior:

1. **Persist in YAML:** object identity, position, the connection graph, verified
   scalar/enum settings (`Interval`, `ProcTime`, `Length`, `Speed`, `Capacity`,
   `MainMU`, `AssemblyMode`), control-method path strings, and verified special
   fields such as a Source's `Path`.
2. **Put runtime behavior in `Init`:** reset counters, schedule monitors, derive
   values that must be computed at reset, and assignments that have been proven
   unsafe or impossible to serialize for that object type.

**Why the split:** unverified typed/object-reference fields can make `LoadModel`
hard-crash (`RPC_E_SERVERFAULT`), while verified persisted settings should not be
hidden in `Init`. Do not generalize from one field to every object reference: for
example, `Source.MU` is invalid/read-only, but `Source.Path` is the verified
persisted selector for the emitted MU class.

## Object YAML (structure only)

```yaml
InternalClassType: Station          # Source | Conveyor | Station | Buffer | AssemblyStation | Drain | ...
Name: MS1                            # WITHOUT this the object takes the class default name (filename is NOT the name)
Coordinate3D: [8,-3,0]              # X, Y(neg=down), Z
Origin: 5cdcfda0-aa22-413c-be9d-584ce54d1904   # the model's OWN library class UUID (see below)
UUID: 8b765712-c2da-4472-9d11-c4dbeef275f8     # unique per object (generate with [guid]::NewGuid())
$SequenceNumber: 4                  # unique small int within the frame
$Successors:                        # outgoing links (omit if none)
-
 $Succ: a39e6400-...                #   target object's UUID
 Origin: 612f95de-cd47-416c-8822-5587b5c7cf26   #   the Connector library class UUID
 UUID: a7d9e208-...                 #   a fresh UUID for THIS connector
 $SequenceNumber: 103
$Predecessors:                      # incoming links (omit if none)
- 4dc3c253-...                      #   the connector UUID from the predecessor's $Successors entry
```

A connection A→B is encoded in **two places** and Plant auto-creates the `NwArc`:
- `A.$Successors` gets an entry `{$Succ: B.UUID, Origin: <Connector class UUID>, UUID: <connUUID>}`.
- `B.$Predecessors` lists that same `<connUUID>`.

An object with **multiple inputs** (e.g. an AssemblyStation fed by two lines) just
lists multiple connector UUIDs under `$Predecessors`.

## Getting the class `Origin` UUIDs

An instance's `Origin` = the **library class object's UUID in the same model**.
Read them from the model's library folders, e.g.:
`<model>.psfm/MaterialFlow/Station.yaml` → its `UUID:` is the `Origin` to stamp on
every Station instance. The **Connector** class UUID lives in
`<model>.psfm/MaterialFlow/Connector.yaml`. These differ per model — never reuse
UUIDs from another model file.

## The `Init` method + `InitCtrl`

Author one Method YAML in the frame:

```yaml
InternalClassType: Method
Name: Init
Coordinate3D: [2,-1,0]
Origin: e9640074-f663-4598-b36d-6ef4ce367e09   # the model's Method class UUID (InformationFlow/Method.yaml)
UUID: 4e743ba1-...
$SequenceNumber: 15
Program: |+1
 ------------------------------------------------------------
 --| Function : configure operational parameters on init
 ------------------------------------------------------------
 current.Source_Parts.Interval := 20
 current.MS1.ProcTime := 12
 current.Assembly.ProcTime := 18
```

Then wire it in the frame `$.yaml` (a string — safe):

```yaml
InitCtrl: "Init"
```

`InitCtrl` fires when the simulation initializes (on a run / reset), so the model
**self-configures** every time. `current` inside the method = the frame.

**Golden-rule hazard:** one bad assignment voids the *entire* method silently
(see `gotchas.md`). So inside `Init`, use **only attributes you've verified are
settable**, and put any uncertain one **last** (a runtime "cannot assign" aborts
the rest from that point). Verified settable: `Source.Interval`, `Station.ProcTime`,
`AssemblyStation.ProcTime`. Verified NOT directly settable: `Source.MU` ("cannot
assign to LHS" — `MU` is read-only). Select a non-default MU class with the
persisted `MUSelection: "Constant"` plus `Path:` fields instead.

## The build → validate loop

1. Generate UUIDs (`1..N | %% { [guid]::NewGuid().ToString() }`).
2. Author object YAML + connection graph; set `InitCtrl: "Init"`; author `Init`.
3. `com_validate.ps1` — does it load? (folder loads by scanning; a malformed object
   is silently skipped, a fatal field **crashes** LoadModel — bisect by removing files.)
4. Probe topology: walk `obj.succ(1)` from the source; check `obj.NumPred`.
5. Run a simulation headless and assert throughput (`Drain.StatNumIn > 0`) — this
   proves the wiring AND that `Init` fired. (`StartSimulation` is async — poll
   `IsSimulationRunning()`; set `EventController.Realtime := false` and `.End`.)

## Engineering features (verified building an Assembly line from scratch)

Beyond a bare topology, a realistic line needs geometry, sensors, control logic, and
output monitoring. What works headless and what doesn't:

- **Conveyor geometry — use verified data, never invent segment syntax.** Bake
  `Length`, `Speed`, `Width`, `AutomaticStop`, and `TransferLengthToObject` as YAML
  scalars. For a new layout with no source curve data, use straight conveyors plus
  `ObjectAngle`. To reproduce an existing curve, copy its verified
  `$CurveSegments` block verbatim from the module snapshot and move it only by
  changing `Coordinate3D`; hand-guessed segment arrays can crash `LoadModel`.
- **Bake settings ON the objects, not in `Init`.** Scalars (`ProcTime`, `Interval`,
  conveyor `Length`/`Speed`/`Width`, `Capacity`), enum strings (`AssemblyMode:
  "Delete MUs"`), `integer`s (`MainMU: 1`), AND control-method references
  (`ExitCtrl: ".Models.Model.QualityCheck"`, `EntranceCtrl: ".Models.Model.OnEnter"`)
  all bake directly into the object's YAML and read back correctly *before any Init
  runs* — so the object genuinely shows the setting (open its dialog and it's there).
  Prefer this to an `Init` method, which is a runtime workaround that leaves the
  persisted object at defaults. Reserve `Init`/`InitCtrl` for genuinely runtime
  things: resetting counters, scheduling a monitor (`executeIn`). (Object-reference
  attrs like a Source's `MU` still can't be baked — those stay in `Init` if needed;
  but a chart's `DataTable: ".Models.Model.UtilData"` path string DOES bake.)
- **Control methods between objects.** `EntranceCtrl`/`ExitCtrl`/`ProcCtrl`/`FailCtrl`
  reference a method by path string (bake on the object, or assign
  `obj.ExitCtrl := current.&M`). Inside the control method, `@` = the MU,
  `current` = the frame. A counter control (`current.Count := current.Count + 1`)
  is the simplest verifiable one.
- **AssemblyStation config.** `ProcTime`, `MainMU` (which predecessor is the carrier),
  `AssemblyMode` (`"Delete MUs"` = consume inputs + create a product MU, the robust
  default; `"Attach MUs"` mounts onto the main MU but **deadlocks unless the
  `AssemblyList` booking table is populated** — and that table is string-typed and
  awkward to author, so prefer `"Delete MUs"`). Empty `AssemblyList` defaults to 1
  MU from each predecessor.
- **Exit routing — route EVERY MU explicitly or the line deadlocks.** If a station
  has TWO successors AND an `ExitCtrl`, the control must move *every* part:
  `if reject then @.move(current.Scrap) else @.move(current.GoodConv) end`. Omitting
  the good-path `@.move` leaves good parts unrouted and the whole line jams (sim ends
  early with ~3 parts through). `@.move(target)` is the routing primitive.
- **Conveyor sensor — `EntranceCtrl` is the headless-friendly entry sensor.** A
  fully expanded `$Sensors` block can work on a straight from-scratch Conveyor (see
  `CarrierMergeTest.psfm`), but an abbreviated/incomplete mapping may load without
  error and silently produce `NumSensors=0`; inline `$CustomAttributes` may also be
  absent. Always assert `Conv.NumSensors` and the referenced control over COM. For a
  simpler headless design, use a baked `EntranceCtrl` method. In the verified
  `SmallPartsCarrierLoopSkillTest.psfm`, an exit-locked `LoadStation` queues parts
  and the carrier-loop entrance control loads the queue head with
  `current.LoadStation.MU(1).move(@)`. `createSensor(pos, ctrl)` remains blocked during
  `InitCtrl` because it is a structural change mid-simulation. Use `EntranceCtrl` to fire a
  control as each part reaches the conveyor — the functional equivalent of an
  entry sensor.
- **Output chart — bind a Chart to a DataTable, fill it live.** `Chart.DataTable :=
  someTable`, `Chart.ChartType := "Bars"`, `Chart.Title := "..."`. A self-rescheduling
  method fills the table during the run: write cells, then
  `current.&UpdateChart.executeIn(3600)` to repeat. **Use the method's absolute path
  for the reschedule, NOT `&self`** — `&self` in a plain (non-control) method
  compile-voids the whole method (nothing runs, no error).
- **Run length:** `EventController.End := str_to_time("24:00:00")` for one day; a bare
  integer (`86400`) silently fails to apply.

## Gotchas specific to model authoring

- **A `DataTable` object MUST have a `$Data:` key** (even empty) in its YAML, or
  `LoadModel` hard-crashes (`RPC_E_SERVERFAULT`). A bare DataTable without it is fatal.

- **Object name** comes from the `Name:` field, NOT the filename. Omit it and you
  get duplicate class-default names ("Source", "Drain", ...).
- **Unverified typed/ref attributes** can crash `LoadModel`. Use the documented
  serialized field when one is verified (`Source.Path`, chart `DataTable`, control
  path strings); otherwise prove it in a fixture before choosing YAML or `Init`.
- A crashed run can leave a **zombie `PlantSimulation.exe`** holding the folder
  lock; the next `LoadModel` then fails with `0x800706BE`. Identify the process
  created by the failed test and terminate only that process. Never kill every
  Plant Simulation process because another model may be open interactively.
- `SaveModel` can't write the folder format — don't expect COM edits to persist to
  `.psfm`; author the YAML for anything that must survive a reopen.

## The vibe-coding procedure (NL request → working model)

Follow this verbatim to turn a natural-language description into a validated model.
Object schemas are in [object-yaml-catalog.md](object-yaml-catalog.md); the `Origin`
UUID table is in [psfm-yaml-format.md](psfm-yaml-format.md).

1. **Freeze an engineering contract.** Start from
   `templates/model-contract.example.json`, distinguish facts, assumptions, and open
   questions, and follow [model-contract.md](model-contract.md). Run
   `python/validate_model_contract.py <contract.json> --require-ready`; do not author
   business objects until it passes. Treat entity roles, carrier/AGV populations,
   routes, transfers, layout policy, shifts, KPIs, and acceptance probes as the build
   specification.
2. **Scaffold a model folder.** `scripts/scaffold_model.ps1 -Dest <New.psfm> -Uuids N`.
   It clones the known-good skeleton and prints (a) the per-model class UUIDs to stamp
   as each object's `Origin`, and (b) N fresh instance UUIDs to hand out.
3. **Translate the contract into an object list + wiring graph.** Preserve the stable
   contract IDs in the implementation notes; decide every directed connector and every
   non-connector load/unload/`move(...)` transfer. Do not collapse product, carrier,
   and Transporter routes into one generic flow.
4. **Assign IDs.** Give every object a fresh `UUID` and a unique `$SequenceNumber`;
   give every link a fresh connector `UUID`. Stamp the matching class UUID on `Origin`.
5. **Emit object YAML (structure)** under `<New.psfm>\Models\Model\`, one file per
   object, copying the catalog blocks. Encode each link in **both** places
   (`$Successors` on the source, the same connector UUID in the target's
   `$Predecessors`). Bake plain scalars (`Interval`, `ProcTime`, conveyor
   `Length`/`Speed`/`Width`, `MainMU`, `AssemblyMode`), verified `Source.Path`, and
   control-method **path strings** (`EntranceCtrl`/`ExitCtrl`) directly on objects.
6. **Author control methods + `Init`** for runtime-only things: counters, exit
   routing, a chart monitor. Wire `InitCtrl: "Init"` on the frame `$.yaml` only if you
   add an `Init` method. Put a typed/object-ref assignment in `Init` only when its
   serialized representation is not verified.
7. **Validate load:** `scripts/com_validate.ps1 -Model "<New.psfm>\`$.spp"`. A
   `RPC_E_SERVERFAULT` (`-2147417851`) ⇒ bad YAML (wrong `Origin`, missing DataTable
   `$Data:`, baked ref attr) — bisect by moving files out.
8. **Probe topology + functionally test** each method (`run_simtalk.ps1`): walk
   `obj.succ(1)` from the source, check `obj.NumPred`, call each control method and
   assert its return (remember the golden rule — a void return = a silent break).
9. **Simulate and assert the contract:** set `EventController.Realtime := false` and
   `.End := str_to_time("24:00:00")`, `StartSimulation`, poll `IsSimulationRunning()`,
   then execute every `acceptance.simulation` probe. At minimum assert
   `Drain.StatNumIn > 0`; also prove carrier population, AGV movement, shift gating,
   and non-empty KPI tables/Chart bindings when the contract requires them. Pin the
   behavior with a dedicated COM regression.

### Success checklist (clear before declaring done)

- [ ] The engineering contract passes `validate_model_contract.py --require-ready`;
      every implemented object/control/output maps back to a contract ID or an explicit
      implementation-only support object.
- [ ] Every object has a `Name:` and the correct per-model `Origin:` UUID.
- [ ] Every `$Successors` link is mirrored by the same connector UUID in the target's
      `$Predecessors` (and vice-versa) — no dangling half-links.
- [ ] `$SequenceNumber`s are unique within the frame; every `UUID` is unique.
- [ ] Every `DataTable` has a `$Data:` key (even if empty).
- [ ] Every non-scalar/reference field uses a verified representation
      (`Source.Path`, chart `DataTable`, control path string) or has a fixture that
      proves why it must be assigned at runtime.
- [ ] Any Station/object with **multiple `$Successors`** has an `ExitCtrl` that
      `@.move(...)`s **every** MU down some path (no unrouted parts → no jam).
- [ ] `EventController.End` is set as a **time string** (`str_to_time("24:00:00")`),
      not a bare integer.
- [ ] `com_validate.ps1` PASSes, every method returns a non-void value when probed,
      and a simulated day yields `Drain.StatNumIn > 0`.
