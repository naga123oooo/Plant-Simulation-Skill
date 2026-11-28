---
name: plant-sim-skill
description: >
  Specify, analyze, develop, debug, and validate Siemens Tecnomatix Plant
  Simulation models and SimTalk 2.0 code. Use when Codex needs to turn
  engineering requirements into an executable model contract; write or review
  SimTalk; edit or author .psfm YAML folder models; work with .spp/.psobj files,
  material-flow objects, dialogs, resources, experiments, Model Assistants, or
  RemoteControl COM; or prove model behavior headlessly through load,
  functional-call, simulation, and KPI assertions.
---

# Plant Simulation & SimTalk 2.0 — Vibe-Coding Skill

Develop and test Plant Simulation models through a
**contract → edit → static-check → load → functional-call → simulate → assert** loop. Treat
Plant Simulation 2404 COM observations as the verified baseline; mark other
versions as unverified until they pass the same probes.

## Route the task

Read only the references needed for the task:

| Task | Read first |
|------|------------|
| Turn engineering requirements into a build specification | [reference/model-contract.md](reference/model-contract.md) |
| Analyze an existing model and map its structure | [reference/model-analysis.md](reference/model-analysis.md), then [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md) |
| Write, review, or debug SimTalk | [reference/simtalk-house-style.md](reference/simtalk-house-style.md), then [reference/gotchas.md](reference/gotchas.md) |
| Look up syntax or a built-in | [reference/simtalk-quickref.md](reference/simtalk-quickref.md) |
| Edit existing `.psfm` YAML | [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md) |
| Build a model from natural language | [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md), then [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) |
| Add workers, shifts, carriers, or loops | [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) |
| Analyze active 3D, Transporters, Marker routes, HBW, or cranes | [reference/3d-transport-and-libraries.md](reference/3d-transport-and-libraries.md), then [reference/model-analysis.md](reference/model-analysis.md) |
| Design statistics, dashboards, experiments, or data exchange | [reference/statistics-experiments-and-data.md](reference/statistics-experiments-and-data.md) |
| Research an uncovered object/API in the Help-derived knowledge base | [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md) |
| Drive or diagnose COM | [reference/com-testing.md](reference/com-testing.md) |
| Inspect or control a live Plant Simulation model with Python COM | [reference/python-com/README.md](reference/python-com/README.md), then the workflow for the requested operation |
| Assess or invoke Model Assistant tools | [reference/model-assistant-tools.md](reference/model-assistant-tools.md), then [reference/com-testing.md](reference/com-testing.md) |

## The golden rule (read this first)

> **`LoadModel` does NOT catch method-body errors.** A SimTalk method with a
> compile or runtime fault just **returns `void` at call time** with no error and
> no load failure. So "the model loads" proves nothing about your code. You MUST
> **functionally test every method** by calling it via COM `ExecuteSimTalk` and
> checking the return value. This single fact drives the whole workflow.

Corollary traps that this rule exposes (full list in
[reference/gotchas.md](reference/gotchas.md)):
- Naming a var `root`, `ref`, or `pos`, or declaring the implicit return variable
  as `var result`, silently turns the **whole method** into a no-op. No error anywhere.
- `for i := ...` requires an earlier `var i:integer`; use `for var i := ...` for
  a loop-local counter. An undeclared counter silently breaks the method.
- Re-declaring the same method-scoped `var` name silently breaks it. A
  `for var` counter is loop-local, but cannot be reused by a nested loop.
- `var p:array` / `var x:integer[2,*]` are invalid type decls that silently break
  the method.
- Any mid-loop abort in a string-accumulating method **discards the entire
  accumulated string**, not just the current node — one throwing node nukes
  everything. Guard risky reads.

## Workflow: contract → edit → validate → fix

1. **Freeze the engineering contract.** Fill
   `templates/model-contract.example.json`, distinguish facts from assumptions and
   open questions, then run `python/validate_model_contract.py ... --require-ready`.
   Do not author business objects while mechanism-changing questions remain open.
2. **Edit** the YAML object files under `<model>.psfm/...`.
3. **Check structure** with `scripts/validate_psfm.ps1 -Model <model>.psfm`.
4. **Validate load** with `scripts/com_validate.ps1`. Use `-TrustModel` only for a
   model whose embedded SimTalk/Python code is trusted.
5. **Functionally test** every changed method with `scripts/run_simtalk.ps1` and an
   explicit assertion such as `-RequireNonEmpty`, `-Expected`, or `-ExpectedRegex`.
6. **Run the clock** with `scripts/run_sim.ps1` when flow, controls, throughput, or
   KPIs can change. Supply boolean `-Assert` expressions.
7. **Pin the behavior** by turning every contract acceptance item into a static,
   typed functional, or simulation assertion; rerun the relevant tests.

## Reference files

