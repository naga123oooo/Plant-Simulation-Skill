# Getting Started

## What is this project?

A Claude Code **skill** for expert Plant Simulation and SimTalk 2.0 assistance.
The archived skill is defined in
[`skill_legacy_v1/skill.md`](skill_legacy_v1/skill.md).

## Directory Map

```
Simulation Software/
├── skill/                    # Skill definition (prompts, examples, tests)
│   ├── skill.md              # Skill manifest
│   ├── prompts/              # System and topic-specific prompts
│   │   ├── system.md
│   │   ├── simtalk_syntax.md
│   │   ├── model_design.md
│   │   └── debugging.md
│   ├── examples/             # Annotated SimTalk code examples
│   │   ├── basic/
│   │   ├── intermediate/
│   │   └── advanced/
│   ├── reference/            # Language and object reference sheets
│   │   ├── simtalk2_spec.md       # Official SimTalk 2.0 spec summary (authoritative)
│   │   ├── help_pdf_index.md      # Page index into the 11,621-page Help PDF
│   │   ├── sources.md             # Source materials catalog + environment context
│   │   ├── simtalk_builtins.md
│   │   ├── object_types.md
│   │   └── common_patterns.md
│   └── tests/                # Eval prompts for skill validation
│       └── eval_prompts.md
├── references/               # Source materials (NOT embedded in skill)
│   ├── Plant Simulation Help.pdf            # 11,621 pp — indexed, never loaded whole
│   ├── Plant Simulation...SimTalk2.0...pdf  # official SimTalk 2.0 spec
│   ├── simtalk2_extract.txt                 # extracted EN text of the above
│   ├── plant-simulation-help-study.md       # page-map study notes
│   ├── com-validation-log.md                # COM open/validate runs
│   └── reference-index.md
├── models/                   # Plant Simulation model files (.spp)
│   └── templates/            # Reusable model starting points
├── scripts/                  # Utility scripts (export, batch run, etc.)
└── docs/                     # Project documentation
    └── getting_started.md    # This file
```

> **Big PDF policy:** `references/Plant Simulation Help.pdf` (~120 MB) is the authoritative
> source but is never embedded in the skill. Look up topics in
> `skill/reference/help_pdf_index.md`, then read only the needed page range.

## Adding Content

- **New SimTalk patterns** → `skill/reference/common_patterns.md`
- **New examples** → `skill/examples/<level>/`
- **New eval tests** → `skill/tests/eval_prompts.md`
- **Model templates** → `models/templates/` (`.spp` files)
