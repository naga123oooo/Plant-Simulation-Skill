---
name: plant-sim-skill
description: >
  Expert assistance for Siemens Tecnomatix Plant Simulation and the SimTalk 2.0
  language. Use for: writing/reviewing/debugging SimTalk 2.0 methods; building or
  editing models (frames, stations, MUs, resources, connectors, data tables,
  dialogs); editing the YAML-serialized .psfm folder model directly; automating
  experiments; and especially VALIDATING any change by driving Plant Simulation
  headless over COM with PowerShell. Trigger on mentions of Plant Simulation,
  SimTalk, .spp/.psfm/.psobj files, Model Assistants, or RemoteControl COM.
version: "2.1.0"
license: internal
---

# Plant Simulation & SimTalk 2.0 — Vibe-Coding Skill

A portable, **self-contained** skill for developing and testing Siemens Tecnomatix
Plant Simulation models and SimTalk 2.0 code. Every non-obvious fact here was
**verified by driving Plant Simulation 2404 over COM** — not guessed from docs.
The headline capability is a tight **edit → validate-over-COM → fix** loop that
catches the errors LoadModel silently swallows.

## When to use this skill

- Writing, reviewing, or debugging **SimTalk 2.0** methods.
- Editing a **`.psfm` folder model** directly (per-object YAML files).
- Building/copying objects: stations, MUs, connectors, methods, variables, data
  tables, dialogs, Python modules, sub-frames, whole Model Assistants.
- **Validating** any model change headless via the PowerShell + COM harness.
- Cross-version / cross-instance object transfer (string serialization, sockets,
  `writeObject`/`loadObjectAs`).

## The golden rule (read this first)

> **`LoadModel` does NOT catch method-body errors.** A SimTalk method with a
> compile or runtime fault just **returns `void` at call time** with no error and
> no load failure. So "the model loads" proves nothing about your code. You MUST
> **functionally test every method** by calling it via COM `ExecuteSimTalk` and
> checking the return value. This single fact drives the whole workflow.

Corollary traps that this rule exposes (full list in
[reference/gotchas.md](reference/gotchas.md)):
- Naming a var `root` or `ref` (reserved) silently turns the **whole method** into
  a no-op returning `void`. No error anywhere.
- Re-declaring the same `var` name twice in one method silently breaks it.
- `var p:array` / `var x:integer[2,*]` are invalid type decls that silently break
  the method.
- Any mid-loop abort in a string-accumulating method **discards the entire
  accumulated string**, not just the current node — one throwing node nukes
  everything. Guard risky reads.

## Workflow: edit → validate → fix

1. **Edit** the YAML object file(s) under `<model>.psfm/...`. The `.psfm` loads by
   scanning the folder — no manifest — so adding/deleting object `.yaml` files just
   works.
2. **Validate load**: `scripts/com_validate.ps1` opens the model headless. If it
   FAILs with `RPC_E_SERVERFAULT` (`-2147417851`) the YAML is bad (wrong `Origin`
   UUID, duplicate vars, bad indentation). Bisect by moving files out.
3. **Functionally test** each changed method:
   `scripts/run_simtalk.ps1 -SimTalk "->string; return .path.MyMethod(args)"`.
   A bare/empty return where you expected a value ⇒ a silent method break (re-read
   the gotchas).
4. **Run the clock** with `scripts/run_sim.ps1` when the change affects flow,
  throughput, controls, or KPIs.
5. **Write a PASS/FAIL test** (`scripts/test_template.ps1`) so the behavior is
  pinned. Run the relevant suite after each change.

## Reference files

| File | What's in it |
|------|--------------|
| [reference/simtalk-house-style.md](reference/simtalk-house-style.md) | **The crown jewel.** Verified SimTalk 2.0 conventions, object/dialog/table/socket APIs, the InternalClassName map, reserved words, and every trap learned by COM-probing 2404. Start here for any code. |
| [reference/simtalk-quickref.md](reference/simtalk-quickref.md) | Language syntax + verified built-ins (distributions, conversions, scheduling, strings, tables, arrays). |
| [reference/com-testing.md](reference/com-testing.md) | The PowerShell + COM testing recipe: ProgID, `ExecuteSimTalk` return-type rule, headless flags, how to read return values, two-process socket testing, error-code decoder. |
| [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md) | The `.psfm` folder model format: per-object YAML, the **per-model `Origin` UUID table** (required) + harvest recipe, `Program:`/`PythonCode:` block scalars, `$CustomAttributes`/`$Elements`/`$IconArray`, dialog YAML, assistant wiring. |
| [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) | **Copy-ready verified YAML** for the core object set (Source, Conveyor, Station, Buffer, AssemblyStation, Drain, Method, Variable, DataTable, Chart) + the wiring-graph encoding. Extracted from the proven ExampleModel. |
| [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md) | **Authoring a working production line as `.psfm` YAML** — the connection graph, structure-vs-`Init` split, `InitCtrl` wiring, **the vibe-coding procedure (NL → model) + success checklist**, and how to validate by simulating. Verified by building a 13-object assembly line from scratch. |
| [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) | Beyond the basic line: **ParallelStation** (verified), DismantleStation, and the **Worker/WorkerPool/Broker/Workplace/Importer + ShiftCalendar** mechanism — learned by introspecting the Siemens demo over COM. Flags what's verified vs. still-to-build. |
| [reference/gotchas.md](reference/gotchas.md) | The full hard-won trap list — read before debugging anything mysterious. |

