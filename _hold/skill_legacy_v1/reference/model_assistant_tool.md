# Model Assistant — the user's own Plant Simulation toolkit

> Source: `models/ModelAssistantDevelopment_2404_20250625.psfm` (YAML export, Plant Sim **24.4** /
> "2404"), plus two intro decks in `references/`. Author: **Zhu Yi (yizhu@siemens.com)**,
> Siemens DI, with Yang Yang; built for the RC-CN Plant Simulation Community.

## What it is

A library of **Model Assistants** loaded into Plant Simulation to remove low-value, repetitive
manual modeling work and to standardize how a team builds and shares models. Each assistant is
a Frame/Network under `.ModelAssistants` containing a `Dialog`, supporting `Method`s, and
data tables. The roadmap goes 2D dialogs → LLM chatbot → function-calling → multi-function
chains → MCP server → autonomous SimTalk generation.

## The assistants (folder → purpose)

| Folder under `ModelAssistants/` | Purpose |
|---|---|
| `Namer/` | Batch-rename selected objects by rule: Default Name + connector + start No., with custom sort-key priority |
| `QuickArrayTool/` | Derive an object **matrix** in a frame with X/Y/Z spacing, counts, and creation-priority direction (Coordinates3D in meters) |
| `ClassAssistant/` | Build & sort the class-library **folder tree** (Workshop\Layer\ProductionLine), new model/lib generators, Internal-folder method setup |
| `FrameReplacer/` | Search a target Frame and **replace** all objects of one class with another; `merge` (keep user attrs) or `exchange` (full replace); optionally recurse into sub-frames |
| `FrameEncrypt/` | Batch **encrypt/decrypt (lock/unlock)** Frames & Methods with a password (needs PS ≥ 16.1) |
| `ClassAttrDepulicator/` | Copy user-defined **attributes between classes** (type and/or value) |
| `Calculator3D/` | Convert/rotate objects: Euler-angle ↔ axis-angle, group rotation, undo |
| `ModelSyncCopy/` | **(added 2026-06-07)** Copy objects across two `.spp` instances over a TCP Socket: serialize a source frame (class/name/position/scalar attrs/connectors) → send → reconstruct in a target frame. Also a local Copy/Paste path. Has `DialogModelSyncCopy` (GUI). COM-tested. See `docs/ModelSyncCopy.md` + `docs/ModelSyncCopy_操作说明书.md`. |
| `AutoSave/` | **Auto-save** the model on an interval (save / save-as "-Autosave"); On=red icon, Off=blue; option to pause running methods while saving |
| `AIBot/` | **LLM chatbot**: classifies the user's natural-language request and triggers the right assistant (function-calling) |
| `Assistants/` | Shared infrastructure: user-menu/ribbon registration, icon create/delete, frame-candidate discovery, command tabs |
| `Internal/` | Lifecycle: `autoexec`, `autoexecLoadObj`, `onCloseModel`, icon export, socket |
| `BasicObjects/` | Local copies of base objects (Method, Dialog, Button, DataTable, …) the tools derive from |

## AIBot architecture (the LLM piece)

- `AIBot/InputText` (user prompt) → `M_SendRequest` calls `Py_SendRequest.call("llm_request_to_string", InputText)`.
- `Py_SendRequest` is a **PythonModule**: posts to an Azure OpenAI `gpt-4o` deployment, asks the
  model to return strict JSON with keys `AutoSave, ClassAssistant, Namer, FrameReplacer,
  QuickArray, Others`, validates it with a pydantic `Item`, returns the JSON string.
- `M_Response` parses the JSON (`var j:json; j.parse(...)`) and `switch`es on each key to open
  the matching assistant dialog (e.g. `rootfolder.QuickArrayTool.DialogArraryTool.Open`).
- `M_SetPyEnv` sets the interpreter via `setPythonDLLPath(...)`.

### ⚠️ Security note (flag to user)
`AIBot/Py_SendRequest.yaml` contains a **hardcoded Azure OpenAI endpoint and API key** in
plain text, and `M_SetPyEnv` hardcodes a machine-specific `python313.dll` path. Before any
sharing/open-sourcing: rotate that key, move it to an env var / external config, and make the
Python path configurable. (See spawned follow-up task.)

## Why it matters for this skill

When the user asks for help, prefer **patterns and object/method names that match this
codebase** (see `simtalk_house_style.md`). Extending an assistant, adding a new one, or wiring
the AIBot's function-calling are the most likely requests.
