# Plant Simulation / SimTalk 2.0 Portable Skill

A drop-in AI-agent skill for Siemens Tecnomatix Plant Simulation and SimTalk 2.0.
It combines compact instructions, verified references, reusable templates, and a
PowerShell COM test harness.

The skill is designed for one practical outcome: an agent should be able to edit
a Plant Simulation model or SimTalk method and prove the result works.

## What This Skill Can Do

| Task | Capability |
|------|------------|
| SimTalk authoring | Write, review, and debug SimTalk 2.0 methods using verified syntax and house style. |
| Silent failure debugging | Catch cases where a method loads but returns `void` at call time. |
| `.psfm` authoring | Edit Plant Simulation folder-model YAML directly, including objects, connectors, methods, variables, and tables. |
| From-scratch models | Scaffold a clean `.psfm`, add a production-line topology, and validate it by simulation. |
| Existing-model analysis | Organize frames, objects, inheritance, controls, methods, and material-flow connections before editing. |
| Result and study design | Specify statistics periods, dashboards, experiments, stochastic inputs, and external-data boundaries. |
| Help knowledge routing | Search the external 2026 Help-derived knowledge base while preserving 24.4 verification and copyright boundaries. |
| COM validation | Load models headless, run `ExecuteSimTalk`, run the clock, and check KPIs from PowerShell. |
| Regression testing | Convert discoveries into PASS/FAIL tests that future agents can run. |
| Skill maintenance | Grow the skill through verified references, templates, regression prompts, and roadmap items. |

## Package Layout

| Path | Purpose |
|------|---------|
| [SKILL.md](SKILL.md) | Main skill manifest and workflow entrypoint. |
| [AGENTS.md](AGENTS.md) | Guidance for Codex and other `AGENTS.md`-aware coding agents. |
| [ROADMAP.md](ROADMAP.md) | Maintainer roadmap and verification standard. |
| [reference/](reference/) | Verified SimTalk, COM, `.psfm`, and gotcha documentation. |
| [scripts/](scripts/) | Portable PowerShell COM harness. |
| [templates/](templates/) | Known-good `.psfm` seed plus method/object/test templates. |
| [tests/](tests/) | Evaluation prompts and regression cases for this skill. |
| [python/](python/) | Optional Python COM helper and inheritance resolver. |

## Install In An Agent Project

### Claude Code

Copy this whole folder to one of these locations:

```text
<project>/.claude/skills/plant-sim-skill/
```

or:

```text
~/.claude/skills/plant-sim-skill/
```

Then restart or reload Claude Code. The skill triggers on Plant Simulation,
SimTalk, `.psfm`, `.spp`, `.psobj`, Model Assistant, or RemoteControl COM topics.

You can also call it explicitly:

```text
Use the plant-sim-skill skill to debug this SimTalk method and validate it over COM.
```

### Codex

Copy this folder to one of these locations:

```text
<project>/.codex/skills/plant-sim-skill/
$CODEX_HOME/skills/plant-sim-skill/
```

Then restart or reload Codex. `agents/openai.yaml` supplies the UI metadata.

### Other Agents

Copy this folder into the target repo, for example:

```text
tools/plant-sim-skill/
```

Then add this to the repo's `AGENTS.md`:

```text
For Plant Simulation / SimTalk work, follow tools/plant-sim-skill/AGENTS.md and use tools/plant-sim-skill/scripts/ for COM validation.
```

## Requirements

- Windows.
- Siemens Tecnomatix Plant Simulation installed.
- COM RemoteControl registered.
- PowerShell.
- Optional: Python + `pywin32` for [python/psim.py](python/psim.py).

The scripts default to Plant Simulation 2404:

```text
Tecnomatix.PlantSimulation.RemoteControl.24.4
```

Use `-ProgID` for another installed version.

## First-Run Sanity Check

From this folder, confirm COM works:

```powershell
powershell -File scripts/run_simtalk.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -SimTalk "->integer; return version" -ExpectedRegex '^\d+$'
```

Expected result: an integer like `24004012`, meaning Plant Simulation 24.4 build
12 responded over COM.

Validate that a model loads:

```powershell
powershell -File scripts/com_validate.ps1 -Model "D:\path\to\Model.psfm\`$.spp"
```

Run the clock and probe a KPI:

```powershell
powershell -File scripts/run_sim.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -End 1:00:00 -Probe ".Models.Model.Drain.StatNumIn" -Assert ".Models.Model.Drain.StatNumIn > 0"
```

## The Core Workflow

```text
edit YAML/SimTalk
   -> com_validate.ps1
   -> run_simtalk.ps1 with an explicit return type
   -> run_sim.ps1 when flow/KPIs matter
   -> add or update a PASS/FAIL test
```

The important rule: `LoadModel` is not proof that SimTalk code works. Broken
method bodies can silently return `void`. Always call changed methods through
`ExecuteSimTalk` and assert the returned value.

## Common Use Cases

### Debug A SimTalk Method

