# Testing Plant Simulation over COM (PowerShell)

How to drive Plant Simulation **headless** to validate model loads and—critically—
to **functionally test SimTalk methods**, which `LoadModel` does not check. No
Python/pywin32 needed; PowerShell talks to COM directly.

## Why functional testing is mandatory

`LoadModel` surfaces only **YAML / object-graph** errors (wrong `Origin` UUID,
duplicate vars, bad indentation) as a COM exception. It does **NOT** catch SimTalk
**method-body** errors. A method with a compile or runtime fault simply returns
`void` when called — no exception, no load failure. So:

> A clean `LoadModel` means the files parse. It says **nothing** about whether your
> methods work. Call every changed method via `ExecuteSimTalk` and assert the result.

## The COM object

```powershell
$rc = New-Object -ComObject "Tecnomatix.PlantSimulation.RemoteControl.24.4"   # or .25.4
$rc.SetNoMessageBox($true)        # suppress dialogs (autoexec may open one)
$rc.SetVisible($false)            # headless
$rc.SetSuppressStartOf3D($true)
$rc.SetSuppressOpenGL($true)
# Only after reviewing the model's embedded SimTalk/Python:
try { $rc.SetTrustModels($true) } catch {}
$rc.LoadModel("D:\...\Model.psfm\`$.spp")     # NOTE: escape $ as `$ in PowerShell
$res = $rc.ExecuteSimTalk("->integer; return 2+3")   # returns "5"
$rc.CloseModel(); $rc.Quit()
```

Other useful members: `$rc.GetValue(path)`, `$rc.SetValue(path, val)`,
`$rc.StartSimulation(path)`, `$rc.IsSimulationRunning()`, `$rc.ResetSimulation(path)`.

### Trust boundary

Loading a model can execute embedded SimTalk or Python. The portable scripts do
**not** call `SetTrustModels(true)` unless `-TrustModel` is supplied. Use that switch
only for reviewed local models and fixtures; do not use it to silence the trust
boundary for downloaded or unreviewed models.

## Running a simulation (and the RealTime trap)

`LoadModel` + `ExecuteSimTalk` only probes static state. To get throughput you must run
the clock: set `EventController.End`, `StartSimulation`, then poll `IsSimulationRunning`.

> **⚠ `EventController.RealTime` can default to `true`** — then the run executes at
> WALL-CLOCK speed (a 24 h sim takes ~24 h) and your poll loop just times out with mid-run
> counters that look like a stall. **Force it off, and re-assert it AFTER `ResetSimulation`**
> (reset can restore the model default). With it off a simulated day finishes in ~2 s.

```powershell
$ec = ".Models.Model.EventController"
$rc.ExecuteSimTalk("$ec.RealTime := false; $ec.End := str_to_time(`"24:00:00`")")
$rc.ResetSimulation($ec)
$rc.ExecuteSimTalk("$ec.RealTime := false")          # re-assert: reset may have reverted it
$rc.StartSimulation($ec)
while ($rc.IsSimulationRunning()) { Start-Sleep -Milliseconds 200 }
$thru = $rc.ExecuteSimTalk("->integer; return .Models.Model.Drain.StatNumIn")
```

Don't hand-roll this every time — use **`scripts/run_sim.ps1`**, which does exactly the
above (forces RealTime off, reset, re-assert, run to `-End`, print `-Probe` expressions)
and warns if RealTime is still true:

```powershell
powershell -File run_sim.ps1 -Model "...\`$.spp" -End "8:00:00" `
    -Probe ".Models.Model.Drain.StatNumIn",".Models.Model.F0.nLoaded" `
    -Assert ".Models.Model.Drain.StatNumIn > 0"
```

## ExecuteSimTalk — the return-type rule

To get a value back you **must declare a return type**, then `return`:

```powershell
$rc.ExecuteSimTalk("->string; return .Models.Model.S1.Name")     # value
$rc.ExecuteSimTalk("->boolean; return existsObject(`".Models.Model.S1`")")
$rc.ExecuteSimTalk(".Models.Model.S1.ProcTime := 30")            # statement (no ->, no value)
```

- A bare `return` with no `->type` **errors**.
- Multi-statement probes are fine: `"->string; var x:string := ...; return x"`.
- At the top level of `ExecuteSimTalk`, `current` is **undefined** — call methods by
  **absolute path** (`.ModelAssistants.X.M_Foo(...)`), not `current.M_Foo`.
- Quoting: inside a PowerShell double-quoted string, escape inner `"` as `` `" ``
  (backtick-quote). Or use a here-string (`@' ... '@`) for big SimTalk blocks.

Use the assertion flags instead of visually inspecting output:

```powershell
powershell -File scripts/run_simtalk.ps1 -Model "...\`$.spp" `
  -SimTalk "->string; return .Models.Model.MyMethod" `
  -RequireNonEmpty -ExpectedRegex '^OK:' -TrustModel
```

COM exceptions, failed assertions, and required-but-empty results return exit code 1.

## Error-code decoder

| HRESULT | Meaning | Usual cause |
|---------|---------|-------------|
| `-2147417851` `RPC_E_SERVERFAULT` "server threw an exception" | LoadModel/SimTalk faulted | bad YAML `Origin` UUID, duplicate var, bad block-scalar indentation |
| `-2147023170` `RPC_E_SERVERFAULT` "remote procedure call failed" | engine crashed/disconnected | severe model fault; often a follow-on of the above |
| value returned is empty when you expected one | **silent method break** | reserved var (`root`/`ref`), duplicate var, invalid type decl, mid-loop abort — see gotchas.md |

Some dangling `Origin` values do not throw: Plant loads the model but silently omits
the affected object. Catch these with `validate_psfm.ps1` and an `existsObject` probe.

To localize a LoadModel failure, **bisect**: move suspect object `.yaml` files out
of the `.psfm` folder, reload, add back. (The model loads by scanning the folder, so
removing a file just drops that object.)

## Pattern: PASS/FAIL functional test

Every behavior gets a self-contained script that loads the model, exercises the
method via `ExecuteSimTalk`, asserts on the *result*, and prints `RESULT: PASS` or
`RESULT: FAIL`. Start from
[../templates/com-functional-test.ps1](../templates/com-functional-test.ps1).
Keep them in a `scripts/` folder and run the whole suite after each change:

```powershell
Get-ChildItem scripts\test_*.ps1 | ForEach-Object {
    Write-Host "=== $($_.Name) ==="
    powershell -File $_.FullName
}
```

## Two-process / socket testing

Two `New-Object -ComObject` RemoteControl handles are **two separate Plant
processes** (distinct `GetCurrentProcessId`). To test cross-instance transfer:

1. Create `$a` and `$b`, both `LoadModel` the model.
2. On `$b` (receiver): set target + start the server socket.
3. On `$a` (sender): start the client, send.
4. Assert on **rebuilt content in `$b`**, not on send-side status (the async
   receive callback overwrites send-side status vars in loopback).

`Start-Sleep -Milliseconds 300` between send and assert lets the callback fire.

## Headless gotchas

- `SetVisible($false)` ⇒ `.Open` on a dialog runs without rendering. "No error
  thrown" = success; there is no readable open-state to assert.
- Always `CloseModel()` + `Quit()` in a `finally` and `ReleaseComObject` so the
  Plant process doesn't linger and lock the model folder.
- The model folder can be locked by a crashed prior run. Identify and terminate only
  the process created by the failed test; never kill every Plant Simulation process.

If Windows blocks a local script under the current execution policy, use a signed or
unblocked script. Where organizational policy permits, a process-scoped invocation
such as `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...` affects only
that child PowerShell process and does not change machine policy.