| File | What's in it |
|------|--------------|
| [reference/model-contract.md](reference/model-contract.md) | Machine-readable engineering requirement workflow: entity roles, carrier/AGV mechanisms, routes, transfers, shifts, KPI bindings, assumptions, and executable acceptance gates. |
| [reference/simtalk-house-style.md](reference/simtalk-house-style.md) | **The crown jewel.** Verified SimTalk 2.0 conventions, object/dialog/table/socket APIs, the InternalClassName map, reserved words, and every trap learned by COM-probing 2404. Start here for any code. |
| [reference/simtalk-quickref.md](reference/simtalk-quickref.md) | Language syntax + verified built-ins (distributions, conversions, scheduling, strings, tables, arrays). |
| [reference/com-testing.md](reference/com-testing.md) | The PowerShell + COM testing recipe: ProgID, `ExecuteSimTalk` return-type rule, headless flags, how to read return values, two-process socket testing, error-code decoder. |
| [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md) | The `.psfm` folder model format: per-object YAML, the **per-model `Origin` UUID table** (required) + harvest recipe, `Program:`/`PythonCode:` block scalars, `$CustomAttributes`/`$Elements`/`$IconArray`, dialog YAML, assistant wiring. |
| [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) | **Copy-ready verified YAML** for the core object set (Source, Conveyor, Station, Buffer, AssemblyStation, Drain, Method, Variable, DataTable, Chart) + the wiring-graph encoding. Extracted from the proven ExampleModel. |
| [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md) | **Authoring a working production line as `.psfm` YAML** — the connection graph, persisted-vs-runtime split, `InitCtrl` wiring, **the vibe-coding procedure (NL → model) + success checklist**, and how to validate by simulating. Verified by building a 13-object assembly line from scratch. |
| [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) | Beyond the basic line: **ParallelStation**, DismantleStation, and the verified **Worker/WorkerPool/Broker/Workplace/Importer + ShiftCalendar** mechanism, including FootPath/Beam/free-3D travel and processing/setup/repair/transport task evidence. |
| [reference/gotchas.md](reference/gotchas.md) | The full hard-won trap list — read before debugging anything mysterious. |
| [reference/model-assistant-tools.md](reference/model-assistant-tools.md) | Verified Model Assistant capability map, safe invocation patterns, automation boundaries, known defects, and per-tool COM evidence. |
| [reference/3d-transport-and-libraries.md](reference/3d-transport-and-libraries.md) | Inherited `3D:` structure, JT graphics, poses/joints/MU animations, Track/Source/Marker Transporter patterns, Worker/PickAndPlace analysis, HBW3D/CranesAndMore boundaries, and visible-3D verification levels. |
| [reference/statistics-experiments-and-data.md](reference/statistics-experiments-and-data.md) | Output-pipeline design, warm-up/denominator rules, Chart/report selection, ExperimentManager/DataFit planning, data integration, and acceptance gates. |
| [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md) | Safe routing into the 2026 Help-derived knowledge base, topic map, evidence levels, version boundaries, and promotion workflow. |

## Skill-building assets

| File | Purpose |
|------|---------|
| [ROADMAP.md](ROADMAP.md) | Maintainer roadmap: coverage status, verification rules, and next jobs for growing the skill. |
| [templates/model-contract.example.json](templates/model-contract.example.json) | Fillable production-system contract with a carrier loop, AGV, 8-hour shift, KPI tables/Charts, and acceptance probes. |
| [templates/model-contract.schema.json](templates/model-contract.schema.json) | JSON Schema for contract interchange and editor assistance. |
| [templates/method.yaml](templates/method.yaml) | Fill-in Method object template using the verified `Program: |+1` pattern. |
| [templates/object.yaml](templates/object.yaml) | Generic object/connector YAML template for frame authoring after `scaffold_model.ps1`. |
| [templates/com-functional-test.ps1](templates/com-functional-test.ps1) | Copyable functional-test scaffold for proving one behavior via COM. |
| [tests/regression-cases.md](tests/regression-cases.md) | Regression prompt set for silent failures, bad origins, broken wiring, and multi-output jams. |
| [tests/capability-eval-plan.md](tests/capability-eval-plan.md) | Blind capability benchmark: isolation rules, scoring, hard gates, 14 static/COM/end-to-end/3D cases, and execution order. |
| [tests/admission-suite.md](tests/admission-suite.md) | Runnable isolated C01-C08/C14 admission workflow, including compact from-scratch, routing, finite-carrier, KPI-dashboard, and Worker movement/task-matrix simulations. |
| [tests/eval-run-record.template.json](tests/eval-run-record.template.json) | Machine-readable record for skill/no-skill repetitions, Plant build, hashes, gates, scores, timing, and artifacts. |
| [tests/test_static_analysis.py](tests/test_static_analysis.py) | Dependency-free regression proving `3D:` is parsed and its child properties resolve independently through Origin inheritance. |

