# Templates

This folder contains copyable starting points for Plant Simulation skill work.
Replace all `__PLACEHOLDER__` values before using YAML or PowerShell files in a
real model/test.

| Template | Use |
|----------|-----|
| [empty.psfm/](empty.psfm/) | Known-good seed model for authoring a new `.psfm` folder model. |
| [method.yaml](method.yaml) | Method object YAML with verified `Program: |+1` indentation. |
| [object.yaml](object.yaml) | Generic object/connector YAML skeleton for frame contents. |
| [com-functional-test.ps1](com-functional-test.ps1) | PASS/FAIL COM test scaffold for one method or behavior. |

## `empty.psfm` - the seed model for authoring from scratch

A minimal, **known-good** `.psfm` folder model: the full standard class library
(`MaterialFlow/`, `InformationFlow/`, `MUs/`, `Resources/`, `UserInterface/`,
`Fluids/`, `Tools/`, `UserObjects/`) plus an **empty user frame** at
`Models/Model/` (just the frame `$.yaml` + an `EventController`). It is a faithful
copy of `ExampleModel.psfm` with every user object stripped, so it is guaranteed to
load over COM and its class UUIDs match the table in
[`../reference/psfm-yaml-format.md`](../reference/psfm-yaml-format.md).

Do not author into this folder directly — clone it:

```powershell
powershell -File ../scripts/scaffold_model.ps1 -Dest "D:\work\MyLine.psfm" -Uuids 12
```

That prints the class UUIDs (each object's `Origin:`) and a batch of fresh instance
UUIDs. Then add object YAML under `<Dest>\Models\Model\` and validate with
`com_validate.ps1`.

## Why a whole library copy and not a hand-built stub

Class UUIDs are **per-model** (see the reference) — an instance's `Origin` must equal
the UUID of the class file *in the same model*. Shipping the real library folders is
what lets the documented UUID table be correct and lets a generated model load without
a GUI round-trip. The COM entry point `$.spp` is a 0-byte sentinel; the model loads by
scanning the folder.
