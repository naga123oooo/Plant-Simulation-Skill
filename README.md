# Plant Simulation Skill

COM-verified AI skill material for Siemens Tecnomatix Plant Simulation and
SimTalk 2.0.

This repository is built to help AI coding agents create, edit, debug, and verify
Plant Simulation models. The key difference from a normal reference package is
that important claims are meant to be proven by driving Plant Simulation headless
over COM, not guessed from documentation.

## Why This Exists

Plant Simulation can load a model even when a SimTalk method body is broken.
`LoadModel` does not reliably catch method-body compile/runtime errors; a broken
method can silently return `void` when called. This skill is designed around the
safe loop:

```text
edit .psfm/SimTalk -> load over COM -> ExecuteSimTalk probe -> simulate if needed -> PASS/FAIL test
```

## What This Repository Contains

| Path | Purpose |
|------|---------|
| [plant-sim-skill/](plant-sim-skill/) | Portable skill package: `SKILL.md`, `AGENTS.md`, references, scripts, templates, and tests. Start here. |
| [plant-sim-skill/reference/](plant-sim-skill/reference/) | Verified SimTalk, COM, and `.psfm` authoring references. |
| [plant-sim-skill/scripts/](plant-sim-skill/scripts/) | Generic PowerShell COM harness for validation, SimTalk probes, simulation runs, and model scaffolding. |
| [plant-sim-skill/templates/](plant-sim-skill/templates/) | Known-good model seed and copyable templates for methods, objects, and COM tests. |
| [plant-sim-skill/tests/](plant-sim-skill/tests/) | Evaluation prompts and regression cases for the skill itself. |
| [docs/](docs/) | Project docs for Model Assistant work, including ModelSyncCopy and MCP setup notes. |
| [scripts/](scripts/) | Project-specific regression/spike scripts for the Model Assistant development model. |
| [models/](models/) | All project-level Plant Simulation folder models used as examples, fixtures, and verification targets. |
| [references/](references/) | Study notes and source material indexes. Very large binaries are intentionally ignored by Git. |

Pinned carrier-loop evaluation: [SmallPartsCarrierLoopSkillTest.psfm](models/SmallPartsCarrierLoopSkillTest.psfm)
is an independently authored finite-fixture Conveyor model derived from static mechanism
analysis of the Siemens Small Parts fixture. Its evidence and regression commands are in
[small_parts_carrier_loop_test.md](docs/small_parts_carrier_loop_test.md) and
[test_small_parts_carrier_loop.ps1](scripts/test_small_parts_carrier_loop.ps1). It now
includes a verified 06:00–14:00 daily shift, hourly/daily output tables and charts, and
shift-normalized station-utilization/bottleneck reporting.

## Main Capabilities

| Capability | What the agent should do | Key files |
|------------|--------------------------|-----------|
| Write and debug SimTalk 2.0 | Follow verified house style, avoid silent-failure traps, and functionally probe methods. | [plant-sim-skill/reference/simtalk-house-style.md](plant-sim-skill/reference/simtalk-house-style.md), [plant-sim-skill/reference/gotchas.md](plant-sim-skill/reference/gotchas.md) |
| Edit `.psfm` folder models | Modify per-object YAML, preserve per-model `Origin` UUIDs, and validate load behavior. | [plant-sim-skill/reference/psfm-yaml-format.md](plant-sim-skill/reference/psfm-yaml-format.md), [plant-sim-skill/reference/object-yaml-catalog.md](plant-sim-skill/reference/object-yaml-catalog.md) |
| Build models from scratch | Scaffold a known-good `.psfm`, add objects/connectors, then simulate throughput. | [plant-sim-skill/reference/building-models-from-scratch.md](plant-sim-skill/reference/building-models-from-scratch.md), [plant-sim-skill/scripts/scaffold_model.ps1](plant-sim-skill/scripts/scaffold_model.ps1) |
| Validate through COM | Load models headless, run `ExecuteSimTalk`, run the event controller clock, and assert KPIs. | [plant-sim-skill/reference/com-testing.md](plant-sim-skill/reference/com-testing.md), [plant-sim-skill/scripts/](plant-sim-skill/scripts/) |
| Analyze model structure | Summarize frames, object types, inheritance, controls, and material-flow connections before editing. | [plant-sim-skill/reference/model-analysis.md](plant-sim-skill/reference/model-analysis.md), [plant-sim-skill/python/analyze_model.py](plant-sim-skill/python/analyze_model.py) |
| Create repeatable tests | Turn discoveries and fixes into PASS/FAIL PowerShell tests. | [plant-sim-skill/templates/com-functional-test.ps1](plant-sim-skill/templates/com-functional-test.ps1) |
| Grow the skill safely | Add only verified facts, keep entrypoints concise, and record future validation work. | [plant-sim-skill/ROADMAP.md](plant-sim-skill/ROADMAP.md), [plant-sim-skill/tests/regression-cases.md](plant-sim-skill/tests/regression-cases.md) |

