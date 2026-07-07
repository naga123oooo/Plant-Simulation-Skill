# Plant Simulation / SimTalk 2.0 — Portable Vibe-Coding Skill

A drop-in knowledge + tooling bundle for developing and **testing** Siemens
Tecnomatix Plant Simulation models and SimTalk 2.0 code. Self-contained: no
dependency on the 120 MB Help PDF or any specific project layout.

Everything here was verified by driving Plant Simulation 2404 headless over COM.

## What you get

- `SKILL.md` — the skill manifest + workflow (entry point for Claude Code).
- `AGENTS.md` — the same guidance framed for Codex / agent projects.
- `ROADMAP.md` — maintainer plan for growing the skill with verified coverage.
- `reference/` — verified SimTalk conventions, language quickref, COM testing
  recipe, `.psfm` YAML format, and the hard-won gotcha list.
- `scripts/` — portable PowerShell harness for the edit → validate → fix loop.
- `templates/` — copyable YAML and COM-test scaffolds for common agent jobs.
- `tests/` — evaluation prompts and regression cases for the skill itself.

## Import into a Claude Code project

Claude Code auto-discovers skills with a `SKILL.md` (YAML frontmatter) under a
skills directory. Either:

**Project-local (recommended):**
```
<your-project>/.claude/skills/plant-sim-skill/            <- copy this whole folder here
```

**User-global (available in every project):**
```
~/.claude/skills/plant-sim-skill/                         <- copy this whole folder here
```

Then start (or `/reload`) Claude Code in that project. The skill activates on
Plant Simulation / SimTalk topics (see the `description:` in `SKILL.md`). You can
also point at it explicitly: "use the plant-simulation-simtalk skill".

## Import into a Codex (or other agent) project

Codex reads `AGENTS.md`. Two options:

1. **Copy the folder** into your repo (e.g. `tools/plant-sim-skill/`) and add one
   line to your repo-root `AGENTS.md`:
   ```
   For Plant Simulation / SimTalk work, follow tools/plant-sim-skill/AGENTS.md
   and use the harness in tools/plant-sim-skill/scripts/.
   ```
2. **Or** copy this folder's `AGENTS.md` content directly into your root
   `AGENTS.md` and the `reference/` + `scripts/` folders alongside it.

## First-run sanity check

From this folder, confirm COM is reachable and a model loads:

```powershell
# adjust the model path and the COM version to your install
powershell -File scripts/com_validate.ps1 -Model "D:\path\to\Model.psfm\`$.spp" -ProgID "Tecnomatix.PlantSimulation.RemoteControl.24.4"
powershell -File scripts/run_simtalk.ps1  -Model "D:\path\to\Model.psfm\`$.spp" -SimTalk "->integer; return version"
```

`version` prints an integer like `24004012` (= 24.4 build 12) — proof the COM
bridge works end to end.

## The one rule that matters most

`LoadModel` does **not** catch SimTalk method-body errors — a broken method just
returns `void`. **Always functionally test methods via `ExecuteSimTalk`**, never
trust "it loaded." See `SKILL.md` → "The golden rule" and `reference/gotchas.md`.
