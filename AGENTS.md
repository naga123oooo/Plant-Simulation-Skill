# AGENTS.md

This file provides guidance to Codex (Codex.ai/code) when working with code in this repository.

## What this repository is

This is **not** a conventional software app. It is a knowledge-authoring + verification
project for **Siemens Tecnomatix Plant Simulation 2404** and its scripting language
**SimTalk 2.0**. The deliverable is a portable, drop-in **skill** for AI agents; everything
in it is meant to be *verified by driving Plant Simulation headless over COM*, not guessed
from docs. The repo therefore contains three intertwined things:

1. **Skill content** — prose/reference that becomes the agent skill (`plant-sim-skill/`, `skill/`).
2. **Real `.psfm` models** — actual Plant Simulation models used as ground truth and test fixtures.
3. **A PowerShell + COM test harness** — scripts that load models and run SimTalk to prove claims.

There is no build system, package manager, or git repo. Work happens by editing YAML/Markdown
and running PowerShell scripts against a local Plant Simulation install.

## The golden rule (this drives everything)

> **`LoadModel` does NOT catch SimTalk method-body errors.** A method with a compile or
> runtime fault silently **returns `void` at call time** — no error, no load failure. "The
> model loaded" proves *nothing* about the code.

Therefore: after ANY change to a SimTalk method or `.psfm` YAML, **functionally test it**
by calling it via COM `ExecuteSimTalk` and asserting the return value. A bare/empty return
where you expected a value means a silent break — consult `plant-sim-skill/reference/gotchas.md`
(reserved var names `root`/`ref`, duplicate `var`, invalid type decls like `var x:array`, and
mid-loop aborts that discard an entire accumulated string are the usual culprits, none of
which emit an error).

## Common commands

The COM bridge is driven from PowerShell or Python (`plant-sim-skill/python/psim.py`,
needs `pywin32`). ProgID defaults to
`Tecnomatix.PlantSimulation.RemoteControl.24.4` (override with `-ProgID ...25.4` for another
install). The COM entry point of a `.psfm` folder model is the `$.spp` file inside it; the
`$` **must be escaped as `` `$ ``** in PowerShell.

Portable harness (`plant-sim-skill/scripts/`, generic, parameterized — prefer these):

```powershell
# Does the model load headless? (PASS/FAIL + exit code)
powershell -File plant-sim-skill/scripts/com_validate.ps1 -Model "D:\Plant Simulation Skill\models\ExampleModel.psfm\`$.spp" -TrustModel

# Load + run one SimTalk probe (ExecuteSimTalk needs a declared return type)
powershell -File plant-sim-skill/scripts/run_simtalk.ps1 -Model "...\`$.spp" -SimTalk "->integer; return version" -ExpectedRegex '^\d+$' -TrustModel

# Pin behavior with a self-contained PASS/FAIL test (copy-and-fill template)
plant-sim-skill/templates/com-functional-test.ps1
```

`version` prints e.g. `24004012` (= 24.4 build 12) — proof the COM bridge works end to end.

Project-specific harness (root `scripts/`, targets the Model Assistant library):

```powershell
powershell -File scripts/test_all_assistants.ps1      # verify every Model Assistant loads, has an icon, opens its dialog
powershell -File scripts/test_modelsynccopy.ps1       # the ModelSyncCopy clone tool
powershell -File scripts/compare_models.ps1           # run two models a simulated day, compare KPIs
powershell -File scripts/test_factory51_advanced.ps1  # 3D/Track/Marker/Worker/crane runtime baseline
powershell -File scripts/test_factory51_fork_3d.ps1   # active-3D fork joint time and end positions
powershell -File scripts/test_factory51_pickandplace_repair.ps1 # deterministic repair dispatch/recovery
powershell -File scripts/test_factory51_hbw_contract.ps1 # WMS getStock/placeIntoStock reservation contract
```

The root scripts default to models under `D:\Plant Simulation Skill\models\`.
Pass `-Model` explicitly when testing a different fixture or running the repository from
another location.

The edit → validate → fix loop: edit `.psfm` YAML → `com_validate.ps1` (does it load? an
`RPC_E_SERVERFAULT` / `-2147417851` means bad YAML — bisect by moving files out) →
`run_simtalk.ps1` with an explicit expected result → copy
`templates/com-functional-test.ps1` into a real test and re-run the suite.

## Architecture & layout

**`plant-sim-skill/` — the canonical skill.** Self-contained, no dependency on the
120 MB Help PDF. `SKILL.md` is the Codex entry point (YAML frontmatter, auto-discovered
when copied under a `.codex/skills/` dir); `AGENTS.md` is the same guidance for Codex/other
agents; `README.md` explains how to import it. The real depth is in `reference/`:
- `simtalk-house-style.md` — **read first for any code.** Verified conventions + object/
  dialog/table/socket APIs + the InternalClassName map + reserved words.
- `simtalk-quickref.md` — syntax + verified built-ins (distributions use a `z_` prefix; many
  plausible names are wrong — verify, don't guess).
- `com-testing.md` — the PowerShell/COM recipe, return-type rule, error-code decoder.
- `psfm-yaml-format.md` — the `.psfm` format and the **required base-class `Origin` UUIDs**.
- `building-models-from-scratch.md` — authoring a working line as `.psfm` YAML.
- `gotchas.md` — the full trap list; check before debugging anything mysterious.

**Retired:** the legacy v1.0.0 skill and its stale getting-started doc now live under
`_hold/skill_legacy_v1/` and `_hold/getting_started_legacy.md` (moved out of the way;
they were prompt-based and pre-COM-verification). `plant-sim-skill/` is the single
source of truth.

**`.psfm` folder models** (Plant Simulation saves a model as a *folder* of per-object YAML
files; it loads by scanning the folder — there is no manifest, so adding/deleting object
`.yaml` files just works):
- `models/ModelAssistantDevelopment_2404_20250625.psfm` — the main working model. Contains the
  **Model Assistants** library (`ModelAssistants/`): tools like `ModelSyncCopy`, `AIBot`
  (LLM-backed), `Namer`, `ClassAssistant`, `FrameReplacer`, etc. Documented in `docs/`.
- `models/ExampleModel.psfm` — a hand-built assembly line used to validate model authoring.
- `models/Small Parts Production.psfm` — additional fixture.

**`references/`** — heavy source material NOT embedded in any skill: the ~120 MB
`Plant Simulation Help.pdf` (11,621 pp — never load whole; use the page index in
`skill/reference/help_pdf_index.md` and read only the needed slice), the official SimTalk 2.0
spec PDF + extracted text, and study/validation notes.

**`docs/`** — feature docs for the Model Assistants (e.g. `ModelSyncCopy.md`, `aibot_config.example.json`).

## Conventions when writing SimTalk or `.psfm` YAML

- Match `plant-sim-skill/reference/simtalk-house-style.md` for every line (header banner,
  `current.`/`rootfolder.`, `void`, `/=`, `for…next`, table bracket indexing).
- When editing `.psfm` YAML, the correct base-class `Origin` UUID per object type is mandatory
  (see `psfm-yaml-format.md`); `Program:`/`PythonCode:` are block scalars.
- **Security:** serializing or copying a Plant Simulation object carries its source verbatim,
  including any embedded secrets (API keys, hardcoded paths). Externalize secrets before
  sharing or committing copies.
