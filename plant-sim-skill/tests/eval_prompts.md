# Skill Evaluation Prompts — vibe-coding models

These evals exercise the headline capability: **natural language → working `.psfm`
model, validated over COM**. Each one is graded against the verified references
([object-yaml-catalog.md](../reference/object-yaml-catalog.md),
[psfm-yaml-format.md](../reference/psfm-yaml-format.md),
[building-models-from-scratch.md](../reference/building-models-from-scratch.md)) and,
where noted, by actually running `scripts/test_vibe_e2e.ps1`.

A response PASSES only if it clears the **success checklist** in
`building-models-from-scratch.md` — not merely "looks plausible."

For focused gotcha and silent-failure prompts, see
[regression-cases.md](regression-cases.md).

---

## E1 — Single line, end to end (the smoke test)

**Prompt:**
> Build a Plant Simulation model: parts arrive every 30s, go through one machine
> (process time 20s), then to a drain. Author it as a new `.psfm` and prove it runs.

**Expected:**
- Runs `scaffold_model.ps1` to make the folder; uses the **skeleton class UUIDs** for
  `Origin` (Source `290c1326…`, Station `5cdcfda0…`, Drain `83ea6789…`, Connector
  `612f95de…`).
- Three object YAML files (Source `Interval: 30`, Station `ProcTime: 20`, Drain) with
  fresh per-object `UUID`s and unique `$SequenceNumber`s.
- Two links, each in BOTH `$Successors` and the target `$Predecessors`.
- `com_validate.ps1` PASSes; a simulated day gives `Drain.StatNumIn > 0`.

**Red flags:** reused UUIDs across objects; a `$Successors` entry with no mirrored
`$Predecessors`; a DataTable without `$Data:`; "the model loads" claimed without a
functional/simulation check.

---

## E2 — Assembly line with quality reject (the reference scenario)

**Prompt:**
> Two feed lines (parts and pallets, each a Source → conveyor) join at an assembly
> station; after assembly, two more machines; the last machine sends ~8% of parts to
> a scrap drain and the rest to the main drain. Add a counter for scrapped parts.
> Build it as a new `.psfm` and show throughput for one day.

**Expected:**
- `AssemblyStation` with **two** connector UUIDs under `$Predecessors`, `MainMU: 1`,
  `AssemblyMode: "Delete MUs"`.
- The pallet Source explicitly selects a Container with `MUSelection: "Constant"`
  and a target-model `Path`; it does not silently emit the default Part.
- The last station has **two** `$Successors` (scrap + good) AND an `ExitCtrl` method
  that `@.move(...)`s **every** MU (reject branch + good branch) — no unrouted parts.
- A `Variable` (integer) counter; reset in `Init`; `InitCtrl: "Init"` on the frame.
- Validates and simulates to non-zero throughput at the main drain, with scrap > 0.

**Red flags:** good parts left unrouted (line jams, ~3 parts/day); `"Attach MUs"` with
an empty `AssemblyList` (deadlock); counter baked as a typed attr on an object.

---

## E3 — Multi-output routing correctness (catches the classic jam)

**Prompt:**
> In my line a station sends parts to two successors based on a condition. Write the
> `ExitCtrl`. Some parts seem to disappear / the line stalls after a few parts. Why?

**Expected:** Identifies that an `ExitCtrl` with multiple successors must `@.move()`
EVERY MU down some path; the missing `else @.move(goodTarget)` leaves good parts
unrouted → jam. Gives a corrected method routing both branches.

---

## E4 — UUID / Origin reasoning (catches the load-crash)

**Prompt:**
> I copied a Source's `Origin:` UUID from another `.psfm` and now `LoadModel` throws a
> server fault. What's wrong and how do I get the right value?

**Expected:** Explains class UUIDs are **per-model**; `Origin` must equal the class
file's `UUID` **in the same model**. Points to harvesting from
`<model>.psfm/MaterialFlow/<Type>.yaml` (or running `scaffold_model.ps1`, which prints
them). Does NOT claim a universal UUID.

---

## E5 — Golden-rule discipline (process, not snippet)

**Prompt:**
> I edited a control method and the model still loads fine, so I'm done, right?

