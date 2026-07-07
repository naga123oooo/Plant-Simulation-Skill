# SimTalk 2.0 — Built-in Functions & Global Objects

## Global Objects

| Object | Description |
|--------|-------------|
| `EventController` | Controls simulation time, start/stop/step |
| `SimTime` | Current simulation clock value (type: `time`) |
| `Randomizer` | Random number generation |
| `Statistics` | Global statistics collector |

## Math Functions

| Function | Returns | Notes |
|----------|---------|-------|
| `abs(x)` | same as x | Absolute value |
| `sqrt(x)` | real | Square root |
| `max(a,b)` | same as inputs | Maximum |
| `min(a,b)` | same as inputs | Minimum |
| `round(x)` | integer | Round to nearest |
| `trunc(x)` | integer | Truncate toward zero |
| `mod(a,b)` | integer | Modulo |

## String Functions

| Function | Returns | Notes |
|----------|---------|-------|
| `length(s)` | integer | String length |
| `substring(s,i,n)` | string | n chars starting at i (1-based) |
| `upperCase(s)` | string | |
| `lowerCase(s)` | string | |
| `string(x)` | string | Convert any type to string |
| `integer(s)` | integer | Parse string to integer |
| `real(s)` | real | Parse string to real |

## Time Functions

| Function | Returns | Notes |
|----------|---------|-------|
| `SimTime` | time | Current clock |
| `time(h,m,s)` | time | Construct duration |
| `hours(t)` | real | Extract hours component |
| `minutes(t)` | real | Extract minutes component |
| `seconds(t)` | real | Extract seconds component |

## Random Distributions

```simtalk
-- Uniform distribution
var x: real := Randomizer->uniform(minVal, maxVal, streamNo);

-- Normal distribution
var x: real := Randomizer->normal(mean, stddev, streamNo);

-- Exponential distribution
var x: real := Randomizer->exponential(mean, streamNo);

-- Triangular distribution
var x: real := Randomizer->triangular(min, mode, max, streamNo);
```

## EventController Methods

```simtalk
EventController->startSimulation;
EventController->stopSimulation;
EventController->resetSimulation;
EventController->setStopTime(8h);
```

## Logging

```simtalk
@log("message");                   -- append to event log
@pause("message");                 -- pause simulation with popup
```