## Requirements

- Windows.
- Siemens Tecnomatix Plant Simulation installed with COM RemoteControl registered.
- PowerShell.
- Optional: Python with `pywin32` for [plant-sim-skill/python/psim.py](plant-sim-skill/python/psim.py).

The default COM ProgID used by the portable scripts is:

```text
Tecnomatix.PlantSimulation.RemoteControl.24.4
```

Pass `-ProgID` when using another installed version, for example `25.4`.

## Quick Start

From [plant-sim-skill/](plant-sim-skill/), confirm Plant Simulation COM is reachable:

```powershell
powershell -File scripts/run_simtalk.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -SimTalk "->integer; return version" -ExpectedRegex '^\d+$'
```

The result should be an integer such as `24004012`, which means Plant Simulation
24.4 build 12 responded through COM.

Validate a model load:

```powershell
powershell -File scripts/com_validate.ps1 -Model "D:\path\to\Model.psfm\`$.spp"
```

Run a simulation and probe a KPI:

```powershell
powershell -File scripts/run_sim.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -End 1:00:00 -Probe ".Models.Model.Drain.StatNumIn" -Assert ".Models.Model.Drain.StatNumIn > 0"
```

## How To Use The Skill With An Agent

For the repository's modeling agent, see [agent/README.md](agent/README.md).
It provides a Codex entry point for requirements, input data, model authoring,
existing-model analysis, experiment design, and evidence-based reports.

### Claude Code

Copy [plant-sim-skill/](plant-sim-skill/) to a skills directory:

```text
<project>/.claude/skills/plant-sim-skill/
```

Then restart or reload Claude Code. Ask for Plant Simulation or SimTalk work; the
skill description in [plant-sim-skill/SKILL.md](plant-sim-skill/SKILL.md) is the
trigger surface.

Example prompts:

```text
Use the plant-sim-skill skill. Debug this SimTalk method and prove it returns a value over COM.
```

```text
Use the plant-sim-skill skill. Build a Source -> Station -> Drain .psfm model and validate throughput.
```

### Codex

Copy the folder to `<project>/.codex/skills/plant-sim-skill/` or
`$CODEX_HOME/skills/plant-sim-skill/`, then restart/reload Codex.

### Other Agents

Copy [plant-sim-skill/](plant-sim-skill/) into the target repository and add this
line to the target repo's `AGENTS.md`:

```text
For Plant Simulation / SimTalk work, follow plant-sim-skill/AGENTS.md and validate changes with plant-sim-skill/scripts/.
```

## Common Workflows

### Debug A SimTalk Method

1. Read [plant-sim-skill/reference/simtalk-house-style.md](plant-sim-skill/reference/simtalk-house-style.md).
2. Check [plant-sim-skill/reference/gotchas.md](plant-sim-skill/reference/gotchas.md).
3. Edit the method YAML.
4. Run `com_validate.ps1`.
5. Run `run_simtalk.ps1` with an explicit return type and assert the result.

### Build A Model From Scratch

1. Clone the empty seed:

```powershell
powershell -File plant-sim-skill/scripts/scaffold_model.ps1 -Dest "D:\work\MyLine.psfm" -Uuids 12
```

2. Add object YAML under `D:\work\MyLine.psfm\Models\Model\`.
3. Use class `Origin` UUIDs printed by the scaffold script.
4. Validate load and simulate throughput.

### Extend The Skill

1. Use [plant-sim-skill/ROADMAP.md](plant-sim-skill/ROADMAP.md) as the work queue.
2. Add references only after COM verification or clear introspection evidence.
3. Add templates/tests when a workflow repeats.
4. Keep [plant-sim-skill/SKILL.md](plant-sim-skill/SKILL.md) short and link-first.

## Security Notes

- `.psfm` object serialization can include SimTalk/Python source and embedded
	secrets. Externalize secrets before sharing or committing models.
- Large local source binaries are ignored by `.gitignore`, including the Plant
	Simulation Help PDF and the Model Assistant presentation.
- This repository is intended to stay private unless all Siemens/internal content
	is reviewed and cleared for release.

## Current Status

- Git remote: `git@github.com:naga123oooo/Plant-Simulation-Skill.git`
- Main branch: `main`
- Repository visibility: private
- Primary skill package: [plant-sim-skill/](plant-sim-skill/)
