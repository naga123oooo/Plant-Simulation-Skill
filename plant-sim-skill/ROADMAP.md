# Plant Simulation Skill Roadmap

This skill should stay focused on one identity: COM-verified Plant Simulation and
SimTalk development. New content belongs here only when it helps an agent produce
or change a model and prove the result over COM.

## Principles

- Verify behavior over COM before documenting it as fact.
- Link existing reference docs instead of duplicating them in entrypoint files.
- Mark coverage as verified, introspected, or planned.
- Keep `SKILL.md` short enough to trigger and guide work; put details in
  `reference/`, `templates/`, `scripts/`, and `tests/`.
- Every new workflow should end with a concrete validation command or PASS/FAIL
  test.

## Current Coverage

| Area | Status | Source |
|------|--------|--------|
| Engineering model contract | Static gate verified | [reference/model-contract.md](reference/model-contract.md), `templates/model-contract.*.json`, `python/validate_model_contract.py`, `scripts/test_model_contract.ps1` |
| SimTalk house style and gotchas | Verified | [reference/simtalk-house-style.md](reference/simtalk-house-style.md), [reference/gotchas.md](reference/gotchas.md) |
| Basic `.psfm` folder authoring | Verified | [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md), [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) |
| COM validation harness | Verified | [reference/com-testing.md](reference/com-testing.md), [scripts](scripts) |
| Static `.psfm` structure validation | Verified | [scripts/validate_psfm.ps1](scripts/validate_psfm.ps1) against the seed and `../models/ExampleModel.psfm` |
| Focused model analysis | Verified | `analyze_model.py --frame/--recursive/--business-only` against Small Parts Production and the from-scratch analog |
| Existing-model structure analysis | Verified | [reference/model-analysis.md](reference/model-analysis.md), [python/analyze_model.py](python/analyze_model.py) against ExampleModel and Small Parts Production |
| 3D/Transporter/Marker/Worker/HBW/Cranes analysis | Static/load verified; fleet/truck flow, active-3D fork joints, PickAndPlace repair dispatch/recovery, HBW WMS reservation contract, workers, and crane-storage boundary runtime-pinned; visible smoke observed | [reference/3d-transport-and-libraries.md](reference/3d-transport-and-libraries.md), inherited `3D:` regression tests, `../scripts/test_factory51_advanced.ps1`, `../scripts/test_factory51_fork_3d.ps1`, `../scripts/test_factory51_pickandplace_repair.ps1`, `../scripts/test_factory51_hbw_contract.ps1`, and active-3D inspection against `../models/Factory51.psfm` |
| Resolved cross-model layout comparison | Verified | [python/compare_layout.py](python/compare_layout.py); pinned fixture compares frame AxesOrigin, 42 core production/resource object types/positions, and 16 Conveyor/Track segment sets and lengths |
| From-scratch model seed | Verified | [templates/empty.psfm/](templates/empty.psfm/) |
| Worker/Broker/Workplace travel and task matrix, plus ShiftCalendar | Verified from scratch / saved-3D headless fixture | C08 admission proves FootPath and Beam plus processing/setup/repair/transport statistics and zero-worker stall; `../scripts/test_factory51_pickandplace_repair.ps1` qualifies free movement; `../models/ShiftTest.psfm` pins shifts |
| Analyze then rebuild without source copying | Verified | [tests/eval_prompts.md](tests/eval_prompts.md) E6/E7, `../models/SmallPartsCarrierLoopSkillTest.psfm`, `scripts/verify_no_copy.ps1`, `scripts/verify_no_source_code.ps1`, and `../scripts/test_small_parts_carrier_loop.ps1`; the target preserves the 42-object core layout and both Track AGVs with fresh UUIDs/SimTalk and zero six-line source-code windows |
| Shift/output/utilization KPI dashboard | Verified | `../models/SmallPartsCarrierLoopSkillTest.psfm`; two-day COM run pins 8 h/day, 48 hourly rows, two daily rows, off-shift zero output, station utilization, and a bottleneck name |
| Help-derived knowledge routing | Indexed, not behavior-verified | [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md) maps `CrazyCarlG/knowledge_of_plant_simulation` commit `c25a385` and preserves the 2026-Help versus 24.4-COM boundary |
| Statistics/experiment/data study design | Mixed | [reference/statistics-experiments-and-data.md](reference/statistics-experiments-and-data.md); Chart/DataTable/Display/AttributeExplorer are pinned, while ExperimentManager/DataFit/report/data-adapter workflows remain Help-derived |
| Capability evaluation | Fast + compact end-to-end admission tier runnable; advanced holdouts pending | [tests/admission-suite.md](tests/admission-suite.md) generates and grades isolated C01-C08/C14 tasks, including randomized line construction, complete routing, finite-carrier and zero-worker counterfactuals, an 8-hour KPI dashboard, and the Worker movement/task matrix; [tests/capability-eval-plan.md](tests/capability-eval-plan.md) defines the remaining benchmark |
| Other advanced resources | Mixed | [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) |
| Model Assistant workflows | Project-specific | Root [docs](../docs) and root [scripts](../scripts) |

