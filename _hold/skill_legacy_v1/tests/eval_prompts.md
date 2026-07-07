# Skill Evaluation Prompts

Use these prompts to validate that the skill responds correctly.

---

## Test 1 — Basic syntax generation

**Prompt:**
> Write a SimTalk 2.0 method that reads a real value from column 2, row 3 of a TableFile
> named "Config" and logs it.

**Expected:** Complete method with correct `var` declaration, `.Config.cell(2,3)`,
`real()` cast, and `@log()` call. No SimTalk 1.0 syntax.

---

## Test 2 — Debugging assistance

**Prompt:**
> I get "Object not found" when running this method:
> ```
> var proc: object := SingleProc1;
> proc->reset;
> ```
> What's wrong?

**Expected:** Identifies missing `.` prefix (should be `.SingleProc1`) and explains
path resolution rules.

---

## Test 3 — Model design guidance

**Prompt:**
> I need to model a paint shop with 3 booths in parallel, a drying oven after them,
> and workers who transport parts between stations. What objects should I use?

**Expected:** Recommends `ParallelProc` (3 booths), `SingleProc` (oven), `Worker` or
`WorkerPool`, and `Conveyor` or manual transport logic. Asks clarifying questions about
throughput and shift pattern.

---

## Test 4 — Experiment automation

**Prompt:**
> How do I run 10 replications of my model and collect average throughput automatically?

**Expected:** Explains ExperimentManager replication setting, end-of-run collection
method, and result aggregation in a TableFile.

---

## Test 5 — Random distributions

**Prompt:**
> What's the correct SimTalk 2.0 syntax to draw from an exponential distribution
> with a mean of 5 minutes?

**Expected:** `Randomizer->exponential(5m, streamNo)` with explanation of the stream
parameter.
