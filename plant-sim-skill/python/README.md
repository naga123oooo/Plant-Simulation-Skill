# Python helpers

## Static `.psfm` tools (standard library only)

- `resolve_inherited.py` resolves any YAML attribute through the `Origin` chain.
- `analyze_model.py` reports frames, resolved settings/geometry, connections, controls,
  inherited 3D properties/animations/JT assets, Track and Marker Transporter evidence,
  Worker/PickAndPlace resources, HBW3D/CranesAndMore derivations, carrier cycles, and
  Track/embedded-Transporter mechanisms.
- `compare_layout.py` matches two direct frames by object name and compares resolved
  types, positions (with an optional uniform translation), frame `AxesOrigin` for
  identity-layout checks, Conveyor/Track segments, and lengths.

These tools never start Plant Simulation and do not require `pywin32`.

## Python COM harness (`psim.py`)

Drive Plant Simulation headless from Python via the RemoteControl COM interface — the
same automation the PowerShell scripts use, for when you want Python (multi-process
orchestration, KPI analysis, comparing two models in one script).

See the [Python COM operation guide](../reference/python-com/README.md) for task
recipes and the Help and 24.4 type library inventory. Its evidence labels indicate
which calls or parameter combinations still need runtime probes.

## Requirements

- Windows + Plant Simulation installed (COM RemoteControl registered).
- `pywin32`: `py -m pip install pywin32`

## CLI

```powershell
py psim.py version
py psim.py validate "D:\path\Model.psfm\$.spp"
py psim.py --trust-model run "D:\path\Model.psfm\$.spp" "->integer; return version"
py psim.py --trust-model sim "D:\path\Model.psfm\$.spp" --frame .Models.Model --end 24:00:00 --drain Drain
```

> The `$` in `$.spp` is a normal character to Python, but **PowerShell** will try to
> expand it — wrap the path in **single quotes** when calling from PowerShell, or pass
> it from a `.py` file (see `scripts/*.py` for examples that avoid all shell quoting).

## Library

```python
from psim import PlantSim
with PlantSim(trust_model=True) as ps:       # only for reviewed/local model code
    ps.load(r"D:\models\MyLine.psfm\$.spp")
    print(ps.int("version"))
    ps.simulate(".Models.Model", "24:00:00") # Realtime off, reset, StartSimulation, poll
    print("throughput:", ps.int(".Models.Model.Drain.StatNumIn"))
```

Helpers: `st(code)` (raw SimTalk; value-returning code needs `->type;`), `int/real/str`
(typed reads), `simulate(frame, end)` (resets an owned session and checks the horizon),
`load`/`close`. See [session targeting](../reference/python-com/session.md) for
the active COM attachment conditions and [live building and adjustment](../reference/python-com/feedback.md)
for the worked example.

Loading a model can execute embedded SimTalk or Python. Trust is opt-in in both the
library and CLI; do not pass `trust_model=True`/`--trust-model` for an unreviewed model.

## The golden rule still applies

`LoadModel` does not catch SimTalk method-body errors — a broken method silently
returns `void`. Always functionally test with `st(...)` / `int(...)` and assert the
result; never trust "it loaded." See `../reference/gotchas.md`.

## Worked examples

`scripts/baseline_assembly1.py`, `scripts/introspect_assembly1.py`, and
`scripts/run_newassembly.py` (repo root) use this module to baseline the Siemens demo,
learn its parameters, and run a from-scratch analog for comparison.
