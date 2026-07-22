# Freeze an Engineering Model Contract Before Authoring

Convert the user's description and any source artifacts into a machine-readable
contract before creating or editing business objects. The contract is the boundary
between understanding the system and implementing it; it prevents a plausible model
from silently representing the wrong operating mechanism.

Use [../templates/model-contract.example.json](../templates/model-contract.example.json)
as the starting point and
[../templates/model-contract.schema.json](../templates/model-contract.schema.json) as
the interchange schema. Validate it with:

```powershell
python python/validate_model_contract.py templates/model-contract.example.json --require-ready
```

Pass `--json` when another script will consume the result. If Python is not on `PATH`,
use an available Python 3 executable explicitly. The validator uses only the standard
library.

## Required workflow

1. Record facts from user requirements, drawings, tables, and existing-model analysis.
2. Separate products, components, carriers, transporters, and workers under `entities`.
3. List business objects and give each a stable contract `id`; do not assign `.psfm`
   UUIDs yet.
4. Describe every entity route. Mark recirculating carrier routes as `cycle` with
   `closed: true`; do not flatten them into a product route.
5. Record non-connector transfers such as load, unload, assembly, dismantle, and
   explicit `move(...)` handoffs. Bind every transfer to its intended control.
6. Record Workers and AGVs as functional resources, including which stations or Tracks
   they serve and which control creates a Transporter.
7. Define the calendar and output requirements before writing monitoring Methods.
8. Convert each important claim into a static, functional, or simulation acceptance
   probe with an expected result.
9. Put inferred values in `assumptions` and unresolved decisions in `open_questions`.
10. Run the validator with `--require-ready`. Do not author the model until it passes.

## Decisions that must not be guessed

Stop and obtain evidence when any of these would change the operating mechanism:

- whether an MU is a product, Container/carrier, or self-moving Transporter;
- finite carrier/fixture/AGV population and capacity;
- load/unload points and whether the product moves inside a carrier;
- route closure, branch rules, rework, scrap, and return behavior;
- exact-layout versus conceptual-layout requirement;
- processing, setup, failure, repair, and transport-time definitions;
- resource services and dispatch rules;
- shift times, breaks, workdays, warm-up, run length, and replications;
- KPI formula, denominator, sampling interval, and desired chart/table output.

Safe cosmetic choices may remain assumptions. An assumption must be explicit and must
not contradict an observed model fact.

## Output contract

Treat output objects as model functionality, not decoration. For a production model,
normally require at least:

- hourly and daily output tables;
- station working, waiting, blocked, and failed portions;
- a bottleneck result with a declared comparison rule;
- Charts whose `source_table` and `series` resolve to real contract tables/columns;
- end-of-run assertions that tables contain rows and Charts are bound.

Use `scheduled_time_only: true` when a utilization measure is normalized to working
time instead of total elapsed simulation time. Record that denominator explicitly in
the metric's source/aggregation text.

## Acceptance mapping

Each contract check must become an executable gate during implementation:

| Contract section | Implementation gate |
|---|---|
| `acceptance.static` | `validate_psfm.ps1`, layout comparison, UUID/origin checks |
| `acceptance.functional` | typed `ExecuteSimTalk` probes with non-void assertions |
| `acceptance.simulation` | `run_sim.ps1` or a dedicated COM regression |

Do not claim that a requirement is satisfied from object existence alone. A Track
requires a runtime Transporter assertion; a Worker configuration requires a
counterfactual or production dependency; a Chart requires a bound non-empty DataTable;
and a carrier loop requires fixed carrier population plus advancing load, unload, and
return counters.

## Existing-model input

When rebuilding or changing an existing `.psfm`, first run `analyze_model.py` and turn
its report into contract facts. Confirm inherited method bodies, explicit `move(...)`
dependencies, resource relationships, and runtime-only values before freezing the
contract. Keep source observations separate from target implementation decisions.

For independent reconstruction, freeze this contract before generating target YAML,
then use `verify_no_copy.ps1` and `verify_no_source_code.ps1` as additional gates.
