# Analyze an Existing `.psfm` Model Before Editing

Use model analysis as the first stage of the same Plant Simulation skill. It shares
the `.psfm` inheritance rules, SimTalk controls, connection graph, and COM validation
surface with model authoring; a separate skill would duplicate those foundations.

## Required workflow

1. **Check structural integrity.** Run `scripts/validate_psfm.ps1` to catch broken
   UUID/Origin references, half-wired connectors, missing DataTable `$Data`, and
   malformed Program blocks.
2. **Generate a structure report.** Run `python/analyze_model.py` to group objects by
   frame, resolve inherited settings and method bodies, reconstruct every material-
   flow edge, and list control-method dependencies.
3. **Identify the operating mechanism.** Separate persisted topology from runtime
   behavior, and separate distinct MU roles. A product Source and a finite
   Container/Carrier Source are not two equivalent part feeds: the latter can enter
   a directed cycle and carry the former through processing stations. Record Sources/MUs,
   strongly connected material-flow components, processing resources, load/unload or
   assembly/dismantle points, buffers, routing controls, worker/shift resources,
   schedules, counters, tables, and drains.
4. **Confirm runtime facts over COM.** Probe values that YAML inheritance alone cannot
   prove, call every relevant method with an asserted return, then run the clock and
   record KPIs.
5. **Produce an edit map.** State which YAML objects, inherited ancestors, methods,
   controls, and tests must change. Do not edit until this dependency map is clear.

For an analyze-then-rebuild evaluation, freeze the functional specification before
authoring and run `scripts/verify_no_copy.ps1` against the generated business
frame. Never pass the source model to COM; load only the target for functional proof.

## Commands

```powershell
# Fast structural gate; no Plant Simulation process is started.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/validate_psfm.ps1 `
  -Model "D:\Plant Simulation Skill\models\ExampleModel.psfm"

# Markdown report to stdout (stdlib only; no pywin32).
py python/analyze_model.py "D:\Plant Simulation Skill\models\ExampleModel.psfm"

# Machine-readable report for tooling.
py python/analyze_model.py "D:\...\Model.psfm" --format json --output structure.json

# Focus a large model on one production frame and omit dashboards/tools.
py python/analyze_model.py "D:\...\Model.psfm" --frame .Models.Assembly1 --business-only

# Include nested production frames, or select exact InternalClassType values.
py python/analyze_model.py "D:\...\Model.psfm" --frame .Models.Assembly1 --recursive --business-only
py python/analyze_model.py "D:\...\Model.psfm" --types Source,Station,AssemblyStation,Drain

# Prove the target business YAML is independently authored.
powershell -File scripts/verify_no_copy.ps1 -Target "D:\...\Target.psfm" -Source "D:\...\Source.psfm" -Seed "templates\empty.psfm"

# Separately prove SimTalk bodies/windows were not copied and reject load/copy APIs.
powershell -File scripts/verify_no_source_code.ps1 -Target "D:\...\Target.psfm" -Source "D:\...\Source.psfm"

# Resolve one inherited attribute when a report shows that it comes from an ancestor.
py python/resolve_inherited.py "D:\...\Model.psfm" --object MS1 --attr ProcTime

# Prove two independently authored frames retain resolved types, positions,
# Conveyor/Track segments, and lengths (translation defaults to 0 0 0).
py python/compare_layout.py "D:\...\Source.psfm" "D:\...\Target.psfm" `
  --source-frame .Models.Assembly1 --target-frame .Models.Model
```

If `python`/`py` is not on `PATH`, use an available Python 3 executable explicitly.
The static analysis/comparison scripts use only the Python standard library.

## Report interpretation

- **Frame tree:** ownership and nesting; use it to choose the correct edit location.
- **Object table:** resolved position/settings, controls, and all successors.
- **Connections:** the directed material-flow graph reconstructed from connector UUIDs.
- **Structurally detected mechanisms:** finite carrier/fixture-like Sources and directed
  cycles (strongly connected components), including external entries/exits and which
  carrier Sources feed a cycle. This section prevents a recirculating fixture system
  from being mistaken for two product lines feeding a direct assembly.
- **Track/Transporter mechanisms:** resolved Track positions/segments/controls plus
  `.MUs.*.create(...)` calls found in inherited custom-method blocks. A Track connector
  does not prove that the Transporter it needs is actually created.
- **Config blocks:** resource configuration such as `$WorkersToCreate`,
  `$ShiftPlan`, `$Resources`, and station importer blocks. JSON output includes
  the resolved block content and its inheritance source.
- **Methods:** whether each method body is local or inherited and which ancestor defines it.
- **Warnings:** unresolved references or missing method bodies that need investigation.

For large Siemens demos, start with `--frame ... --business-only`; expand to
`--recursive`, methods, tables, or tools only after the production mechanism is clear.

The static report is evidence about serialized structure, not proof of behavior.
Always finish with the COM workflow in [com-testing.md](com-testing.md).

### Carrier-loop interpretation checklist

When the report detects a carrier-like Source feeding a cycle, do not call the model
understood until all of these are answered:

1. Is the carrier Source finite (`Number` other than `-1`) and does `Path` resolve to
   a `Container`, Carrier, Pallet, fixture, or equivalent transport MU?
2. Which edge closes the loop, and which loop node has both the initial Source entry
   and the return predecessor?
3. Where does the separate workpiece/product flow wait before loading?
4. Which control or station moves a workpiece into the carrier, and which one moves it
   back out? Connector edges alone do not show explicit `move(...)` handoffs.
5. Which processing stations see the loaded carrier, and where do finished parts go?
6. Over COM, does the fixed carrier count remain on the loop while load, station,
   unload, drain, and return counters all advance?

Pinned example: static analysis of `Small Parts Production.psfm` frame
`.Models.Assembly1` finds `Source_Paletts` (`Path=.MUs.Carrier`, `Number=35`) entering
a 24-node cycle at `F0`; `F11 -> F0` closes the main return path. It also finds two
CrossTransfer Tracks whose inherited initializer creates a Transporter. The independent
fixture `models/SmallPartsCarrierLoopSkillTest.psfm` preserves the 42 core production,
Track, and resource object types/positions, all 16 Conveyor/Track geometries and lengths,
the full carrier route, and both Track AGVs while using fresh YAML/UUIDs and newly authored
SimTalk 2.0 controls. Blank source comments were intentionally removed and its unbound
charts were replaced with verified hourly/daily-output and utilization monitors.
Its root regression is `scripts/test_small_parts_carrier_loop.ps1`.

## When to split this into another skill

Keep structural analysis here while its output drives Plant Simulation edits and COM
tests. Split only if it becomes a standalone audit/reporting product with a distinct
schema, consumers, and workflow—for example cross-model portfolio analytics that never
authors or validates a Plant Simulation model.
