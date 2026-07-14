# Small Parts full-layout reconstruction specification

This specification is frozen from static inheritance analysis of
`models/Small Parts Production.psfm`, frame `.Models.Assembly1`. The source is not
loaded over COM. The target is independently authored from the empty seed.

## Core frame coordinate contract

The target frame uses `AxesOrigin: [300,300]`, matching the source frame. Every one of
the selected 42 production, Track, resource, and workplace objects must retain its
resolved position without a translation:

```text
target Coordinate3D = source Coordinate3D
```

The core set includes the complete product/carrier flow, both Tracks, Broker,
WorkerPool, five Workplaces, and ShiftCalendar. The source's 16 blank Comments were
intentionally deleted. Its two unbound Charts were replaced by functional hourly-output
and station-utilization Charts, and a daily-output Chart was added. KPI Tables, Methods,
and Variables are excluded from the same-name source comparison.

The machine-checkable contract is:

```powershell
py plant-sim-skill/python/compare_layout.py `
  "models/Small Parts Production.psfm" `
  "models/SmallPartsCarrierLoopSkillTest.psfm" `
  --source-frame .Models.Assembly1 --target-frame .Models.Model `
  --objects Source,ParallelProc,LoadStation,Source_Paletts,F0,F1,F2,F3,F4,F5,F6,F7,F8,F9,F10,F11,MS1,AS1,AS2,MS2,MS3,MS4,AS3,AS4,MS5,AS5,CrossTransferToTest,CrossTransferFromTest,Line1,Unload,Line2,TransferStation,Buffer,Drain,Broker,WorkerPool,Workplace_1,Workplace_2,Workplace_3,Workplace_4,Workplace_5,ShiftCalendar
```

It must report one matched frame `AxesOrigin`, 42 matched types, 42 matched positions,
16 matched curved paths, and 16 matched path lengths.

## Carrier route

```text
F0 -> MS1 -> F1 -> AS1 -> F2 -> AS2 -> F3 -> MS2 -> F4 -> MS3
   -> F5 -> F6 -> MS4 -> AS3 -> AS4 -> F7

F7 -> F8 -> AS5 -> F11 -> F0
  \-> CrossTransferToTest -> F9 -> MS5 -> F10
       -> CrossTransferFromTest -> AS5
```

`Source_Paletts` is finite and creates Container carriers. A separate product flow
stages parts at the loop entrance. Each part is loaded into an empty carrier, remains
inside through the main workstations and optional test detour, then unloads before the
carrier returns to `F0`.

## Conveyor and Track geometry

| Object | Length | Resolved `$CurveSegments` |
|---|---:|---|
| F0 | 11.141592653589793 | `0; [-90,5,0]; [0,90,2,0]; [0,3,0]` |
| F1 | 3 | `0; [0,3,0]` |
| F2 | 3 | `0; [0,3,0]` |
| F3 | 3 | `0; [0,3,0]` |
| F4 | 9.1915926535897938 | `0; [0,2.0500000000000003,0]; [0,90,2,0]; [0,4,0]` |
| F5 | 7.1415926535897931 | `0; [90,4,0]; [0,90,2,0]` |
| F6 | 2 | `0; [180,2,0]` |
| F7 | 2 | `0; [180,2,0]` |
| F8 | 10 | `0; [180,10,0]` |
| F9 | 4.5 | `0; [180,4.5,0]` |
| F10 | 4.5 | `0; [180,4.5,0]` |
| F11 | 8.1415926535897931 | `0; [180,90,1.9999999999999998,0]; [0,5,0]` |
| Line1 | 2 | `0; [180,2,0]` |
| Line2 | 8 | `0; [-90,2,0]; [90,4,0]; [90,2,0]` |
| CrossTransferToTest | 4 | `0; [-90,4,0]` |
| CrossTransferFromTest | 4 | `0; [90,4,0]` |

## Dual Track/AGV mechanism

Static inheritance resolution finds `.MUs.Transporter.create(...)` in the class chain
of both CrossTransfer Track objects. The independent target must reproduce the
mechanism with newly written SimTalk 2.0 controls:

1. `CrossTransferToTest` parks near F7, receives a carrier selected for test, travels
   to F9, unloads, reverses, and parks again.
2. `CrossTransferFromTest` parks near F10, receives the tested carrier, travels to AS5,
   waits if AS5 is occupied, unloads, reverses, and parks again.

COM regression must prove both Tracks contain one runtime `Vehicle` (Transporter), both
trip counters advance, loaded-carrier station counts advance, parts reach Drain, and
empty-carrier returns exceed the initial finite carrier count.