## Next Jobs

| Priority | Job | Done When |
|----------|-----|-----------|
| P0 | Connect model analysis to the engineering contract. | `analyze_model.py` reports explicit `move(...)` dependencies, resource-service relationships, and KPI candidates in machine-readable form that can seed a contract without claiming uncertain facts. |
| P0 | Pin Factory51 advanced mechanisms with focused runtime probes. | Dedicated tests assert Track-created AGV populations, Source-created trucks, Marker-route milestones and fork joints, Worker service requests, PickAndPlace repair recovery, HBW put/get, and crane storage cycles; visible 3D checks remain separate from headless state assertions. |
| P0 | Build a standard production KPI package. | A reusable from-scratch fixture creates bound hourly/daily output and utilization tables/Charts; COM proves non-empty data, scheduled-time normalization, and bottleneck selection. |
| P0 | Turn regression prompts into runnable repro models/tests. | Each high-risk gotcha has a small red/green fixture, asserted output, and non-zero failure exit. |
| P0 | Separate the distributable Skill from maintainer-only material. | A deterministic package contains only `SKILL.md`, `agents/`, required references, scripts, and assets. |
| P1 | Add a machine-readable evidence ledger. | Every verified claim names its fixture, Plant version/build, command, and expected result. |
| P1 | Promote the production-study layer. | A deterministic ExperimentManager fixture proves input/output binding, warm-up, seed/replication policy, observations, and result export on 24.4. |
| P1 | Pin external data adapters. | Temp-only SQLite/XML/file fixtures prove typed round trips; credentials and machine-specific DSNs remain external. |
| P1 | Pin fluid authoring and mass balance. | A from-scratch FluidSource/Tank/Mixer/FluidDrain model loads, runs, and reconciles input, inventory, and output quantities. |
| P1 | Build the remaining isolated capability-evaluation holdouts. | C09-C13 private fixtures, parameter generators, and grader commands run outside the agent-visible worktree; C01-C08/C14 stay green and public fixtures remain regression-only. |
| Paused | Extend or package Model Assistant workflows. | Resume only on explicit request; assistant work must not block the engineering-contract, semantic-analysis, KPI, or validation roadmap. |
| P1 | Add cross-version validation. | Core probes run against at least one non-24.4 ProgID or are explicitly marked pending. |

## Verification Standard For New Facts

Before adding a non-obvious fact to `reference/`:

1. Record the model or script used to prove it.
2. Include the COM command or SimTalk probe.
3. State the observed result.
4. Mark any remaining uncertainty explicitly.

## Split Criteria

Keep one skill until the entrypoint becomes noisy. Split only when a task family has
its own workflow, commands, and validation surface. Candidate future skills:

- `plant-sim-model-authoring`
- `plant-sim-com-verification`
- `plant-sim-model-assistants`
- `simtalk-debugging`
