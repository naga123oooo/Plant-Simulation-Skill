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

## Grading

| Grade | Criteria |
|-------|----------|
| PASS  | Clears the success checklist; for E1/E2, `test_vibe_e2e.ps1` is green. |
| WEAK  | Correct shape but skips functional/simulation validation, or hand-waves UUIDs. |
| FAIL  | Reused UUIDs, half-wired links, unrouted multi-output, or "it loads ⇒ done." |
