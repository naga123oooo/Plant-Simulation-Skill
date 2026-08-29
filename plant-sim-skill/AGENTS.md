# AGENTS - Plant Simulation / SimTalk 2.0

Guidance for AI coding agents working in this skill package.

This repository section is not a typical build/test app. Work is done by editing
SimTalk and .psfm YAML, then validating behavior headlessly over COM.

## Start Here

1. Read [reference/simtalk-house-style.md](reference/simtalk-house-style.md) before writing SimTalk.
2. Analyze an existing model with [reference/model-analysis.md](reference/model-analysis.md) before changing its structure.
3. Use the portable COM harness in [scripts](scripts) for validation.
4. Treat "model loads" as necessary but not sufficient proof.
5. For skill maintenance work, use [ROADMAP.md](ROADMAP.md) as the work queue.
6. For an uncovered object or API, follow [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md); treat Help-derived facts as candidates until version-matched COM evidence exists.
7. For a skill capability gate, generate isolated C01-C08/C14 tasks with [tests/admission-suite.md](tests/admission-suite.md); never expose its evaluator root to the tested agent.

## Non-Negotiable Rules

1. Never trust only LoadModel.
LoadModel does not catch many method-body faults. Broken methods can silently
return void. After any method change, call it via ExecuteSimTalk and assert the
actual return value. See [reference/com-testing.md](reference/com-testing.md).

2. Follow verified SimTalk conventions exactly.
Use [reference/simtalk-house-style.md](reference/simtalk-house-style.md) and
[reference/simtalk-quickref.md](reference/simtalk-quickref.md). Do not invent API
names or built-ins.

3. For .psfm edits, honor Origin UUID requirements.
Plant Simulation models are folder-based YAML graphs. Correct base-class Origin
UUIDs are required per object type. See
[reference/psfm-yaml-format.md](reference/psfm-yaml-format.md).

4. Check gotchas before deep debugging.
Most "silent failures" are already documented in
[reference/gotchas.md](reference/gotchas.md).

## Default Validation Loop

Run these in order after code/YAML edits:

```powershell
powershell -File scripts/com_validate.ps1 -Model "D:\path\to\Model.psfm\`$.spp"
powershell -File scripts/run_simtalk.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -SimTalk "->integer; return version" -ExpectedRegex '^\d+$'
powershell -File scripts/run_sim.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -End 1:00:00 -Assert ".Models.Model.Drain.StatNumIn > 0"
```

Use explicit -Model and -ProgID when needed for portability across machines and
Plant Simulation versions.

## What To Link Instead Of Re-Explaining

- Core conventions: [reference/simtalk-house-style.md](reference/simtalk-house-style.md)
- Syntax/built-ins: [reference/simtalk-quickref.md](reference/simtalk-quickref.md)
- COM execution/testing: [reference/com-testing.md](reference/com-testing.md)
- .psfm/YAML format rules: [reference/psfm-yaml-format.md](reference/psfm-yaml-format.md)
- Object YAML examples: [reference/object-yaml-catalog.md](reference/object-yaml-catalog.md)
- Model authoring workflow: [reference/building-models-from-scratch.md](reference/building-models-from-scratch.md)
- Resource object notes: [reference/resources-and-advanced-objects.md](reference/resources-and-advanced-objects.md)
- Failure patterns: [reference/gotchas.md](reference/gotchas.md)
- Existing-model analysis: [reference/model-analysis.md](reference/model-analysis.md)
- Statistics, experiments, and data: [reference/statistics-experiments-and-data.md](reference/statistics-experiments-and-data.md)
- Help-derived topic routing: [reference/help-knowledge-routing.md](reference/help-knowledge-routing.md)
- Python harness alternative: [python/README.md](python/README.md)
- Skill growth plan: [ROADMAP.md](ROADMAP.md)
- Runnable fast capability gate: [tests/admission-suite.md](tests/admission-suite.md)

## Environment Notes

- OS: Windows
- COM ProgID format: Tecnomatix.PlantSimulation.RemoteControl.<ver>
- .psfm COM entry point is $.spp inside the model folder; in PowerShell paths,
  escape the dollar sign with a backtick, for example `` `$.spp ``.

Security note: loading a model may execute embedded SimTalk/Python. Use
`-TrustModel` only for reviewed local models. Serialization/copy may also include
embedded source and secrets; externalize sensitive values before sharing.
