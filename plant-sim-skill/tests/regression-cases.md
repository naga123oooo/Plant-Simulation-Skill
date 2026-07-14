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