## Scripts (portable, no external deps)

| Script | Purpose |
|--------|---------|
| [python/validate_model_contract.py](python/validate_model_contract.py) | Dependency-free structural and semantic gate for model contracts; catches unresolved IDs, non-finite carriers, open loops, missing load/unload, AGV/Track errors, and empty Chart bindings. |
| [scripts/test_model_contract.ps1](scripts/test_model_contract.ps1) | Static regression proving a valid engineering contract passes while unresolved questions and an empty Chart binding fail. |
| [scripts/test_control_flow_syntax.ps1](scripts/test_control_flow_syntax.ps1) | COM regression for `for` counter declarations, control-body scope, matching terminators, loop-only keywords, `switch` behavior, and the implicit `result` variable. |
| [tests/generate_admission_suite.ps1](tests/generate_admission_suite.ps1) | Generate agent-visible C01-C08/C14 tasks and separate evaluator-only randomized manifests/hashes. |
| [tests/grade_admission_case.ps1](tests/grade_admission_case.ps1) | Grade syntax, structure, contract, topology/throughput, routing/carrier conservation, KPI table/Chart/off-shift behavior, counterfactuals, and trust boundaries. |
| [scripts/scaffold_model.ps1](scripts/scaffold_model.ps1) | Clone the empty `.psfm` skeleton to a new path; print the per-model class UUIDs (`Origin`s) + fresh instance UUIDs. The start of any from-scratch build. |
| [scripts/com_validate.ps1](scripts/com_validate.ps1) | Load a model headless, optionally run one SimTalk probe; PASS/FAIL + exit code. |
| [scripts/run_simtalk.ps1](scripts/run_simtalk.ps1) | Load a model and run an arbitrary SimTalk expression, printing the result. |
| [scripts/run_sim.ps1](scripts/run_sim.ps1) | Load + **run the clock** to `-End` headless at full speed (forces `EventController.RealTime` off — see the trap in com-testing.md), then print `-Probe` expressions. Use for throughput. |
| [scripts/validate_psfm.ps1](scripts/validate_psfm.ps1) | Check UUIDs, Origins, connector mirrors, DataTables, placeholders, and Program blocks before COM. |
| [scripts/verify_no_copy.ps1](scripts/verify_no_copy.ps1) | For analyze-then-rebuild evaluations, prove fresh business UUIDs, no exact source YAML reuse, and optional approved-seed provenance without loading either model. |
| [scripts/verify_no_source_code.ps1](scripts/verify_no_source_code.ps1) | Prove zero normalized SimTalk body/six-line-window overlap and reject model-load, object-copy, or source-frame references; static-only. |
| [scripts/test_vibe_e2e.ps1](scripts/test_vibe_e2e.ps1) | End-to-end proof: load a from-scratch model, simulate one day, assert topology + `Drain.StatNumIn > 0`. |
| [scripts/search_help_kb.ps1](scripts/search_help_kb.ps1) | Search a local clone of the external Help-derived knowledge base by topic without copying it into the skill. |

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

**Analyze a whole model:** [python/analyze_model.py](python/analyze_model.py) emits a
Markdown or JSON structure report with frame hierarchy, resolved settings, controls,
methods, every material-flow edge, Track geometry, Transporter creation/Marker routes,
inherited `3D:` properties and animation collections, Worker/PickAndPlace resource
configuration, and HBW3D/CranesAndMore derivations. Follow
[reference/model-analysis.md](reference/model-analysis.md), then confirm runtime facts
over COM before editing. For large demos, start with
`--frame <path> --business-only`; add `--recursive` only when nested frames
belong to the production mechanism.

**Compare a reconstruction's layout:**
[python/compare_layout.py](python/compare_layout.py) statically matches two direct
frames by object name and checks resolved `InternalClassType`, translated
`Coordinate3D`, frame `AxesOrigin` for identity-layout checks, Conveyor/Track
`$CurveSegments`, and path `Length`. Use it with
`scripts/verify_no_copy.ps1` and `scripts/verify_no_source_code.ps1`, then load and
simulate only the independently authored target over COM.

All scripts default to `Tecnomatix.PlantSimulation.RemoteControl.24.4`; override
with `-ProgID` for another installed version (e.g. `...RemoteControl.25.4`).

## Environment assumptions

- Windows with Plant Simulation installed and its COM RemoteControl registered.
- PowerShell drives COM directly (`New-Object -ComObject`). No Python/pywin32 needed.
- The model is a **`.psfm` folder** (YAML per object); the COM entry point is the
  `$.spp` inside it: `"<model>.psfm\$.spp"` (escape the `$` in PowerShell as `` `$ ``).

> **Security:** loading a model may execute embedded SimTalk or Python. Do not pass
> `-TrustModel` for an unreviewed model. Copying/serializing an object also copies
> embedded secrets and machine-specific paths; externalize them before sharing or
> committing.
