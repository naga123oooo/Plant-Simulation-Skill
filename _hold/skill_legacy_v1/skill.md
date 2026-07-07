---
name: plant-simulation-simtalk
description: >
  Use this skill for any task involving Siemens Plant Simulation and the SimTalk 2.0
  programming language. Triggers include: writing or debugging SimTalk 2.0 methods,
  building Plant Simulation models, automating simulation experiments, working with
  statistics/KPIs, controlling resources (machines, conveyors, workers), event-driven
  logic, MU (moving unit) routing, data tables, and integration with external files
  (Excel, CSV, OPC-UA). Also use when the user asks how to model production lines,
  warehouses, or logistics processes in Plant Simulation.
version: "1.0.0"
---

# Plant Simulation & SimTalk 2.0 Skill

## Overview

This skill provides expert guidance on **Siemens Tecnomatix Plant Simulation** and its
built-in scripting language **SimTalk 2.0**. It covers model design, method authorship,
experiment automation, and integration patterns.

## Capabilities

- Write, review, and debug SimTalk 2.0 methods
- Design object hierarchies (frames, stations, resources, MUs)
- Automate experiments and parameter studies
- Build statistical evaluation and KPI dashboards
- Integrate external data (Excel, CSV, databases, OPC-UA)
- Explain Plant Simulation concepts to beginners and experts

## Prompt Files

| File | Purpose |
|------|---------|
| [prompts/system.md](prompts/system.md) | Core system prompt injected at skill start |
| [prompts/simtalk_syntax.md](prompts/simtalk_syntax.md) | SimTalk 2.0 language reference prompt |
| [prompts/model_design.md](prompts/model_design.md) | Model architecture guidance |
| [prompts/debugging.md](prompts/debugging.md) | Debugging and error-resolution guidance |

## Examples

| Folder | Contents |
|--------|---------|
| [examples/basic/](examples/basic/) | Variables, loops, simple method calls |
| [examples/intermediate/](examples/intermediate/) | Event control, routing, tables |
| [examples/advanced/](examples/advanced/) | Experiment manager, external integration |

## Reference

| File | Contents |
|------|---------|
| [reference/simtalk2_spec.md](reference/simtalk2_spec.md) | **Official SimTalk 2.0 spec summary (authoritative syntax)** |
| [reference/help_pdf_index.md](reference/help_pdf_index.md) | **Page index into the 11,621-page Help PDF** — look up, then read only the slice |
| [reference/sources.md](reference/sources.md) | Catalog of all source materials + environment context |
| [reference/simtalk_builtins.md](reference/simtalk_builtins.md) | Built-in functions & objects |
| [reference/object_types.md](reference/object_types.md) | Station, MU, resource type catalog |
| [reference/common_patterns.md](reference/common_patterns.md) | Reusable code patterns |
| [reference/simtalk_house_style.md](reference/simtalk_house_style.md) | **House style from the user's own code** — match these conventions |
| [reference/model_assistant_tool.md](reference/model_assistant_tool.md) | **The user's Model Assistant toolkit** (11 assistants + LLM AIBot) |

> The full Plant Simulation Help (`references/Plant Simulation Help.pdf`, ~120 MB) is **not**
> embedded in this skill. Use `help_pdf_index.md` to jump to the right pages and read only
> those — keeps the skill small.

## Tests

[tests/](tests/) — Eval prompts and expected outputs for skill validation.
