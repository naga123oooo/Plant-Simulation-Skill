# Resources & Advanced Objects (ParallelStation, Dismantle, Workers, Shifts)

Notes for objects beyond the basic line, learned by **introspecting the Siemens
"Small Parts Production" demo over COM** and cross-checking the Siemens docs. Each
item is tagged with how strongly it's verified:

- ✅ **authored-from-scratch + simulated** (highest confidence)
- 🔎 **introspected/researched** (read from a live model or docs; not yet built from scratch here)

## ParallelStation ✅

A single station with an internal grid of identical parallel places — N parts in
process at once. Built from scratch and simulated (see repository `../models/` fixtures).

```yaml
InternalClassType: ParallelStation
Name: PreProd
Coordinate3D: [6,-8,0]
Origin: 300afeb6-bf59-441a-b6d6-48b7f61cb871   # skeleton ParallelStation class UUID
UUID: <fresh-guid>
ProcTime: 60
XDim: 2          # grid width  -> XDim*YDim parallel places (here 4)
YDim: 2          # grid height
$SequenceNumber: 3
$Successors: [ ... ]
$Predecessors: [ ... ]
```

Wires exactly like a Station. Capacity = `XDim*YDim`; effective rate ≈
`XDim*YDim / ProcTime`. Utilization is read via `StatWorkingPortion`; blocked time
uses `StatBlockingPortion` (not the plausible but invalid `StatBlockedPortion`).

## DismantleStation 🔎

Separates an assembled MU / unloads parts from a carrier (the inverse of an
AssemblyStation). In the demo, `Unload` is a `DismantleStation` with
`ResourceType: "Transport"` and **two** successors (the dismantled part path and the
carrier/pallet return path):

```yaml
InternalClassType: DismantleStation
Name: Unload
Origin: dc2aa436-c7ff-4d31-ab01-1e2a950e5cb4   # skeleton DismantleStation class UUID
UUID: <fresh-guid>
$Successors:   # successor 1 = main MU path, successor 2 = dismantled-parts path
- { ... }
- { ... }
$Predecessors: [ ... ]
```

What gets sent where is governed by the dismantle table / mode (which parts come off
onto which exit). Authoring that table from scratch is not yet verified here — start
from `ProcTime` + two successors and probe behavior over COM before relying on it.

## Workers: WorkerPool + Broker + Workplace + station Importer ✅

**Verified from scratch + simulated** (repository `../models/WorkerTest.psfm`): a station with an
activated processing-importer requesting the `"Processing"` service ran at full rate
with one worker (59 parts/hr at 60 s/part) and **stalled to 0** with zero workers —
proving the worker is genuinely required, not decorative.

### The minimal recipe (4 objects + one block on the station)

