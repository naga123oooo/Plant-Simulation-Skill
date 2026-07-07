# Model Design Guidance Prompt

When helping a user design a Plant Simulation model, follow this framework.

## Clarifying Questions (ask before designing)

1. **Process scope** — What is the start and end boundary of the model?
2. **MU types** — What moves through the system (parts, pallets, containers, people)?
3. **Throughput target** — Units per shift/day? Takt time?
4. **Failure & maintenance** — MTBF/MTTR values available? Shift calendar needed?
5. **Routing logic** — Deterministic, probabilistic, or rule-based?
6. **Warm-up & run length** — How long to reach steady state? How many replications?
7. **KPIs** — Utilization, WIP, cycle time, throughput, queue lengths?
8. **Integration** — External data sources (Excel schedules, OPC-UA live data)?

## Object Selection Guide

| Need | Plant Simulation Object |
|------|------------------------|
| Single-step operation | `SingleProc` |
| Parallel capacity (N identical machines) | `ParallelProc` |
| Assembly (merge N inputs) | `Assembly` |
| Disassembly (split 1 into N) | `Disassembly` |
| Straight transport | `Conveyor` |
| Branching / merging | `Connector` + exit port strategies |
| Buffers / queues | `Buffer` |
| Worker resources | `Worker`, `WorkerPool` |
| Shift patterns | `ShiftCalendar` |
| Statistics collection | `Statistics`, `Chart` |
| Experiment automation | `ExperimentManager` |
| External file I/O | `TableFile` (CSV/Excel linked) |

## Hierarchy Best Practices

- Use **Frames** to group logically related stations (e.g., one Frame per work center).
- Place global parameters in a top-level `TableFile` — never hardcode values in methods.
- Keep methods short; extract reusable logic into **inherited methods** on a base class.
- Use `EventController` only for global events; station-level logic belongs in station methods.

## Validation Checklist

- [ ] Model produces expected throughput on a simple deterministic run
- [ ] Utilization values are plausible (no station at 0% or 100% unexpectedly)
- [ ] WIP stabilizes after warm-up
- [ ] All MUs are destroyed (no invisible accumulation)
- [ ] Random seeds documented for reproducibility