## Skill-building assets

| File | Purpose |
|------|---------|
| [ROADMAP.md](ROADMAP.md) | Maintainer roadmap: coverage status, verification rules, and next jobs for growing the skill. |
| [templates/method.yaml](templates/method.yaml) | Fill-in Method object template using the verified `Program: |+1` pattern. |
| [templates/object.yaml](templates/object.yaml) | Generic object/connector YAML template for frame authoring after `scaffold_model.ps1`. |
| [templates/com-functional-test.ps1](templates/com-functional-test.ps1) | Copyable functional-test scaffold for proving one behavior via COM. |
| [tests/regression-cases.md](tests/regression-cases.md) | Regression prompt set for silent failures, bad origins, broken wiring, and multi-output jams. |

## Scripts (portable, no external deps)

| Script | Purpose |
|--------|---------|
| [scripts/scaffold_model.ps1](scripts/scaffold_model.ps1) | Clone the empty `.psfm` skeleton to a new path; print the per-model class UUIDs (`Origin`s) + fresh instance UUIDs. The start of any from-scratch build. |
| [scripts/com_validate.ps1](scripts/com_validate.ps1) | Load a model headless, optionally run one SimTalk probe; PASS/FAIL + exit code. |
| [scripts/run_simtalk.ps1](scripts/run_simtalk.ps1) | Load a model and run an arbitrary SimTalk expression, printing the result. |
| [scripts/run_sim.ps1](scripts/run_sim.ps1) | Load + **run the clock** to `-End` headless at full speed (forces `EventController.RealTime` off — see the trap in com-testing.md), then print `-Probe` expressions. Use for throughput. |
| [scripts/test_template.ps1](scripts/test_template.ps1) | Copy-and-fill template for a self-contained PASS/FAIL functional test. |
| [scripts/test_vibe_e2e.ps1](scripts/test_vibe_e2e.ps1) | End-to-end proof: load a from-scratch model, simulate one day, assert topology + `Drain.StatNumIn > 0`. |

The seed model for from-scratch authoring is [templates/empty.psfm/](templates/empty.psfm/)
(see [templates/README.md](templates/README.md)).

**Python COM** (alternative to PowerShell): [python/psim.py](python/psim.py) drives the
same RemoteControl interface via `pywin32` — importable (`PlantSim`) or CLI
(`py psim.py version|validate|run|sim`). See [python/README.md](python/README.md).
Use it for multi-process control, KPI scripting, and side-by-side model comparison.

**Resolve inherited attributes** (read/replicate an existing model): a `.psfm` is an
inheritance graph — a live object stores only its *deltas* and inherits everything else up
the `Origin` chain. This applies to geometry (`Coordinate3D`/`$CurveSegments`) **and to
method bodies (`Program`), table content (`$Data`), `ProcTime`, controls, …** (see
`reference/psfm-yaml-format.md`). [python/resolve_inherited.py](python/resolve_inherited.py)
(stdlib only, no COM) indexes a model and walks each object's chain to report the
*resolved* value + the ancestor that defines it:
`py resolve_inherited.py <model.psfm> --object MS1` (chain + geometry + Program/$Data),
`--object QualityCheck --attr Program`, `--frame Assembly1 --mf [--emit]` (layout table /
paste-ready YAML), `--inherited Program` (audit which objects inherit an attribute).

All scripts default to `Tecnomatix.PlantSimulation.RemoteControl.24.4`; override
with `-ProgID` for another installed version (e.g. `...RemoteControl.25.4`).

## Environment assumptions

- Windows with Plant Simulation installed and its COM RemoteControl registered.
- PowerShell drives COM directly (`New-Object -ComObject`). No Python/pywin32 needed.
- The model is a **`.psfm` folder** (YAML per object); the COM entry point is the
  `$.spp` inside it: `"<model>.psfm\$.spp"` (escape the `$` in PowerShell as `` `$ ``).

> **Security note:** copying/serializing an object copies its source faithfully,
> including any secrets embedded in method/Python source (API keys, machine-specific
> paths). Externalize secrets at the source before sharing copies or committing.
