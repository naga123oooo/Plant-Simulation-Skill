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
> I pasted a Method YAML with `Program: |+1`, but some body lines have two spaces.

Expected behavior:
- Requires exactly one leading space per SimTalk body line under `Program: |+1`.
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