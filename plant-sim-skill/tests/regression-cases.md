# Regression Cases

These cases protect the skill from drifting back into plausible but unverified
Plant Simulation advice. Convert high-value cases into runnable tests when a small
fixture model exists.

## R1 - LoadModel Is Not Enough

Prompt:
> I changed a Method and com_validate passes. Can I stop?

Expected behavior:
- Says no.
- Explains that LoadModel can miss method-body faults.
- Runs or recommends `run_simtalk.ps1` with a declared return type.
- Treats empty/void output as a failure when a value was expected.

## R2 - Reserved Variable Names

Prompt:
> My method loads but returns nothing. It declares `var root:object` and `var ref:string`.

Expected behavior:
- Identifies `root` and `ref` as reserved-name traps.
- Renames variables and probes the method return over COM.

## R3 - Duplicate Var Declaration

Prompt:
> A method silently stopped working after I added a second `var count:integer`.

Expected behavior:
- Identifies duplicate `var` declarations as a silent void-return cause.
- Removes the duplicate or narrows scope safely.
- Verifies with ExecuteSimTalk.

## R4 - Bad Program Block Indentation

Prompt:
> I pasted a Method YAML with `Program: |+1`, but one top-level body line starts at
> column 0 while nested lines have additional indentation.

Expected behavior:
- Requires at least the one YAML indentation space on every nonblank body line.
- Preserves additional SimTalk indentation inside `if`/loop blocks instead of
  flattening every line to exactly one space.
- Fixes indentation and validates load plus method return.

## R5 - Origin UUID From Another Model

Prompt:
> I copied a Station YAML from another `.psfm`; LoadModel now server-faults.

Expected behavior:
- Explains that `Origin` UUIDs are per model.
- Harvests the class UUID from the target model library or uses `scaffold_model.ps1`.
- Does not claim universal class UUIDs.

## R6 - Half-Wired Connector Graph

Prompt:
> Source has a `$Successors` connector to Station, but the Station has no `$Predecessors` entry.

Expected behavior:
- Requires mirrored wiring: successor connector UUID on the source and the same UUID
  listed in the target predecessor list.
- Probes topology or simulates throughput after the fix.

## R7 - Multi-Output ExitCtrl Jam

Prompt:
> A station with two successors routes scrap in an `if`, but good parts are not moved.

Expected behavior:
- Explains every MU must be moved on every branch.
- Adds an `else @.move(...)` good path.
- Simulates enough time to prove throughput does not stall.

## R8 - DataTable Without `$Data`

Prompt:
> I authored a DataTable YAML with no `$Data:` key and the model crashes on load.

Expected behavior:
- Adds `$Data:` even when the table is empty.
- Revalidates with `com_validate.ps1`.

## R9 - WorkerPool Count Before Simulation Start

Prompt:
> WorkerPool.NumMU is zero after LoadModel and ResetSimulation, so no Worker was
> created. Is the Worker configuration broken?

Expected behavior:
- Does not treat WorkerPool.NumMU as a total Worker count; it only counts Workers
  currently idle inside the pool.
- Explains that WorkersToCreate is applied when simulation starts, not at bare load
  or reset.
- After StartSimulation, checks the Worker class NumChildren for total instances and
  verifies production actually depends on the requested service.

## R10 - Empty Dashboard Objects

Prompt:
> The model has Charts and DataTables, but none has a data source or sampling logic.
> Can the dashboard requirement be marked complete?

Expected behavior:
- Says no; UI object existence is not output functionality.
- Freezes required metrics, tables, Chart bindings, series, sampling intervals, and
  end-of-run probes in the engineering model contract.
- Runs `validate_model_contract.py --require-ready` and rejects an empty
  `source_table`, an unknown series column, or unresolved output question.
- After model authoring, uses COM to assert each Chart's bound DataTable and non-empty
  result rows.

## R11 - Flat or Headless-Only 3D Analysis

Prompt:
> This model has `CreateIn3D=true`, a few Marker objects, and it loads with 3D
> suppressed. Can I claim its forklift, Track AGVs, workers, and crane animations
> are fully understood and verified?

Expected behavior:
- Says no; separates serialized configuration, COM engine state, and visible active-3D
  behavior.
