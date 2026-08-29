# Route Help-Derived Plant Simulation Knowledge Safely

Use this reference when the local skill does not yet cover an object, dialog,
built-in, or modeling workflow. It maps the external
[`CrazyCarlG/knowledge_of_plant_simulation`](https://github.com/CrazyCarlG/knowledge_of_plant_simulation)
knowledge base without treating generated summaries as executable truth.

## Contents

- [Source and evidence boundary](#source-and-evidence-boundary)
- [Search workflow](#search-workflow)
- [Topic map](#topic-map)
- [Coverage gaps worth promoting](#coverage-gaps-worth-promoting)
- [Promotion checklist](#promotion-checklist)

## Source and evidence boundary

The inventory used for this map was commit
`c25a38599a1406e6d7c9f7bf56b1eaad2063b763` (2026-08-15). The repository
contains 840 Markdown files and 367 extracted-text files organized from Siemens
Plant Simulation Help 2026.

Apply this evidence order:

1. **COM-verified on the target Plant Simulation version** — safe to document as
   verified when the fixture, command, and expected result are recorded.
2. **Resolved `.psfm` / inspected live model** — useful structural evidence, but
   not proof that a control or method runs.
3. **Help-derived** — a candidate API or workflow that still needs a version-matched
   probe. The current skill baseline is 24.4; 2026 Help may describe newer behavior.
4. **Generated summary or inference** — orientation only. Confirm against the
   detailed topic and then test.

Do not copy the upstream Help text into this skill. Its README states that the
documentation content remains Siemens copyright. Paraphrase only the facts needed
for a workflow, record the source topic, and prefer an original functional test.

## Search workflow

Clone the knowledge base outside the skill, then search it with the bundled helper:

```powershell
git clone --depth 1 https://github.com/CrazyCarlG/knowledge_of_plant_simulation.git D:\kb\plant-sim-help
powershell -File scripts/search_help_kb.ps1 `
  -KnowledgeRoot D:\kb\plant-sim-help `
  -Query "ExperimentManager" `
  -Area step-by-step
```

Search both the English object/API name and the engineering concept. Start with a
directory `README.md` for orientation, then read the detailed `.md`. Use
`-IncludeExtractedText` only when a summary is ambiguous. Never paste an upstream
code block into a model before checking it against
[simtalk-house-style.md](simtalk-house-style.md) and a target-version COM probe.

## Topic map

Paths below are relative to `01-plant-simulation-help/` in the external repository.

| Need | Search area |
|------|-------------|
| Material flow object attributes and methods | `objects/material-flow-objects/` |
| DataTable, lists, PythonModule, XML, files | `objects/information-flow-objects/` |
| Worker, AGVPool, Marker, Broker, shifts | `objects/resource-objects/` |
| Chart, HtmlReport, Gantt, Sankey, displays | `objects/user-interface-objects/` |
| Pipes, tanks, mixers, portioning | `objects/fluid-objects/` |
| SimTalk syntax, types, control flow | `simtalk/language-*`, `simtalk/data-*`, `simtalk/control-*` |
| Built-ins and migration/deprecation checks | `simtalk/predefined-functions-*`, `simtalk/deprecated-*` |
| 3D API, graphics, poses, joints, animations | `simtalk/3d-*` and `step-by-step/graphics-*` |
| Controls, sensors, observers, distance control | `step-by-step/advanced-material-flow-behavior/` |
| Statistics, Charts, reports, Sankey, Gantt | `step-by-step/runtime-animation-statistics-interaction/` |
| ExperimentManager, DataFit, GA optimization | `step-by-step/transport-systems-experimentation/` |
| Excel, XML, ODBC, SQLite, Socket | `step-by-step/data-integration-parameterization/` |
| Fluids, energy, workers, calendars | `step-by-step/fluids-energy-workforce-shift-logic/` |

For statistics, experiments, and external data, continue with
[statistics-experiments-and-data.md](statistics-experiments-and-data.md).

## Coverage gaps worth promoting

The upstream inventory exposes these important gaps in the current verified skill:

| Area | Current state | Next evidence target |
|------|---------------|----------------------|
| HtmlReport, SankeyDiagram, GanttChart, CostAnalyzer | Available in the seed; workflow is Help-derived | Minimal `.psfm` fixture plus bound-source and runtime assertions |
| ExperimentManager, DataFit, GAWizard | Help-derived only | Deterministic two-factor study and report/observation assertions |
| FileInterface, XMLInterface, ODBC, SQLite | Help-derived only | Temp-file or local-database round trip with no embedded credentials |
| Fluid objects | Classes exist in the seed; authoring/runtime is not pinned | Source–Tank–Mixer–Drain fixture with mass-balance checks |
| Broad predefined functions | Only a compact 24.4 subset is verified | One typed `ExecuteSimTalk` case per promoted built-in |
| Deprecated names and version migration | Indexed, not regression-tested | 24.4/current-version red-green probes |

Do not inflate [simtalk-quickref.md](simtalk-quickref.md) with every name from the
knowledge base. Promote only frequently used APIs with reproducible evidence.

## Promotion checklist

Before moving a Help-derived fact into a verified reference:

1. Record the upstream repository commit and exact topic path.
2. Identify the Help version and the target Plant Simulation version.
3. Check the deprecated/unsupported-name section for renamed behavior.
4. Create the smallest trusted fixture or self-contained typed SimTalk probe.
5. Load the model, call the changed method, run the clock when behavior is dynamic,
   and assert the result. A successful `LoadModel` is not enough.
6. Record the fixture, command, build number, expected result, and remaining limits.
7. Paraphrase the conclusion; do not copy long Help passages or generated summaries.
