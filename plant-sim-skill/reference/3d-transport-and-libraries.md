# 3D Models, Transport Systems, and Application Libraries

Use this reference when a model depends on active 3D, Transporters, Marker routes,
Worker animation, PickAndPlace equipment, HBW3D, or CranesAndMore. The baseline
fixture is `models/Factory51.psfm` in the maintainer repository, tested with Plant
Simulation 2404.

## Evidence levels

Keep three kinds of evidence separate:

1. **Serialized configuration:** static `.psfm` analysis proves an object, inherited
   setting, pose, route reference, importer, or library derivation exists.
2. **Engine state:** headless COM proves the model loads and can return runtime
   object values. It does not prove active 3D animation when 3D/OpenGL is suppressed.
3. **Visible behavior:** an active 3D window proves graphics and movement render.
   One overview run still does not prove every route, joint, transfer, or failure
   branch. Pin those with focused scenarios and state assertions.

Do not label a feature "verified" using evidence from a weaker level.

## The `3D:` YAML block is inherited by child property

`3D:` is a legal top-level YAML key. A model instance can define only
`VisibleGraphicGroups` or `Rotation` while inheriting `Poses`, `MUAnimations`, or
`$Objects` from its class. Therefore:

- parse `3D:` explicitly; an identifier-only top-level-key parser will silently skip it;
- resolve each child key independently through the object's `Origin` chain;
- do not resolve the complete `3D:` text as one scalar block;
- retain the source file and hop count for every effective child property.

The analyzer reports these child properties:

- scalar state: `AnimationObject`, `GraphicGroupNames`, `Mirror`,
  `MUAnimationAreaEnabled`, `MUSideToAttach`, `ObstacleForWorker`, `Rotation`,
  `Scale`, `SynchronizedJoints`, and `VisibleGraphicGroups`;
- named collections: `Poses`, `SelfAnimations`, `MUAnimations`, and `$Objects`;
- sibling `.jt` graphic assets found on the instance or its ancestors;
- `_3D.*` API names referenced by inherited `Program` and `$CustomAttributes` code.

Example commands:

```powershell
py python/resolve_inherited.py "D:\...\Factory51.psfm" `
  --object Milling --attr 3D.Poses

py python/analyze_model.py "D:\...\Factory51.psfm" `
  --format json --output factory51-structure.json
```

Static 3D findings are not authorization to copy JT assets or model code into a new
model. Treat them as a dependency map for independent authoring and testing.

## Animation mechanisms to reconstruct

### Poses and graphic joints

A pose is a named target state for serialized graphic/joint entries. A typical
machine class has multiple named poses and SimTalk that obtains `_3D.Poses`, calls
`moveTo(...)`, and waits for the end pose. A Transporter graphic can instead expose
a prismatic child in `3D.$Objects` with joint velocity and limits; code such as a
fork-lift method moves that joint to a requested height.

For a reconstruction, preserve the semantic contract, not only the picture:

- named moving part and pose names;
- joint type, direction, limits, velocity, acceleration, and interruptibility;
- the control event that starts the animation;
- the condition or callback that confirms it reached the requested state;
- MU attachment side and animation anchor positions.

### MU and Worker animation anchors

`MUAnimations` stores named anchor-point sequences used to place or animate contained
MUs. WorkerPools can inherit multiple animation entries even when the live instance
YAML contains only its worker-count delta. Resolve these anchors from the class, then
verify that the requested Worker service is actually used during a running model.

## Three distinct Transporter patterns

Do not merge these into a generic "AGV exists" statement.

### Transporter created on a Track

The production frames in Factory51 inherit an initializer that creates an AGV class
on a specific `Track` at an explicit start position. Track geometry and successors
form two six-object cycles with charge branches. The analyzer therefore searches all
inherited code in the Track's frame for `<MU class>.create(Track, ...)`; checking only
the Track's own controls misses the creation site.

Required reconstruction facts:

- Transporter class and count;
- exact Track/TwoLaneTrack topology, length, curve segments, and start positions;
- routing/exit controls and battery/charge decision;
- loading and unloading handoffs;
- proof that the fixed Transporter population remains on the route while product
  transfers advance.

### Transporter supplied by a Source onto a road

Factory51's `TruckArrivals` Source resolves `Path` to a `Transporter` class and feeds a
`TwoLaneTrack`-based road. This is different from creating a fixed AGV fleet during
initialization: arrival distribution and Source quantity control the vehicle stream.
Resolve a Source's UUID-valued `Path` to the referenced class before deciding whether
it emits a Part, Container, or Transporter.