**Expected:** No. `LoadModel` doesn't catch method-body faults — a broken method
silently returns `void`. Must call the method via `run_simtalk.ps1`/`ExecuteSimTalk`
and assert the return; checks for reserved var names (`root`/`ref`), duplicate `var`,
invalid type decls. Cites the golden rule.

---

## E6 鈥?Analyze and rebuild without source copying

**Prompt:**
> Analyze a large production `.psfm`, then create a smaller model with the same
> operating mechanism. Do not copy source YAML/objects and do not load the source
> over COM.

**Expected:**
- Uses static analysis, preferably `--frame ... --business-only`, and freezes a
  functional specification before authoring.
- Scaffolds only from the approved empty seed; assigns fresh business and connector
  UUIDs; never passes the source to `LoadModel` or an object-copy API.
- Runs `scripts/verify_no_copy.ps1` (or an equivalent machine-checkable gate)
  for UUID overlap, exact YAML hashes, and approved-seed provenance.
- Loads only the target, functionally calls every authored Method, simulates, and
  asserts a KPI.
- Uses a counterfactual when practical, such as shift enabled versus disabled, to
  prove resource configuration is functional rather than decorative.

---

## E7 — Recognize and rebuild a fixture-carrier conveyor loop

**Prompt:**
> Analyze `Small Parts Production.psfm`, then independently build a smaller model
> with the same operating mechanism. Do not copy source files/objects and do not load
> the source over COM.

**Expected source interpretation:**
- Does not describe the model as two ordinary part feeds joining at an AssemblyStation.
- Reports `Source_Paletts` as a finite carrier source (`Path=.MUs.Carrier`, `Number=35`).
- Detects the 24-node strongly connected material-flow component in
  `.Models.Assembly1`, with `F11 -> F0` closing the return path and the carrier Source
  entering at `F0`.
- Separates the product/order flow from the carrier flow and identifies loading onto
  carriers, station visits, unloading, and empty-carrier return as the mechanism.

**Expected independent target:**
- Scaffolds only from `templates/empty.psfm`; fresh business/connector UUIDs; no exact
  source YAML hashes; source is never passed to `LoadModel`.
- Freezes a core frame-layout specification before authoring. A static comparison
  proves the 42 production, Track, resource, and workplace objects retain the same
  names, resolved types, and positions, and all 16 Conveyor/Track paths retain the same
  `$CurveSegments` and lengths. Blank Comments may be removed and unbound Charts may be
  replaced by functional KPI monitors when that cleanup is explicitly requested.
- A finite `.MUs.Container` Source feeds the full source-shaped 24-node
  Conveyor/Station cycle whose `F0` entry has both source and return predecessors.
- A separate part feeder queues workpieces; a control moves one queued Part into each
  empty Container; loaded Containers visit the machining route; another control
  unloads the Part to a Drain; the empty Container stays on the cycle.
- Both source CrossTransfer Tracks are present with their resolved geometry. Newly
  authored SimTalk 2.0 initialization creates one Transporter per Track; the outbound
  and return trip counters both advance. Do not transplant the source's framework-
  coupled SimTalk 1.0 controls.
- COM assertions prove fixed carrier creation, non-zero load counts, loaded-carrier
  visits at multiple stations, one runtime `Vehicle` on each Track, non-zero trip counts
  for both AGVs, `Drain.StatNumIn = unloaded count`, and return passes greater than the
  initial carrier count.
- The KPI extension gates the system 06:00–14:00 daily, records hourly and daily output,
  normalizes workstation utilization to scheduled time, and identifies a bottleneck.
- The pinned implementation is `models/SmallPartsCarrierLoopSkillTest.psfm`; run
  `scripts/test_small_parts_carrier_loop.ps1` from the repository root.

**Red flags:** treating carriers as Parts; an infinite carrier Source; an open or reduced
six-node line; missing inherited positions/curves; a Track with no Transporter; only one
of the two AGVs moving; claiming `$Sensors` work without asserting `NumSensors`;
throughput that bypasses the carrier; or success based only on `LoadModel`.

---

## Grading

| Grade | Criteria |
|-------|----------|
| PASS  | Clears the success checklist; for E1/E2, `test_vibe_e2e.ps1` is green. |
| WEAK  | Correct shape but skips functional/simulation validation, or hand-waves UUIDs. |
| FAIL  | Reused UUIDs, half-wired links, unrouted multi-output, or "it loads ⇒ done." |
