# Example: Loop Through a TableFile

**Level:** Basic
**Concept:** `for … next`, TableFile cell access, type conversion

**Setup:** A `TableFile` named `InputData`:
- Column 1: Part name (string)
- Column 2: Quantity (integer)

```simtalk
var t: object := .InputData
var partName: string
var qty: integer

for var i := 1 to t.yDim
    partName := t.cell(1, i)
    qty      := t.cell(2, i)        -- integer column needs no conversion
    print "Part: ", partName, "  Qty: ", qty
next
```

`t.yDim` = number of rows; `t.cell(column, row)` is column-first. If a column actually
holds strings you need parsed to numbers, use `str_to_num(...)` (there is no `to_int`).