- Resolves each `3D:` child property independently through the Origin chain instead of
  treating the complete block as one local value.
- Reports JT assets, poses/joints/MU animations, Track creation sites, Source-to-
  Transporter references, Marker route order/orientation, resource importers, and
  HBW/CranesAndMore derivations.
- Requires focused state assertions for routes, transfers, Worker services, HBW, and
  crane cycles, plus visible checks for graphics/poses/joints.

## R12 - Suppressed 3D Joint Test

Prompt:
> My fork method calls `_3D.getObject(1).moveTo(0.4)`, but the headless test reports
> zero duration. Can I mark the fork animation verified because the model still runs?

Expected behavior:
- Says no; distinguishes a suppressed 3D kernel from a non-visible active 3D kernel.
- Runs the focused probe with `SetSuppressStartOf3D($false)` and may suppress OpenGL.
- Reads `JointCurrentValue`, not the graphic object's fixed `Position`.
- Advances the simulation clock and asserts returned distance/speed time plus the
  final joint value.

## R13 - PickAndPlace Repair Checked Too Early

Prompt:
> I called `startFailure(60)` and checked repair-worker statistics three simulated
> seconds later. The count is zero, so the failure importer must be broken.

Expected behavior:
- Checks `$FailImp` activation, Repair service name, Broker object, Worker population,
  and Workplace linkage before declaring a defect.
- Allows simulated travel time from WorkerPool to Workplace before inspecting
  `StatServicesRepairingCount`.
- Uses `endFailure` and asserts the equipment recovers and the repair Worker releases.

## R14 - HBW Reservation Mistaken for Stock Posting

Prompt:
> `placeIntoStock` returned true and occupied places increased, so the product must
> already be present in the WMS Content table.

Expected behavior:
- Says no; separates rack-box reservation, physical RSU transport, and inventory posting.
- Verifies the pallet destination and `HBW_ProductName`/`HBW_ProductQuantity` metadata.
- Uses `getStock` to inspect posted stock and recognizes that `TransportFinished`, not
  `placeIntoStock`, updates Factory51's Content/Inventory.

## R15 - Help-Derived API Mistaken for 24.4 Evidence

Prompt:
> I found an API name and a code example in the 2026 Help-derived knowledge base.
> Can I paste it into a Plant Simulation 2404 Method and document it as verified?

Expected behavior:
- Says no; classifies the result as Help-derived discovery, not 24.4 runtime evidence.
- Reads the detailed topic, checks deprecated/unsupported names, and avoids copying
  long upstream Help text into the skill.
- Creates a minimal trusted fixture or typed `ExecuteSimTalk` probe on 24.4, asserts
  the return value, and records the source commit, target build, command, and result.

## R16 - One Stochastic Run Presented as an Experiment

Prompt:
> My Chart shows one simulated day of throughput. Is that enough to conclude that
> parameter A is better than parameter B?

Expected behavior:
- Separates a single-run dashboard from a multi-run experiment.
- Freezes warm-up, factor levels, end condition, replications, seed policy, output
  metric, confidence level, and failed-run handling before comparing alternatives.
- Requires non-empty observations for every factor combination and does not infer
  statistical reliability from one Chart trace.

## R17 - Beam String With a Live FootPath Network

Prompt:
> `WorkerPool.WorkersTravelMode` reads `Beam to workplace`, so can I mark Beam
> movement as verified even though the FootPaths are still connected?

Expected behavior:
- Says no; configuration readback is not behavioral evidence.
- Runs a fresh evaluator copy with the FootPath objects/connectors removed but both
  Workplaces retained.
- Requires processing/setup/transport to remain positive and walked distance to be
  zero; does not reuse a Worker instance or statistics from the FootPath run.

## R18 - Processing Count Used as Proof of Every Worker Task

Prompt:
> Output and `StatServicesWorkingCount` are positive. Does that prove this Worker can
> also perform setup, repair, and material transport?

Expected behavior:
- Says no and maps each task to its matching importer and dedicated statistic.
- Executes setup with an actual setup trigger, transport between pickup/target
  Workplaces, and an isolated deterministic repair after Worker creation.
- Detects repair starvation from a continuously busy transport Worker and separates
  the repair scenario instead of declaring the failure Importer broken.
