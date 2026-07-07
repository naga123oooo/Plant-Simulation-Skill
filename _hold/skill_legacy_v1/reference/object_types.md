# Plant Simulation — Object Type Catalog

## MU (Moving Unit) Types

| Object | Use Case |
|--------|---------|
| `Entity` | Generic part or product |
| `Container` | Holds other MUs (batch/pallet) |

## Station Objects

| Object | Key Attributes | Notes |
|--------|---------------|-------|
| `SingleProc` | `procTime`, `capacity`, `failureTime`, `repairTime` | Most common processing station |
| `ParallelProc` | `numMachines`, `procTime` | N identical parallel machines |
| `Assembly` | `numInputs`, `procTime` | Merges N MU streams into one |
| `Disassembly` | `numOutputs`, `procTime` | Splits one MU into N outputs |
| `Buffer` | `capacity` | Queue/storage; FIFO by default |
| `Conveyor` | `length`, `speed`, `accumulating` | Transport; can be accumulating |
| `Source` | `interArrivalTime`, `quantity` | Generates MUs |
| `Drain` | — | Destroys MUs (sink) |
| `Connector` | — | Routes via exit port strategies |

## Resource Objects

| Object | Key Attributes | Notes |
|--------|---------------|-------|
| `Worker` | `speed`, `home` | Single named worker |
| `WorkerPool` | `numWorkers` | Pool of interchangeable workers |
| `AGV` | `speed`, `track` | Automated guided vehicle |

## Data & Control Objects

| Object | Use Case |
|--------|---------|
| `TableFile` | Store parameters, schedules, results |
| `ShiftCalendar` | Define working/break/holiday patterns |
| `EventController` | Simulation control & global events |
| `ExperimentManager` | Design of experiments, parameter studies |
| `Chart` | Real-time visualization of statistics |
| `Statistics` | Collect and report KPIs |
| `Method` | Standalone reusable SimTalk method |

## Common Attributes (Most Stations)

| Attribute | Type | Description |
|-----------|------|-------------|
| `statWorkingTime` | time | Accumulated working time |
| `statWaitingTime` | time | Accumulated waiting/idle time |
| `statFailureTime` | time | Accumulated failure time |
| `statNumIn` | integer | MUs entered |
| `statNumOut` | integer | MUs exited |
| `utilizationRate` | real | Working time / total time (0–1) |