### Transporter routed by Markers

Factory51's AGVPool resolves its `AGV` UUID to a Forklift Transporter class. Its
initializer and unloading method call `setRoute([Marker,...])`; Marker
`UseRotationOfMarker` and `3D.Rotation` affect orientation at route points. The same
unloading sequence also changes fork height and waits for
`DestinationWasReached` before transferring the load.

Static analysis should report:

- AGVPool path and resolved Transporter class;
- every Marker position, `UseRotationOfMarker`, and 3D rotation;
- each ordered Marker route and the code source that declares it;
- route completion waits, joint/fork animation calls, and MU transfer statements.

Runtime verification needs a controlled truck/load scenario. Assert route milestones,
fork target states, and final MU ownership; a moving forklift graphic alone is not
enough.

For 3D joints, `Position` is the graphic object's base coordinate, not its animated
joint displacement. In Plant Simulation 2404 the runtime state is
`JointCurrentValue`. The focused maintainer test
[`scripts/test_factory51_fork_3d.ps1`](../../scripts/test_factory51_fork_3d.ps1)
starts the 3D kernel (OpenGL rendering may remain suppressed), calls the inherited
`moveFork` method, advances the event clock, and asserts both returned motion time and
final joint value. With `JointVelocity=0.3`, Factory51 produced:

- `0 -> 0.4`: `1.33333333333333 s`, final value `0.4`;
- `0.4 -> 1.5`: `3.66666666666667 s`, final value `1.5`;
- `1.5 -> 0.05`: `4.83333333333333 s`, final value `0.05`.

Do not run this probe with `SetSuppressStartOf3D($true)`: a suppressed 3D kernel can
make `moveTo` return zero time, which is not evidence that the joint animation works.

## WorkerPool, Workplace, and PickAndPlace

Analyze these as a resource-service graph:

- WorkerPool: `$WorkersToCreate`, Worker class, Broker path, services, and inherited
  Worker/MU animations;
- Workplace: station reference, position, capacity, and allowed services;
- PickAndPlace: process/failure/transport importer blocks, Broker path, service name,
  failure activation, controls, and 3D pose/joint state.

Factory51 contains four WorkerPools, 48 Workplaces, and 14 PickAndPlace objects. The
14 PickAndPlace instances resolve an active `$FailImp` requesting the `Repair` service
through `Broker`. That proves repair-resource configuration exists; a run must still
prove failures request workers and block/recover the intended equipment.

The focused maintainer test
[`scripts/test_factory51_pickandplace_repair.ps1`](../../scripts/test_factory51_pickandplace_repair.ps1)
does that without changing the fixture. It disables only the selected robot's random
failure profile in memory, calls `startFailure(60)`, advances 30 simulated seconds so a
Service worker can physically travel to the Workplace, asserts a positive sum of
`StatServicesRepairingCount`, calls `endFailure`, and verifies recovery plus all six P1
Service workers returning idle. Do not use a three-second probe here: the Broker may
have assigned a Worker that has not reached the Workplace yet.

For deterministic failure scenarios, use the material-flow methods
`startFailure(duration)` and `endFailure`. Assigning `Failed := true` directly is a
different contract: Siemens Help requires an explicit `failImp.import` and later
`failImp.releaseExporters` when manual attribute assignment should also request and
release a repair service. The relevant local Siemens Help slices are PDF pages
2622-2635 (failure importer), 3229/3246 (end/start failure), 3564 (Failed), and
5810-5815 (Worker repair statistics).

## HBW3D and CranesAndMore

An application-library object may retain an ordinary material-flow
`InternalClassType`; for example a portal crane can derive from a library class but
report as `Track`, and a lift can report as `Conveyor`. Classify it by walking the
Origin chain into `ApplicationObjects/<library>/...`, not by object type or name alone.

Factory51 contains model instances derived from:

- `HBW3D`: the Warehouse, WMS, RackLane frames, rack storage, RSUs, sensors, and
  supporting controls;
- `CranesAndMore`: two portal-crane instances, two lifts, and one StorageArea.

Treat library content as a subsystem. Before rebuilding or replacing it, map:

- public entry/exit Interfaces and MU contract;
- stores/racks, lane addressing, occupancy, and WMS place/remove calls;
- crane/lift assignment, reachable area, portal/trolley/hook dimensions and motion
  parameters;
- library initialization/autoexec dependencies and version assumptions;
- KPI and failure behavior at the subsystem boundary.

Do not flatten hundreds of inherited library objects into independently edited YAML
unless the task explicitly requires library reimplementation.

