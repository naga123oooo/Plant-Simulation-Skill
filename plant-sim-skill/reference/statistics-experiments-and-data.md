# Statistics, Experiments, and External Data

Use this reference to design the result layer and study plan around a working Plant
Simulation mechanism. It combines the skill's 24.4-verified Chart/DataTable patterns
with Help-derived discovery from Siemens Plant Simulation Help 2026. Items marked
**Help-derived** require a target-version probe before implementation is called done.

## Contents

- [Build an output pipeline](#build-an-output-pipeline)
- [Define the statistics period](#define-the-statistics-period)
- [Choose a result object](#choose-a-result-object)
- [Separate dashboards from experiments](#separate-dashboards-from-experiments)
- [Prepare stochastic input data](#prepare-stochastic-input-data)
- [Choose a data-integration mechanism](#choose-a-data-integration-mechanism)
- [Acceptance gates](#acceptance-gates)

## Build an output pipeline

Treat outputs as model functionality, not decoration:

```text
raw object state/statistics
  -> named metric and denominator
  -> sampling/aggregation table
  -> Chart, Display, explorer, or report
  -> end-of-run assertion
```

Freeze each metric's source, unit, denominator, warm-up policy, sampling interval,
and aggregation before adding UI objects. For production models, normally expose:

- hourly and daily finished output;
- station Working, Waiting, Blocked, Failed, and Setting-up portions where relevant;
- buffer/store occupancy and dwell-time indicators;
- one declared bottleneck rule rather than an unlabeled maximum;
- the run horizon, shift calendar, warm-up, and replication policy.

Use the verified DataTable/Chart, AttributeExplorer, and Display YAML in
[object-yaml-catalog.md](object-yaml-catalog.md). Do not create an empty Chart or
table as a placeholder.

## Define the statistics period

**Help-derived:** material-flow objects collect resource/product statistics during
the run, and the EventController can exclude a warm-up interval by resetting
statistics. Verify the exact 24.4 property or method before automating it.

Keep these clocks distinct:

- **elapsed simulation time** — includes off-shift periods unless explicitly gated;
- **scheduled production time** — shift time minus breaks and planned exclusions;
- **statistics collection time** — begins after any warm-up reset;
- **calendar bucket** — hour/day label used by the output table.

For utilization, state the denominator explicitly. A machine that works four hours
inside an eight-hour shift is 50% utilized on scheduled time, not 16.7% of a full
day. If the model runs multiple days, record zero-output off-shift buckets rather
than silently dropping them when the contract calls for a full calendar view.

## Choose a result object

| Question | Preferred object | Completion contract |
|----------|------------------|---------------------|
| How does output or occupancy change over time? | Chart backed by a DataTable | Table has timestamp/bucket rows; Chart resolves to it; series exist |
| What is the current value during a run? | Display | Path resolves to a typed scalar and changes when expected |
| Which state portions differ across stations? | AttributeExplorer or stacked Chart | Object and attribute lists are non-empty; portions use one denominator |
| Do managers need one end-of-run page? | HtmlReport (**Help-derived**) | Every referenced object/table/view resolves; report can be generated |
| Where do parts, Workers, or AGVs flow? | SankeyDiagram (**Help-derived**) | Source mechanism is bound and at least one runtime flow is present |
| Which part occupied which resource and when? | GanttChart (**Help-derived**) | Data collection is enabled and both part/resource views contain data |
| What does operation cost or consume? | CostAnalyzer/energy statistics (**Help-derived**) | Cost/energy states are configured and totals reconcile with sources |

**Help-derived:** Chart supports direct table data and sampled/watched input
channels; Display is intended for live scalar values; HtmlReport composes values,
tables, Charts, and hierarchical subreports. Treat those UI capabilities as
discovery until their exact serialized fields and runtime behavior are pinned on
the target version.

## Separate dashboards from experiments

A dashboard describes one run. An experiment estimates how outputs respond to
inputs across repeated runs. Do not present one stochastic run as a statistically
reliable conclusion.

Before using ExperimentManager, freeze:

- input factor paths, types, units, and allowed levels/ranges;
- output metric paths/methods and optimization direction, if any;
- end condition and warm-up period;
- replications/observations per factor combination;
- random-stream and seed policy;
- confidence level and the comparison rule;
- failure handling for incomplete or void runs.

**Help-derived:** ExperimentManager varies input values, repeats observations with
different seeds, and presents means, dispersion, confidence intervals, and
min/max or box-style views. It can use object attributes, Methods, table entries,
or recognized distribution parameters as inputs/outputs. Verify configuration and
report APIs on 24.4 before encoding them in `.psfm` or SimTalk.

For optimization, define a scalar objective and constraints first. A genetic
optimizer gives an approximate stochastic solution; it does not repair an invalid
model, an unstable KPI, or a missing replication policy.

## Prepare stochastic input data

Separate source data into:

- static system data: product mix, lot sizes, layout, routes, shifts;
- resource data: worker quantities/skills, travel distances, machine capacities;
- stochastic data: processing/setup times, failures and repairs, rejects, arrivals.

**Help-derived:** DataFit can estimate distribution parameters and compare
goodness-of-fit tests. Bounds change the resulting mean and standard deviation, so
do not truncate a distribution without documenting that effect. Preserve the raw
sample, filters, chosen test, significance level, fitted parameters, and rejected
alternatives in the project evidence.

After fitting, test the actual Plant Simulation distribution call separately. The
Help-derived name or parameter order is not considered verified until a typed
`ExecuteSimTalk` probe returns an expected value/range on the target version.

## Choose a data-integration mechanism

| Data need | Candidate | Guardrail |
|-----------|-----------|-----------|
| Small controlled CSV/text/Excel exchange | DataTable/List import/export (**Help-derived**) | Fix column types; validate row/column counts after import |
| Hierarchical XML | XMLInterface (**Help-derived**) | Restrict context/path; validate required nodes and round-trip output |
| Existing enterprise database | ODBC/Oracle interface (**Help-derived**) | Keep credentials external; use one owner per transaction sequence |
| Local structured trace/results | SQLite (**Help-derived**) | Use a temp database for tests; assert insert/read/close behavior |
| Live peer-to-peer messages | Socket | Use the verified two-process pattern in [simtalk-house-style.md](simtalk-house-style.md) |
| Python-backed transformation | PythonModule | Externalize packages/configuration and assert returned values over COM |

Import only the data the model needs, normalize types before business logic uses
the table, and export results after assertions have passed. Never commit passwords,
tokens, DSNs tied to a user machine, or proprietary production datasets.

## Acceptance gates

Use all applicable gates:

1. **Static:** every metric, table, Chart/report, factor, and data source has a
   resolvable path and declared type.
2. **Functional:** every authored Method returns a typed non-void result; each data
   adapter completes a small round trip.
3. **Simulation:** output tables become non-empty, Chart bindings remain valid,
   off-shift/warm-up behavior matches the contract, and totals reconcile.
4. **Experiment:** all factor combinations finish; each has the requested number of
   valid observations; seeds and confidence settings are recorded.
5. **Counterfactual:** changing one input factor or disabling one resource produces
   a directionally plausible change in the intended output.

Do not promote a Help-derived object or API to the verified catalog until a fixture
and repeatable assertion exist.
