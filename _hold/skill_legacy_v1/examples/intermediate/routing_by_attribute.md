# Example: Route MUs by Custom Attribute

**Level:** Intermediate
**Concept:** MU user-defined attributes, Connector exit-port strategy, `negExp`/`uniform`

## Setup

1. Add a user-defined attribute `partType` (string) to your MU (Entity) class.
2. Set it in the Source `OnCreate` (exit) control.
3. Use the routing method as the Connector's exit-port strategy.

## Source — entrance/exit control

```simtalk
param mu: object
if z_uniform(1, 0.0, 1.0) < 0.6      -- z_uniform([stream,] lower, upper)
    mu.partType := "A"
else
    mu.partType := "B"
end
```

## Connector — exit-port strategy

```simtalk
param mu: object
-> integer
if mu.partType = "A"
    return 1        -- port 1 -> Line A
else
    return 2        -- port 2 -> Line B
end
```

> `z_uniform` and the `z_`-prefixed distributions are verified built-ins. Attribute access
> style and the control's parameter signature are version-dependent — confirm in the
> SimTalk Reference (ch. 12) if a call errors.