1. Read [reference/simtalk-house-style.md](reference/simtalk-house-style.md).
2. Check [reference/gotchas.md](reference/gotchas.md).
3. Edit the `Program: |+1` block in the Method YAML.
4. Validate the model load.
5. Probe the method with `run_simtalk.ps1`.
6. Save the behavior as a PASS/FAIL test.

### Analyze An Existing Model

1. Run `scripts/validate_psfm.ps1` as a structural gate.
2. Run `python/analyze_model.py` for a Markdown or JSON structure report.
3. Review frame ownership, inherited settings, controls, methods, and every flow edge.
4. Confirm runtime assumptions and KPIs over COM before editing.

See [reference/model-analysis.md](reference/model-analysis.md).

### Author A New `.psfm` Model

Start from the verified empty model:

```powershell
powershell -File scripts/scaffold_model.ps1 -Dest "D:\work\MyLine.psfm" -Uuids 12
```

Then add object YAML under:

```text
D:\work\MyLine.psfm\Models\Model\
```

Use the class `Origin` UUIDs printed by the scaffold script. Never reuse `Origin`
UUIDs from another model.

### Add A Control Method

Use [templates/method.yaml](templates/method.yaml) as the starting point. Every
nonblank `Program: |+1` body line needs the one YAML indentation space; preserve
additional SimTalk indentation for nested blocks.

### Add A Functional Test

Use [templates/com-functional-test.ps1](templates/com-functional-test.ps1). The test
must print one clear `RESULT: PASS` or `RESULT: FAIL` line and return a matching
process exit code.

## Reference Guide

| File | Use It For |
|------|------------|
| [reference/simtalk-house-style.md](reference/simtalk-house-style.md) | SimTalk style, object APIs, dialogs, tables, sockets, reserved names. |
| [reference/simtalk-quickref.md](reference/simtalk-quickref.md) | Syntax and verified built-ins. |
| [reference/com-testing.md](reference/com-testing.md) | COM setup, `ExecuteSimTalk`, return types, error codes, headless simulation. |
| [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md) | `.psfm` folder format, `Origin` UUIDs, YAML block scalars, dialog YAML. |
| [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md) | Copy-ready YAML examples for common Plant Simulation objects. |
| [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md) | Natural-language-to-model workflow and success checklist. |
| [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md) | ParallelStation plus Worker/Broker/Workplace/Importer travel and job matrices, and ShiftCalendar notes. |
| [reference/gotchas.md](reference/gotchas.md) | Silent failures and debugging traps. |
| [reference/model-analysis.md](reference/model-analysis.md) | Existing-model structure analysis and edit mapping. |
| [reference/3d-transport-and-libraries.md](reference/3d-transport-and-libraries.md) | Active 3D inheritance, Transporter/Track/Marker patterns, Worker/PickAndPlace, HBW3D, CranesAndMore, and evidence levels. |
| [reference/model-assistant-tools.md](reference/model-assistant-tools.md) | Model Assistant capabilities, invocation boundaries, risks, and verification evidence. |
| [reference/statistics-experiments-and-data.md](reference/statistics-experiments-and-data.md) | Output pipelines, warm-up/utilization rules, experiments, DataFit, and external data. |
| [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md) | External Help knowledge-base map, version/evidence boundary, and safe promotion workflow. |

## Templates And Tests

| File | Use |
|------|-----|
| [templates/empty.psfm/](templates/empty.psfm/) | Known-good seed model for direct YAML authoring. |
| [templates/method.yaml](templates/method.yaml) | New Method object YAML. |
| [templates/object.yaml](templates/object.yaml) | Generic object and connector skeleton. |
| [templates/com-functional-test.ps1](templates/com-functional-test.ps1) | New COM PASS/FAIL test. |
| [tests/eval_prompts.md](tests/eval_prompts.md) | End-to-end skill evaluation prompts. |
| [tests/regression-cases.md](tests/regression-cases.md) | Focused gotcha regression prompts. |
| [tests/capability-eval-plan.md](tests/capability-eval-plan.md) | Blind skill/no-skill benchmark with hard gates, scoring, holdout rules, and 14 capability cases. |
| [tests/admission-suite.md](tests/admission-suite.md) | Generate and grade the runnable isolated C01-C08/C14 admission tier. |
| [tests/eval-run-record.template.json](tests/eval-run-record.template.json) | Reusable record for repeated evaluation runs. |

## Maintaining The Skill

Use [ROADMAP.md](ROADMAP.md) as the work queue. Before adding a non-obvious fact to
the references, capture:

1. The model or script used to verify it.
2. The COM command or SimTalk probe.
3. The observed result.
4. Any remaining uncertainty.

Keep [SKILL.md](SKILL.md) concise and link-first. Put detailed behavior in
[reference/](reference/), runnable checks in [scripts/](scripts), and reusable
starting points in [templates/](templates).

## Security Note

Loading a model may execute embedded SimTalk or Python. Pass `-TrustModel` only for
reviewed local models. Object serialization can also copy source code exactly,
including API keys, hardcoded paths, and other secrets; externalize sensitive
values before sharing or committing models.
