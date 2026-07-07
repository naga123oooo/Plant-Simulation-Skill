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
| SimTalk house style and gotchas | Verified | [reference/simtalk-house-style.md](reference/simtalk-house-style.md), [reference/gotchas.md](reference/gotchas.md) |
| Basic `.psfm` folder authoring | Verified | [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md), [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) |
| COM validation harness | Verified | [reference/com-testing.md](reference/com-testing.md), [scripts](scripts) |
| From-scratch model seed | Verified | [templates/empty.psfm/](templates/empty.psfm/) |
| Advanced resources | Mixed | [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) |
| Model Assistant workflows | Project-specific | Root [docs](../docs) and root [scripts](../scripts) |

## Next Jobs

| Priority | Job | Done When |
|----------|-----|-----------|
| P0 | Keep the skill entrypoints concise and link-first. | `SKILL.md`, `AGENTS.md`, and `README.md` point to current assets without copying reference detail. |
| P0 | Expand template coverage for common authoring tasks. | Method, object, and COM-test templates exist and are referenced from the skill. |
| P0 | Add regression prompts for known silent failures. | `tests/regression-cases.md` covers void returns, bad origins, bad wiring, and multi-output jams. |
| P1 | Turn regression prompts into runnable repro models/tests. | Each high-risk gotcha has a small model or generated test that fails before the fix and passes after. |
| P1 | Add a Model Assistant workflow package. | A focused doc or skill links root assistant docs/tests and defines the regression command sequence. |
| P2 | Verify Worker/Broker/Workplace authoring end to end. | A small model loads, runs, and proves worker movement/availability KPIs over COM. |
| P2 | Add cross-version validation notes. | Behavior is checked with at least one non-24.4 ProgID or clearly marked as pending. |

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