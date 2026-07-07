# Example: Hello SimTalk 2.0 — Variables, Types, Printing

**Level:** Basic
**Concept:** `var` declaration, type inference, `print`

```simtalk
var count := 5                     -- inferred integer
var rate: real := 1.5
var label: string := "Cycle time"
var t: time := count * rate        -- seconds

print label, " = ", t
```

**Notes (SimTalk 2.0):** no trailing semicolons, no `is do end` wrapper, one statement
per line. `print` takes comma-separated arguments.