1. **Broker** named `"Broker"` — `InternalClassType: Broker`, `Name: Broker`.
2. **WorkerPool** — `BrokerPath: "Broker"`, a travel mode, and a create-list:
   ```yaml
   InternalClassType: WorkerPool
   Name: WorkerPool
   Origin: <skeleton WorkerPool class UUID>
   BrokerPath: "Broker"
   WorkersTravelMode: "Beam to workplace"   # avoids needing FootPaths headless
   $WorkersToCreate:
   - [<skeleton Worker class UUID>,1,~,-1,-1,"",[]]   # [workerClassUUID, count, ...]
   ```
   The skeleton's base **Worker** class already declares `$Services: ["Processing",
   "Set-up","Failure"]`, so a created worker can perform `"Processing"` out of the box.
   `$WorkersToCreate` is applied when the simulation starts: both immediately after
   `LoadModel` and after `ResetSimulation`, `.Resources.Worker.NumChildren` can still
   be `0`; after `StartSimulation` it becomes the configured count. `WorkerPool.NumMU`
   only counts Workers currently idle inside the pool, so it may be `0` while a Worker
   is at a Workplace. Assert total created Workers with the Worker class's
   `NumChildren` after the run has initialized.
3. **Workplace** — ties a worker to the station it serves:
   ```yaml
   InternalClassType: Workplace
   Name: Workplace_MS1
   Origin: <skeleton Workplace class UUID>
   Station: "MS1"
   ```
4. **On the station**, activate the processing importer requesting one `"Processing"`
   worker via the Broker:
   ```yaml
   $ProcImp:
    Active: true
    Services:
    - [~,["Processing",1]]      # [~,[serviceName, count]]
    Priority: 0
    Interruptiple: false
    ReleaseAllServices: true
    BrokerPath: "Broker"
    RequestCtrl: null
    ReceiveCtrl: null
    ReleaseCtrl: null
   CommonResources: true
   ```

### Worker travel modes: prove behavior, not the mode string ✅

C08 verifies the three primary Worker travel mechanisms on Plant Simulation 24.4:

| Mechanism | Required model structure | Runtime evidence |
|---|---|---|
| `Walk along footpaths` | Connected WorkerPool → FootPath/Workplace resource network | Positive `StatTraveledDistance` and `StatServicesEnRouteToJobCount` while jobs complete |
| `Beam to workplace` | Workplaces, but no FootPath route is required | The same jobs complete in an evaluator copy without the FootPath network; walked distance is `0` |
| `Move freely within area` | A saved 3D-capable Frame with accessible Workplaces, obstacle settings, and a valid free-walking route | Positive en-route count and distance in the reviewed Factory51 repair fixture |

`WorkersCanWorkRemotely` is a separate service policy, not a fourth travel network.
Test it only when the contract calls for remote work, and distinguish “the Worker can
serve without reaching a Workplace” from physical movement.

Merely drawing a FootPath between the WorkerPool and Workplace is insufficient: the
Worker stays idle in the pool and no service is performed. Set
`WorkersTravelMode: "Walk along footpaths"` and connect the resource objects with
ordinary target-model Connector records:

```text
WorkerPool --Connector--> FootPath --Connector--> Workplace
```

Persist the mirrors exactly as for material flow: WorkerPool `$Successors` points to
the FootPath; FootPath `$Predecessors` contains that connector UUID and its
`$Successors` points to the Workplace; Workplace `$Predecessors` contains the second
connector UUID. Use the target model's Connector class UUID as each embedded
connector `Origin`. Align the FootPath start with the WorkerPool and its end with the
Workplace, and keep `Length` consistent with `$CurveSegments`.

Prove the path dynamically, not from coordinates or a one-second location snapshot.
The current C08 FootPath run records positive output plus positive walked distance and
en-route count. A zero-Worker evaluator copy must still produce zero output.

Important: changing `WorkersTravelMode` to `"Beam to workplace"` while leaving the
FootPath connector graph intact does **not** prove Beam behavior. In the verified
combined task model, the property read back as Beam but the Worker still traversed
the connected path and accumulated distance. For a pure Beam counterfactual, use a
fresh model copy, remove the FootPath route, retain the Workplaces, then assert the
same jobs complete with zero walked distance.

Free movement has a different boundary. A minimal 2D folder model with only
`WorkersTravelMode: "Move freely within area"` produced no dispatch; Factory51's
saved 3D scene did dispatch repair Workers and recorded positive distance. Treat the
mode string as configuration only until a reviewed 3D fixture proves reachability.

Do not reject a valid model because `.Resources.Worker.NumChildren` or
`WorkerPool.NumMU` is zero before `StartSimulation`: creation occurs at start, and
`WorkerPool.NumMU` later counts only Workers currently idle at home. A Worker walking
on FootPath or working at Workplace makes the pool count zero while total runtime
population remains one.

Get the skeleton Worker/WorkerPool/Workplace/Broker class UUIDs from
`templates/empty.psfm/Resources/<Type>.yaml` (or `scaffold_model.ps1` reads them).
The offered Worker service name and requested Importer service name must match exactly.

### Worker job matrix: processing, setup, repair, transport ✅

Do not reduce Worker qualification to `StatServicesWorkingCount`. C08 now executes
four job families in isolated scenarios and checks each dedicated statistic:

| Job | Request interface / YAML block | Key configuration | Runtime statistic |
|---|---|---|---|
| Processing | `.imp` / `$ProcImp` | `Processing`; normally `ReleaseAllServices: true` | `StatServicesWorkingCount` |
| Setup/changeover | `.setupImp` / `$SetupImp` | `Set-up`; when separately requested, `$ProcImp.CommonResources: false` | `StatServicesSetupCount` |
| Repair | `.failImp` / `$FailImp` | matching repair service such as `Repair`; valid `$Failures` profile | `StatServicesRepairingCount` and `StatServicesRepairingTime` |
| Worker transport | `.transportImp` / `$TransportImp` | pickup and target Workplaces, `MUTarget`, `WaitForFreeTarget` | `StatServicesTransportingCount` |

For Worker transport, the pickup object and destination station each need a
Workplace. The Source may have no material-flow successor: activate its transport
Importer, set `MUTarget` to the destination Workplace, and let the Worker carry the
MU. Positive downstream output plus a positive transporting count proves the
handoff; an object graph alone does not.

For setup, enable both processing and setup Importers, configure an actual setup
trigger such as `SetupAfterNumParts`, and use a different service reservation when
the operations are meant to be observed separately. Assert both working and setup
counts.

For repair, disable the stochastic failure profile only in memory and call
`startFailure(duration)` after Workers exist. Give the Worker enough simulated time
to travel. If continuous transport demand occupies the only Worker, isolate the
repair scenario by disabling the transport Importer before triggering the failure;
otherwise task starvation can masquerade as a broken failure Importer.

Exporter order-control task type codes are `0` failure/repair, `1` setup, `2`
processing, and `3` transport. Prefer the named importer interfaces and dedicated
statistics in maintainable tests; use numeric codes only when that API requires them.

### Full concept (how the pieces relate)

- **WorkerPool** — holds the Workers; references the **Broker** and a **ShiftCalendar**.
  Workers live here when idle. Travel mode (free move / FootPath / teleport) is a
  WorkerPool setting.
- **Broker** — matches service *requests* (from station Importers) to free Workers.
- **Workplace** — `Station: "MS1"` ties a workplace to the station a Worker services;
  the Worker travels to the Workplace to work.
- **Station Importer** — on the station, the **Importer must be activated**, with a
  **Services** list and the **Broker** name set. The station then requests a worker
  (a "service") for each part; the Broker dispatches one. Multiple simultaneously
  requested services must *all* be available before the Broker assigns them.
- **ShiftCalendar** — `ShiftcalendarObject: "ShiftCalendar"` on each controlled object
  + a `$Resources:` list of the controlled resource UUIDs + a `$ShiftPlan` table of shift
  times. Defines working hours, so production only runs during shifts. **Verified from
  scratch — see the ShiftCalendar recipe below.**

Sources: [Worker](https://docs.plm.automation.siemens.com/content/plant_sim_help/15.1/plant_sim_all_in_one_html/en_US/tecnomatix_plant_simulation_help/objects_reference_help/resource_objects/worker/worker_object.html),
[WorkerPool](https://docs.plm.automation.siemens.com/content/plant_sim_help/15.1/plant_sim_all_in_one_html/en_US/tecnomatix_plant_simulation_help/objects_reference_help/resource_objects/workerpool/workerpool.html),
[Model Workers with Importer, Broker and Exporter](https://docs.plm.automation.siemens.com/content/plant_sim_help/15.1/plant_sim_all_in_one_html/en_US/tecnomatix_plant_simulation_help/step_by_step_help/modeling_the_material_flow/modeling_workers_and_the_jobs_they_do/model_workers_with_importer_broker_and_exporter/model_workers_with_importer_broker_and_exporter.html).

## ShiftCalendar — shift-gated production ✅

Built from scratch + simulated (repository `../models/ShiftTest.psfm`): a single 8 h shift cuts a
worker-gated station from **1439 → 480 parts/day** (exactly 8 h × 60/min of a 24 h day,
`StatWorkingPortion = 0.333`); a Mon–Fri shift run a full week gives **2400** (5 × 480,
weekends idle, `StatWorkingPortion = 0.238 = 40 h / 168 h`). The clock starts Mon
`2024-01-01 06:00` (`EventController.Date`).

A `ShiftCalendar` is a **`Resources/` library object**; place one instance in the frame:

```yaml
InternalClassType: ShiftCalendar
Name: ShiftCalendar
Coordinate3D: [13,-2,0]            # keep in +X / -Y quadrant
Active: true
Origin: <skeleton ShiftCalendar class UUID>   # templates/empty.psfm Resources/ShiftCalendar.yaml
UUID: <fresh-guid>
$ShiftPlan:
- ["Day",6:00:00,14:00:00,true,true,true,true,true,false,false,""]
$Resources:                       # UUIDs of the objects this calendar gates
- <WorkerPool UUID>
- <Station UUID>
```

- **`$ShiftPlan` row** = `[Name, Start, End, Mon, Tue, Wed, Thu, Fri, Sat, Sun, "breaks"]`.
  Times are **bare** (`6:00:00`, not quoted). Weekday flags are `true`/`false`. The breaks
  string is e.g. `"9:00-9:15; 12:00-12:45"` (empty `""` = no breaks). Add more rows for
  multiple shifts (`"Shift-1"`, `"Shift-2"`, …).
- **Wire each controlled object** with `ShiftcalendarObject: "ShiftCalendar"` (relative
  `"~.ShiftCalendar"` from a sub-frame) — set it on the **WorkerPool** *and* the gated
  stations. List the same objects' UUIDs in the calendar's `$Resources`.
- **Tie workers to a shift**: in `WorkerPool.$WorkersToCreate`, put the shift name in slot 3
  (was `~`): `[<WorkerUUID>,1,"Day",-1,-1,"",[]]`. A worker bound to `"Day"` only works that
  shift, so off-shift the station gets no `"Processing"` worker and **stalls** — that is what
  gates output. (Gate the station too for belt-and-suspenders.)

So shift-gating layers on top of the worker recipe above: without a worker the station
stalls (proven), and the ShiftCalendar makes the worker unavailable outside its shift.

## Carrier merge: sensors + inline-method `$CustomAttributes` + `waitingCarrier` ✅

How to hand a carrier from one belt onto another (the `pickUpCarrier` /
cross-transfer mechanism). Built and COM-verified from scratch in
repository `../models/CarrierMergeTest.psfm` — **10 of 10** carriers merge from a side belt onto the
main belt. The three primitives — proven loadable/executable from scratch:

0. **The carrier must be a `Container`, not a `Part`.** A `Source` left alone emits its
   default MU (`.MUs.Entity`, a **Part** — a workpiece that can't carry anything). A
   pallet/carrier that ferries other MUs is a **`Container`**; an AGV that drives itself
   is a **`Transporter`** (`AutomaticRouting: true`). Point the feeder source at the
   right class explicitly:
   ```yaml
   InternalClassType: Source
   Name: carrierSrc
   MUSelection: "Constant"
   Path: <Container-class UUID, e.g. .MUs.Container>   # NOT the default Part
   ```
   (`Source.Path` is COM-readable to confirm: `carrierSrc.Path` → `.MUs.Container`.)
1. **Inline method-typed `$CustomAttributes`, written in SimTalk 2.0.** A control method
   need not be a separate `Method` object; attach it to the belt itself and reference it as
   `"self.<name>"`. Use **2.0** syntax (`UsingNewSyntax: true`): no `is/do/…end;` wrapper,
   `if cond` without `then`, `end` without a trailing `;`:
   ```yaml
   $CustomAttributes:
   - { Name: waitingCarrier, ID: 1, DataType: object, Value: "" }
   -
    Name: pickUpCarrier
    ID: 2
    DataType: method
    Value: |+1
     -- one short-circuit guard: .move is only attempted when a carrier is staged,
     -- and the slot is cleared only after the move actually succeeds
     if ?.waitingCarrier /= void and ?.waitingCarrier.move(?)
         ?.waitingCarrier := void
     end
    UsingNewSyntax: true
   ```
   `?` = self (the belt). The block scalar is `Value: |+1` (content indented one space past
   the `Value:` key). SimTalk's `and`/`or` **short-circuit**, so the single guard replaces
   the old nested `if … then if … then` and never calls `.move` on a void slot.
2. **`$Sensors`** fire a control at a fractional belt position:
   ```yaml
   $Sensors:
   -
    Id: 1
    $CreatedHere: true
    Position: 0.5
    FromEnd: false
    Control: "self.pickUpCarrier"
    Destination: null
    Front: true
    Rear: false
    BookPosition: false
    IfDestination: true
    LightBarrierMode: false
   ```
   (`Position` is 0–1 along the belt; `PositionAbs` is in length units.)
3. **Cross-object handoff** (also 2.0). A side/feeder belt (use `AutomaticStop: true`, no
   successor so carriers queue) has a sensor → `registerCarrier` that does
   `current.mainBelt.waitingCarrier := @` — one object stages the arriving carrier (`@`),
   another picks it up. The destination belt's sensor then runs `pickUpCarrier` to `move`
   it on. (`current` = the containing frame inside a control method; an absolute
   `.Models.Model.mainBelt` path also works.)

Do not shorten Plant's serialized sensor/custom-attribute mappings just because ordinary
YAML permits inline maps. In the empty scaffold, an abbreviated sensor entry that omitted
`Destination`, `BookPosition`, and `IfDestination` loaded without error but produced
`NumSensors=0`; an inline custom object entry was also absent. After authoring, assert
`NumSensors` and the custom member over COM. If only an entry event is needed, a separate
Method referenced by `EntranceCtrl` is a simpler verified alternative.

**Full bidirectional cross-transfer** (the demo's `CrossTransfer`, a `Track`): `ExitCtrl`
= `unloadPart` (stop car, `Part.move(succ,1)`, else `succ.waitingCarrier := Part`),
`BwExitCtrl` = `loadPart` (pick a `finished` part off the predecessor onto the car). Its
purpose is **merging a second line** (e.g. a PreProduction feeder) into the main flow — so
it's only meaningful in a model that has two flows to join, not a single recirculating loop.
With the short-circuit `pickUpCarrier` above, a finite batch drains fully (10/10); for a
continuous feeder you still restart it after a pickup (`CSC.stopped := false;
CSC.backwards := true;`).

> **Author it yourself in 2.0 — don't transplant the demo's code.** The demo's controls
> are 1.0 (`UsingNewSyntax: false`, `is/do/…end;`) and lean on a surrounding framework;
> copying them verbatim yields dead code. Reproduce the *mechanism* (stage → sensor →
> short-circuit move) in clean 2.0 instead.

### Loading parts onto pallets (Container load/unload) ✅ — live in `NewAssembly.psfm`

The demo's actual purpose for the merge is **loading workpieces onto the recirculating
pallets**, processing them, then unloading. Both primitives are COM-verified, and the
mechanism runs live in repository `../models/NewAssembly.psfm` (a PreProduction feeder merged into the
closed pallet loop — ~829 finished parts in a simulated day):

- **Load** a Part into a Container: `part.move(pallet)` — the part leaves its belt and goes
  *inside* the container (`pallet.NumMU` 0→1, `part.location == pallet`). A `Container`'s
  internal class name is `Goods`.
- **Unload** it back out: `pallet.MU(1).move(targetStation)` returns `true`, drops
  `pallet.NumMU` to 0, and the part lands at the station (which can have **no connector** —
  `.move(obj)` delivers directly).

Wiring (all SimTalk 2.0 inline `$CustomAttributes` + `$Sensors`):

| Object | attr / method | fires on |
|--------|---------------|----------|
| `PartSrc` → `Feeder` | `Feeder.stagePart`: `current.F0.waitingPart := @` | feeder sensor (front part) |
| `F0` (loop entry) | `loadPart`: `if ?.waitingPart /= void and @.NumMU = 0 then ?.waitingPart.move(@); ?.waitingPart := void end` | F0 sensor (`@` = passing pallet) |
| `F11` (loop exit) | `unloadPart`: `if @.NumMU > 0 then @.MU(1).move(current.Unload) end` | F11 sensor |

`@.NumMU = 0` ensures only an **empty** pallet takes a part (caps it at one); the `Feeder`
uses `AutomaticStop: true` + no successor so parts queue until a pallet is ready. Set the
feeder `Source` to emit **`.MUs.Part`** and the loop `Source` to emit **`.MUs.Container`**.

## Closed-loop / cornered Conveyor layout ✅

An equally verified no-sensor form is used by `SmallPartsCarrierLoopSkillTest.psfm`:
`LoadStation` is exit-locked as a one-part staging queue, while `F0.EntranceCtrl`
executes `current.LoadStation.MU(1).move(@)` under the guards
`current.LoadStation.NumMU > 0` and `@.NumMU = 0`. This directly loads the queue head into
the passing empty fixture and is easier to prove with external Method/counter assertions.

That fixture also pins the full two-Track cross-transfer mechanism. Each Track's newly
authored `InitCtrl` creates one `.MUs.Transporter`; forward/backward exit controls load
a carrier, traverse the Track, unload it, reverse, and park. Assert both Track
`NumMU=1`, both runtime MU class names (`Vehicle`), and both trip counters. A Track and
its connector edges alone do not prove an AGV exists or moves.

Built and simulated from scratch in the repository loop fixtures
`../models/NewAssembly_loop4.psfm` and `../models/NewAssembly_loop10rect.psfm`:
finite pallet sources feed a conveyor graph whose return edge recirculates the pallets.

For a loop made from **separate straight Conveyor objects**, corners come from each
object's `ObjectAngle`. Use `0|90|180|270` to point belts along ±X / ±Y; chain four
of them and point the last belt's successor back at the first to close the loop:

```
C1 (ObjectAngle 0,   runs +X) → C2 (90, +Y) → C3 (180, -X) → C4 (270, -Y) → back to C1
```

For a **single polyline/curved Conveyor**, geometry does come from resolved
`$CurveSegments`; do not replace it with straight objects when reconstructing an
existing layout. `python/compare_layout.py` compares segment rows and path lengths.

- Each belt: `Origin` = the model's Conveyor class UUID, plus `Length`, `Speed`,
  `ObjectAngle`, and the usual `$Successors`/`$Predecessors`. The closing belt (C4)
  lists C1 as its `$Succ`; C1 then has **two** predecessors (the loop's feed connector
  **and** C4's connector).
- Cap the feed so pallets circulate instead of flooding: `Source.Number: N` (default
  `-1` = infinite). With `Number: 3` exactly 3 MUs live on the loop forever.
- **`$CurveSegments` for curved track — copy the real format, don't guess.** Hand-guessed
  multi-point forms (`0,[p],[p]` / `0,[p],0,[p]`) make `LoadModel` fail with
  `-2147023170`. The real format uses typed segments, e.g. `F0`: `- 0` / `- [-90,5,0]`
  / `- [0,90,2,0]` / `- [0,3,0]` (90° bend radius 5, …). You **can** reproduce a curved
  layout: the geometry lives in the model's **module snapshot**
  (`UserObjects/Modules/<…_initialState>/`) where every conveyor has `Coordinate3D`,
  `Length` and the full `$CurveSegments` — read those and write them verbatim onto your
  from-scratch conveyors. Segments are relative to `Coordinate3D`: either preserve the
  frame's centered `AxesOrigin` and exact positions, or apply one uniform offset for a
  zero-origin frame. Verify the result with `python/compare_layout.py`. Verified by
  rebuilding the Small-Parts racetrack from scratch with its real curves
  (repository `../models/NewAssembly.psfm`). Right-angle `ObjectAngle` corners remain the option when
  no curve data exists.

## Parametric demos (times in tables, not on the object) 🔎

In "Small Parts Production", the MS*/AS* stations have `ProcTime: 0` and `Source.Interval: 0`
— processing times and release are **data-driven** (part-type parameter tables + an
Orders table, applied at runtime by a user-object "LoadStation"). When you build a
clean analog from scratch, put representative times directly on the objects; you will
not reproduce a parametric model by reading static YAML alone.
