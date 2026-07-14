# Object YAML Catalog (verified)

Copy-ready `.psfm` YAML for the core authoring object set. Every block below is
extracted from `ExampleModel.psfm` — a model proven to load, wire, and simulate over
COM (Plant Sim 2404, pinned by `scripts/test_examplemodel.ps1`). Use alongside
[`psfm-yaml-format.md`](psfm-yaml-format.md) (the `Origin` UUID table + format rules)
and [`building-models-from-scratch.md`](building-models-from-scratch.md) (the
persisted-vs-runtime split and the build→validate loop).

## Conventions used in every object

- `InternalClassType` — the class (Source, Conveyor, Station, …). Required.
- `Name` — the object's name. **Required** (the filename is NOT the name; omit it and
  you get duplicate class-default names).
- `Coordinate3D: [x, y, z]` — in a fresh `AxesOrigin: [0,0]` frame, Y is negative
  downward and positive Y can throw "outside the Frame". Lay a new line left→right by
  increasing X. A centered reconstruction may retain negative X/positive Y only when
  the frame's non-zero `AxesOrigin` is preserved and COM-validated.
- `Origin` — the **per-model class UUID** (see the table in `psfm-yaml-format.md`;
  values below are the shipped-skeleton UUIDs).
- `UUID` — unique per object (`[guid]::NewGuid()`).
- `$SequenceNumber` — a unique small int within the frame.
- `$Successors` / `$Predecessors` — the connection graph (see "Wiring" at the bottom).

## Material-flow objects

### Source — emits MUs at a fixed interval
```yaml
InternalClassType: Source
Name: Source_Parts
Coordinate3D: [0,-8,0]
Origin: 290c1326-a7fe-4562-9acc-e33f80b85de0
UUID: <fresh-guid>
Interval: 57                 # seconds between MUs (a plain scalar, safe to bake)
# MUSelection: "Constant"    # set with Path when selecting a non-default MU class
# Path: <MU-class-UUID>       # e.g. this model's Container class UUID
$SequenceNumber: 2
$Successors:
-
 $Succ: <next-object-UUID>
 Origin: 612f95de-cd47-416c-8822-5587b5c7cf26   # Connector class UUID
 UUID: <fresh-connector-guid>
 $SequenceNumber: 101
```
> Do NOT use `MU:` (read-only/invalid). A Source emits the default Part when `Path`
> is omitted. For pallets/carriers, bake `MUSelection: "Constant"` plus `Path:` using
> the target model's Container class UUID (or a verified class path), then confirm
> `Source.Path` over COM.

### Conveyor — moving length; entry sensor via `EntranceCtrl`
```yaml
InternalClassType: Conveyor
Name: Conv1
Coordinate3D: [5,-8,0]
AutomaticStop: false
TransferLengthToObject: false
Width: 1
Length: 10                   # functional length (drawn curve can't be authored headless)
Speed: 0.1
Origin: 160d9eeb-feb9-45b7-970e-8fafda287bd9
UUID: <fresh-guid>
EntranceCtrl: ".Models.Model.OnSensor"   # fires per MU entering — the headless "sensor"
$SequenceNumber: 3
$Successors: [ ... ]         # as Source
$Predecessors:
- <connector-UUID-from-predecessor>
```

### Station (SingleProc) — single-part processing
```yaml
InternalClassType: Station
Name: MS1
Coordinate3D: [10,-8,0]
Origin: 5cdcfda0-aa22-413c-be9d-584ce54d1904
UUID: <fresh-guid>
ProcTime: 12                 # seconds
$SequenceNumber: 4
$Successors: [ ... ]
$Predecessors: [ ... ]
```
Optional control-method hooks (path strings, bake-safe): `EntranceCtrl`, `ExitCtrl`,
`ProcCtrl`, `FailCtrl`. A Station with **two** successors + an `ExitCtrl` must route
*every* MU explicitly (see QualityCheck below) or the line jams.

