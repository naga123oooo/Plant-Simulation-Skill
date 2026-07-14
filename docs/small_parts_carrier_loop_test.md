# Small Parts full-layout carrier/AGV reconstruction test

This fixture tests whether the skill can statically understand the carrier system in
`Small Parts Production.psfm` and independently author a behaviorally working analog.
The source model is never passed to Plant Simulation `LoadModel`; only its `.psfm` YAML
and inheritance graph are read.

## Frozen source mechanism

Static analysis of `.Models.Assembly1` establishes:

- `Source_Paletts` is a finite carrier Source entering `F0`.
- The carrier route is a 24-node strongly connected component; `F11 -> F0` closes it.
- `F7` selects either `F8 -> AS5` or the test detour
  `CrossTransferToTest -> F9 -> MS5 -> F10 -> CrossTransferFromTest -> AS5`.
- Both CrossTransfer objects are Tracks. Their inherited initializer creates a
  `.MUs.Transporter`; the source therefore contains two cross-transfer AGVs.
- The product flow is separate. Parts load into empty carriers, stay inside through
  processing/test stations, unload, and the empty carrier returns to `F0`.

## Independent target

`models/SmallPartsCarrierLoopSkillTest.psfm` was scaffolded only from
`plant-sim-skill/templates/empty.psfm`. It has newly authored YAML, connectors, and
SimTalk 2.0 controls. It does not copy/load source objects or methods.

The target preserves the operational frame layout:

- 42 core production, Track, resource, and workplace objects exist under `.Models.Model`
  with the same names, `InternalClassType`, and resolved `Coordinate3D`;
- the target frame uses the same `AxesOrigin: [300,300]`;
- all 16 Conveyor/Track `$CurveSegments` and their resolved `Length` values match;
- the complete carrier route and both CrossTransfer Tracks are present;
- each Track creates and operates its own Transporter.

The 16 blank source Comments were removed. The two unbound source Charts were replaced
with real hourly-output and station-utilization monitors; a daily-output Chart, KPI
tables, and independent SimTalk 2.0 sampling controls were added outside the core layout
comparison. A ShiftCalendar gates the complete material-flow system daily from
06:00 through 14:00.

## Verification

Run from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test_small_parts_carrier_loop.ps1
```

The regression performs six gates:

1. static `.psfm` validation;
2. `compare_layout.py` resolution/comparison of one frame `AxesOrigin`, 42 core types,
   42 core positions, 16 path geometries, and 16 path lengths; `analyze_model.py` must also
   resolve `.MUs.Transporter` creation for both Tracks in both source and target;
3. `verify_no_copy.ps1` checks fresh UUIDs, zero source UUID overlap, zero exact source
   YAML hashes, and empty-seed provenance;
4. `verify_no_source_code.ps1` checks zero normalized method-body overlap, zero normalized
   six-line source windows, and rejects model-load/copy/source-reference APIs;
5. target-only `ExecuteSimTalk` calls assert non-void returns from all three KPI Methods;
6. a 48-hour target-only run asserts carrier/AGV behavior, 48 hourly rows, two daily rows,
   8 scheduled hours/day, zero output in off-shift hours, utilization rows, and a
   non-empty bottleneck name.

Plant Simulation 24.4 evidence from the pinned run:

| Assertion/evidence | Observed |
|---|---:|
| Core source objects matched | 42 / 42 |
| Curved Conveyor/Track paths matched | 16 / 16 |
| Hourly KPI rows after 48 h | 48 |
| Daily output rows | 2 |
| Day 1 / Day 2 output | 913 / 920 |
| Scheduled hours per day | 8 / 8 |
| First off-shift hour output (day 2) | 0 |
| Drain input after two days | 1833 |
| Current rank-1 bottleneck candidates | `MS1,MS2,MS3,MS4` |
| Rank-1 shift-normalized utilization | 25.56% |

The target has 123 fresh authored/connector UUIDs, zero source UUID overlap, zero exact
source YAML copies, zero normalized SimTalk body overlap, and zero six-line source-code
window overlap.

## Regressions this fixture prevents

- Misreading carriers as a second ordinary product stream.
- Replacing the source-shaped line with a six-node rectangular loop.
- Ignoring inherited `Coordinate3D` or `$CurveSegments`.
- Omitting either Track Transporter because connector topology alone looked complete.
- Treating `LoadModel OK` as proof that SimTalk controls execute.
- Copying the source's framework-coupled SimTalk 1.0 controls into a new model.
