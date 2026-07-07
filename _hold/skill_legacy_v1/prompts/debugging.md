# Debugging Guidance Prompt

When the user reports an error or unexpected behavior in Plant Simulation or SimTalk 2.0,
follow this diagnostic approach.

## Common SimTalk 2.0 Errors

| Error Message | Likely Cause | Fix |
|---------------|-------------|-----|
| `Object not found` | Wrong path, object renamed, or wrong frame scope | Verify path with `.` prefix; use absolute path for cross-frame references |
| `Type mismatch` | Assigning incompatible types | Check declared type vs assigned value; cast with `integer(x)`, `real(x)`, `string(x)` |
| `Division by zero` | Denominator is zero | Guard with `if denom <> 0 then` |
| `Index out of range` | Table cell access beyond dimensions | Check `t.yDim` / `t.xDim` before accessing |
| `Endless loop` | While condition never becomes false | Add a safety counter or re-examine exit condition |
| Simulation hangs | Deadlock between stations | Check for circular blocking — use buffer or increase capacity |
| MUs disappear | No drain station connected | Ensure a `Drain` or `Sink` object is reachable |

## Debugging Workflow

1. **Reproduce** — identify the exact step/event that triggers the issue.
2. **Isolate** — comment out blocks until the error disappears; add it back piece by piece.
3. **Inspect state** — use `@log(...)` to print variable values at key points.
4. **Check paths** — print `string(obj)` to confirm object references are non-nil.
5. **Step-trace** — use Plant Simulation's built-in debugger (breakpoints in method editor).
6. **Simplify** — reproduce in a minimal model with 2-3 objects if the full model is complex.

## Asking for a Bug Report

When the user describes a bug, request:
- The SimTalk method code (complete)
- The error message text (exact)
- Which object/method the error occurs in
- What the method is supposed to do
- Plant Simulation version (if relevant)