### Buffer — capacity store, passthrough
```yaml
InternalClassType: Buffer
Name: Buffer1
Coordinate3D: [25,-8,0]
Origin: dd39b8c9-9e3c-41b2-a2e7-1ca67c2c555e
UUID: <fresh-guid>
$SequenceNumber: 7
$Successors: [ ... ]
$Predecessors: [ ... ]
```

### AssemblyStation — joins multiple inputs into one product
```yaml
InternalClassType: AssemblyStation
Name: Assembly
Coordinate3D: [30,-8,0]
Origin: cac30d0d-6a0b-4a25-848d-6a6e56a283f9
UUID: <fresh-guid>
ProcTime: 18
MainMU: 1                    # which predecessor index is the carrier
AssemblyMode: "Delete MUs"  # robust default: consume inputs, emit a product MU
EntranceCtrl: ".Models.Model.OnAssembly"
$SequenceNumber: 8
$Successors: [ ... ]
$Predecessors:              # MULTIPLE inputs = multiple connector UUIDs
- <connector-from-line-A>
- <connector-from-line-B>
```
> `"Attach MUs"` mode deadlocks unless the `AssemblyList` booking table is populated
> (string-typed, awkward) — prefer `"Delete MUs"`. Empty list ⇒ 1 MU per predecessor.

### Drain — sink (counts throughput in `StatNumIn`)
```yaml
InternalClassType: Drain
Name: Drain
Coordinate3D: [50,-8,0]
Origin: 83ea6789-70da-420d-88f3-e81570cd4876
UUID: <fresh-guid>
$SequenceNumber: 12
$Predecessors: [ ... ]      # no $Successors
```

## Information-flow objects

### Method — SimTalk code (control logic, Init, monitors)
```yaml
InternalClassType: Method
Name: QualityCheck
Coordinate3D: [20,-2,0]
Origin: e9640074-f663-4598-b36d-6ef4ce367e09
UUID: <fresh-guid>
$SequenceNumber: 24
Program: |+1
 ------------------------------------------------------------
 --| Function : ExitCtrl of MS5 - routes ~8% of parts to Scrap
 --| Called   : MS5.ExitCtrl  (@ = the MU leaving MS5)
 ------------------------------------------------------------
 if z_uniform(1, 0.0, 1.0) < 0.08
     current.ScrapCount := current.ScrapCount + 1
     @.move(current.Scrap)
 else
     @.move(current.Conv2)
 end
```
`Program: |+1` uses one YAML indentation space. Top-level SimTalk lines start with
that one space; nested SimTalk lines contain additional code indentation. Inside a
control method `@` = the MU and `current` = the frame. Route every MU on every path.

### Variable — typed scalar (counters, params)
```yaml
InternalClassType: Variable
Name: SensorCount
Coordinate3D: [30,-2,0]
Origin: c3f73d39-d7ac-41db-a87a-218352941aff
UUID: <fresh-guid>
$SequenceNumber: 17
DataType: integer            # integer | real | boolean | string | time | object | json
Value: 0
```

For a newly authored instance derived from the seed Variable class, use direct
`DataType:`. Plant Simulation 2404 loaded `$DataType: string` alone as the inherited
integer in the carrier-loop KPI fixture; `DataType: string` was COM-proven by assigning
and returning `BottleneckStation`.

### DataTable — must carry `$Data:` or LoadModel hard-crashes
```yaml
InternalClassType: DataTable
Name: UtilData
Coordinate3D: [45,-2,0]
Origin: fd5fbd6d-29be-4174-9f58-18c067b4d996
UUID: <fresh-guid>
$SequenceNumber: 20
$Data:                       # REQUIRED even when empty
```
Fill cells at runtime: `t.setDataType(col,"string"|"real")`, then `t[col,row] := val`.

For a table that must already be readable before the first reset, persist its column
headers, types, and seed rows. This minimal form was COM-loaded and then overwritten
successfully by `deleteContents`/`setDataType` at reset:

