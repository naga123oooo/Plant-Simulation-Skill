# Source Materials Catalog

Local authoritative sources this skill is built on. Paths are relative to the project root
(`D:\Plant Simulation Skill`).

| ID | Type | Source | Path | How to use |
|----|------|--------|------|-----------|
| SRC-1 | PDF (huge) | Plant Simulation Help 2504 (11,621 pp) | `references/Plant Simulation Help.pdf` | **Never load whole.** Use [`help_pdf_index.md`](help_pdf_index.md) to find a page range, then `Read` with `pages:` (≤20 pp). |
| SRC-2 | PDF | Official SimTalk 2.0 spec (CN/EN) | `references/Plant Simulation编程语言SimTalk2.0官方说明...pdf` | Authoritative 2.0 syntax. Curated → [`simtalk2_spec.md`](simtalk2_spec.md). |
| SRC-3 | text | Extracted EN text of SRC-2 | `references/simtalk2_extract.txt` | Grep-able raw text of the spec (Chinese glyphs garbled; English intact). |
| SRC-4 | MD | Help study / page map | `references/plant-simulation-help-study.md` | Human notes on SRC-1's chapter layout; basis for `help_pdf_index.md`. |
| SRC-5 | MD | COM validation log | `references/com-validation-log.md` | Real COM open/validate runs; ProgID `Tecnomatix.PlantSimulation.RemoteControl.25.4`. |
| SRC-6 | MD | Reference index | `references/reference-index.md` | Original index stub. |
| SRC-7 | model (YAML) | **User's Model Assistant toolkit** | `models/ModelAssistantDevelopment_2404_20250625.psfm/` | Real SimTalk + Python. Curated → [`model_assistant_tool.md`](model_assistant_tool.md) and [`simtalk_house_style.md`](simtalk_house_style.md). Read individual `*.yaml` (`Program:`/`PythonCode:` fields) for examples. |
| SRC-8 | PPTX | Model Assistant intro (CN & EN) | `references/Model Assistant Help Notes (CN & EN)_20240925.pptx` | Per-assistant UI/feature reference. |
| SRC-9 | PPTX | "Revolutionize modeling workflow" deck | `references/Revolutionize your modeling workflow with model assistant agents_20250630.pptx` | Vision, roadmap (→ function-calling → MCP), assistant list. 128 MB (embedded media) — extract slide XML, don't open whole. |

## Environment context (from the logs)

- Work centers on a **folder model** (`.psfm`) named *Model Assistants Development*,
  serialized as per-object `.yaml` files under Git.
- Validation is done by opening the model via **COM** (`Tecnomatix.PlantSimulation.RemoteControl.25.4`)
  and calling `LoadModel`.
- **Installed/authoring version: Plant Simulation 2404 (24.4)** — the `.psfm` model reports
  `ApplicationVersion: 24.4.12.3221`. (Earlier COM logs referenced 25.4; the active toolkit is 24.4.)
- The user's deliverable is the **Model Assistant** toolkit (SRC-7): 11 assistants + an LLM
  AIBot, serialized as per-object `.yaml`. See [`model_assistant_tool.md`](model_assistant_tool.md).

## Authority order when answering

1. **Syntax / language** → `simtalk2_spec.md` → SRC-2/3 → Help ch. 12 (SimTalk Reference).
2. **Object behavior / attributes** → Help ch. 11 (Objects Reference) via `help_pdf_index.md`.
3. **External automation** → Help 15-209 (COM) + `com-validation-log.md`.
4. **Folder-model / Git / YAML serialization** → Help pp. 274–283.

When a built-in name or signature is uncertain, say so and point to the exact Help page
rather than guessing.
