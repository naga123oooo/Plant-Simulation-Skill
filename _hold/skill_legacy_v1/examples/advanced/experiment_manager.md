# Example: Automating a Parameter Study with ExperimentManager

**Level:** Advanced
**Concept:** ExperimentManager, parameter sweep, results collection (SimTalk 2.0)

## Goal

Sweep machine cycle time from 30 s to 90 s in 10 s steps and record throughput.

## Step 1 — Parameterize the model

Store cycle time in `Params` (row 1, col 2). Reference it in `SingleProc1.ProcTime`:

```simtalk
.Params.cell(2, 1)        -- numeric cell; no conversion needed
```

## Step 2 — Results collection method (run at end of each scenario)

```simtalk
var throughput: real := .SingleProc1.statNumOut
var cycleTime:  real := .Params.cell(2, 1)
var row: integer := .Results.yDim + 1
.Results.cell(1, row) := cycleTime
.Results.cell(2, row) := throughput
```

## Step 3 — ExperimentManager configuration

| Field | Value |
|-------|-------|
| Input parameter | `.Params.cell(2,1)` (or an observer-type input) |
| Range | 30, 40, 50, 60, 70, 80, 90 |
| Stop time | `8:0:0` (8 h) |
| Warm-up | `1:0:0` (1 h) |
| End-of-run method | `collectResults` |
| Replications | 5 per scenario |

## Step 4 — Export results

```simtalk
.Results.writeExcelFile("results.xlsx")          -- verified; or writeExcelXMLFile (no Excel needed)
```

> `writeExcelFile` is a verified built-in. ExperimentManager input/observer wiring varies by
> version — verify in the Help (Objects Reference, ch. 11; ExperimentManager).