```yaml
$Data:
 ListFormat:
  ColumnIndex: true
  ColumnWidth: 20
  DataType: string
  MaxXDim: 3
  ShowDataType: true
 ColumnIndex: [string,4,~,"Simulation Hour","Finished Output","Cumulative Output"]
 Columns:
 - [1,integer,1,0]
 - [2,integer,1,0]
 - [3,integer,1,0]
```

The third item in each `Columns` row is the number of persisted cells and must match
the values that follow it. Add columns incrementally and COM-load after each change;
malformed nested `$Data` can terminate the remote Plant Simulation process with
`0x800706BE`, rather than returning a useful YAML error.

### Chart — bind to a DataTable, fill live
```yaml
InternalClassType: Chart
Name: UtilChart
Coordinate3D: [50,-2,0]
Origin: 4eaedeef-39df-48e7-b361-445c488bd974
UUID: <fresh-guid>
Title: "Utilization of the stations"
ChartType: "Bars"
DataInColumn: true
DataRange: "{1,1}..{2,*}"
DataTable: ".Models.Model.UtilData"   # path string DOES bake
UseInputChannels: false               # REQUIRED for a DataTable-driven chart
$SequenceNumber: 21
```

`DataTable:` alone is not sufficient when the inherited Chart class has
`UseInputChannels = true`; the model loads, but the chart continues reading its empty
input-channel table. Functionally assert both bindings over COM:

```simtalk
-> boolean
return UtilChart.DataTable = UtilData and not UtilChart.UseInputChannels
```

### AttributeExplorer — declare both object and attribute rows

```yaml
InternalClassType: AttributeExplorer
Name: StationResultsExplorer
Coordinate3D: [55,-2,0]
Origin: 02b2ba03-d59f-4caa-9455-89b4857b6095
UUID: <fresh-guid>
$SequenceNumber: 22
$Objects:
- ["MS1"]
- ["AS1"]
$Attributes:
- ["statWorkingPortion","Working share"]
- ["statWaitingPortion","Waiting share"]
- ["statBlockingPortion","Blocked share"]
- ["statNumOut","Processed units"]
$ColumnWidths: [1,18]
```

An AttributeExplorer with empty `$Objects:`/`$Attributes:` is only a shell. Verify a
configured explorer in headless mode by opening it and returning a value from the same
probe: `StationResultsExplorer.openDialog; return true`.

### Display — bind a live scalar with the minimal delta

```yaml
InternalClassType: Display
Active: true
Comment: "Finished products:"
Coordinate3D: [60,-2,0]
Name: TotalOutputDisplay
Origin: 8a1d998d-74ae-4625-8646-d6c865b0020c
Path: "Drain.statDeleted"
Transparent: true
UUID: <fresh-guid>
$SequenceNumber: 23
```

Prefer this minimal delta for a seed-derived Display and COM-load before adding
presentation-only fields. Assert `TotalOutputDisplay.Path = "Drain.statDeleted"` so a
visible Display cannot regress to an unbound placeholder.

### EventController — the run clock (already in the skeleton frame)
The empty skeleton ships one (`Models/Model/EventController.yaml`). Drive a run via
COM: `EventController.Realtime := false; .End := str_to_time("24:00:00")` then
`StartSimulation(".Models.Model.EventController")` and poll `IsSimulationRunning()`.

## Wiring (the connection graph)

A link A→B is encoded in **two places**, and Plant auto-creates the connector arc:

1. In `A.$Successors`, an entry:
   ```yaml
   -
    $Succ: <B.UUID>
    Origin: 612f95de-cd47-416c-8822-5587b5c7cf26   # the Connector class UUID
    UUID: <fresh-connector-UUID>
    $SequenceNumber: <unique>
   ```
2. In `B.$Predecessors`, that **same connector UUID**:
   ```yaml
   $Predecessors:
   - <fresh-connector-UUID>
   ```

Multiple inputs (an AssemblyStation) ⇒ multiple connector UUIDs under
`$Predecessors`. Multiple outputs (a Station that scraps) ⇒ multiple `$Successors`
entries — and then an `ExitCtrl` must `@.move(...)` every MU down one path or the
other.