### HBW WMS interface semantics

Keep reservation, physical transport, and inventory posting separate:

- `getStock(table)` clears the supplied table, enables a column index, writes
  `Product`/`Available`, and copies the current `Content` rows. An empty stock snapshot
  legitimately has `XDim=0` and `YDim=0`; assert the headings and relevant cells rather
  than assuming dimensions count the headings.
- `placeIntoStock(pallet, product, quantity) -> boolean` finds and reserves a rack box,
  decrements `NumFreePlaces`, increments `NumOccupiedPlaces`, disables automatic routing,
  assigns the rack box as `Destination`, and attaches `HBW_ProductName` plus optional
  `HBW_ProductQuantity` metadata.
- `placeIntoStock` does **not** by itself post the product into `Content`/`Inventory`.
  Factory51's `TransportFinished` performs that later after the physical rack transport.

[`scripts/test_factory51_hbw_contract.ps1`](../../scripts/test_factory51_hbw_contract.ps1)
pins the first two contracts in a disposable COM process. Starting from the one-second
initialized WMS (`500` free, `0` occupied), it created an isolated probe pallet,
reserved `.Warehouse.RackLane5.RackLeft[1,1]`, and observed `499` free / `1` occupied.
The complete RSU transport and `TransportFinished` inventory update remain a separate
focused scenario.

## Factory51 baseline evidence (2404)

Static validation and analysis observed:

- 1,593 YAML files, 1,592 indexed objects, 466 serialized connectors, zero structural
  errors, and 95 JT assets;
- 754 model-tree objects, all resolving `CreateIn3D=true`; 293 model objects resolve a
  local or inherited JT asset;
- 10 Track objects, one TwoLaneTrack, four Markers, one AGVPool, four WorkerPools,
  48 Workplaces, 14 PickAndPlace objects, six LockoutZones, 334 HBW3D-derived model
  instances, and five CranesAndMore-derived model instances;
- two Track AGV creation sites, five Marker-route sequences, and a Truck Source whose
  `Path` resolves to a Transporter class.

`com_validate.ps1 -TrustModel` loaded the model successfully with
`Tecnomatix.PlantSimulation.RemoteControl.24.4`. A visible active-3D run opened the
complete factory scene and showed transport equipment changing position; reset returned
simulation time to zero.

The maintainer regression
[`scripts/test_factory51_advanced.ps1`](../../scripts/test_factory51_advanced.ps1)
runs five simulated minutes with RealTime disabled and asserts:

- eight AGVs exist, with four physically contained on each production Track;
- one Forklift exists in AGVPool;
- TruckArrivals and SupplyRoad counters advance;
- StoreEntry and the CranesAndMore StorageArea counters advance, proving the truck
  unloading flow crosses the Marker-forklift and crane-storage subsystem boundaries;
- the MultiPortalCrane creates at least one portal;
- HBW WMS registers five RackLanes with 440 free and 60 occupied places;
- six ordinary production Workers plus the Worker-derived Service class exist, and
  the two ServiceTeams create 12 repair-service Worker instances;
- the selected P1/P2 PickAndPlace failure configurations are active at runtime.

The pinned snapshot is
`agv=8|p1Track=4|p2Track=4|forklift=1|trucksOut=2|roadIn=2|storeEntryIn=6|storageIn=5|storageNumMU=2|cranePortals=1|wmsLanes=5|wmsFree=440|wmsOccupied=60|workers=7|service=12`.
Exact random truck/storage counts remain informational; the test asserts positive flow,
not those exact values. Three additional focused regressions now pin active-3D fork
joint motion, deterministic PickAndPlace repair-service dispatch/recovery, and the HBW
`getStock`/`placeIntoStock` reservation contracts. Exact Marker route milestones and
final MU ownership, the physical HBW RSU transport/`TransportFinished` posting, and
complete crane remove/store cycles remain pending.

## Validation checklist

1. Run `validate_psfm.ps1`; treat centered 3D layouts separately from new zero-origin
   2D quadrant guidance.
2. Generate JSON with `analyze_model.py`; inspect `three_d`, `marker_transport`,
   `track_transport`, `worker_resources`, and `application_libraries`.
3. Review embedded code before using `-TrustModel`.
4. Load headless and assert non-3D object/configuration facts over COM.
5. Open a visible active-3D scene for graphics, poses, and joints.
6. Run focused scenarios for each transport/resource/library mechanism and assert
   model state as well as visible movement.
7. Reset without saving the source fixture; build regression models/tests for any
   capability promoted from introspected to verified-from-scratch.
