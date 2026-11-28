"""Verify Python COM table, attribute, and callback operations on a temporary model."""

from pathlib import Path

from psim import PlantSim, simtalk_bool

FRAME = ".Models.Model"
TABLE = FRAME + ".ProbeData"
OTHER = FRAME + ".ProbeOther"
STATION = FRAME + ".ProbeStation"
DRAIN = FRAME + ".ProbeDrain"


def expect(label, actual, expected):
    if actual != expected:
        raise RuntimeError(f"{label}: expected {expected!r}, got {actual!r}")


def main():
    seed = Path(__file__).resolve().parents[1] / "templates" / "empty.psfm" / "$.spp"
    with PlantSim(trust_model=True) as ps:
        ps.load(str(seed.resolve(strict=True)))
        setup = f'''->integer
var dataTab:object := .InformationFlow.DataTable.derive({FRAME}, "ProbeData")
var secondTab:object := .InformationFlow.DataTable.derive({FRAME}, "ProbeOther")
var feedObj:object := .MaterialFlow.Source.derive({FRAME}, "ProbeFeed")
var stationObj:object := .MaterialFlow.Station.derive({FRAME}, "ProbeStation")
var drainObj:object := .MaterialFlow.Drain.derive({FRAME}, "ProbeDrain")
dataTab.ColumnIndex := true
dataTab.RowIndex := true
dataTab.setDataType(1,"string")
dataTab.setDataType(2,"integer")
dataTab[1,0] := "Part"
dataTab[2,0] := "Qty"
dataTab[0,1] := "rowA"
dataTab[1,1] := "A"
dataTab[2,1] := 7
dataTab[0,2] := "rowB"
dataTab[1,2] := "B"
dataTab[2,2] := 9
secondTab.setDataType(1,"string")
secondTab[1,1] := "OTHER"
feedObj.Interval := 5
stationObj.createAttr("BatchLimit","integer")
stationObj.setAttribute("BatchLimit",12)
stationObj.createAttr("Adjust","method")
stationObj.createAttr("ExitCount","integer")
stationObj.createAttr("OnLeave","method")
.MaterialFlow.Connector.connect(feedObj,stationObj)
.MaterialFlow.Connector.connect(stationObj,drainObj)
return 1'''
        expect("fixture setup", ps.st(setup), 1)
        remote = ps.rc
        expect("initial cell", remote.GetValue(f"{TABLE}[2,1]"), 7)
        remote.SetValue(f"{TABLE}[2,1]", 13)
        expect("cell write", ps.int(f"{TABLE}[2,1]"), 13)
        remote.SetTable(TABLE)
        expect("row label", remote.GetTableCell(0, 1), "rowA")
        expect("column label", remote.GetTableCell(2, 0), "Qty")
        expect("typed table cell", remote.GetTableCell(2, 1), 13)
        expect("unfilled table cell", remote.GetTableCell(2, 3), None)
        remote.SetTable(OTHER)
        expect("second table", remote.GetTableCell(1, 1), "OTHER")

        # The test strings A and B contain no tab or newline.
        nodes = ps.int(f"{FRAME}.NumNodes")
        batch = ps.run_temporary_method(FRAME, f'''var payload:string := ""
for var rowNo := 1 to {TABLE}.YDim
    payload := to_str(payload, {TABLE}[1,rowNo], strChr(9), {TABLE}[2,rowNo], strChr(10))
next
return payload''')
        expect("batched rows", batch, "A\t13\nB\t9\n")
        expect("method removed after batch", ps.int(f"{FRAME}.NumNodes"), nodes)
        changed = ps.run_temporary_method(FRAME, f'''var changedRows:integer := 0
for var rowNo := 1 to {TABLE}.YDim
    {TABLE}[2,rowNo] := {TABLE}[2,rowNo] + 2
    changedRows += 1
next
return changedRows''', return_type="integer")
        expect("updated row count", changed, 2)
        expect("first row readback", remote.GetValue(f"{TABLE}[2,1]"), 15)
        expect("second row readback", remote.GetValue(f"{TABLE}[2,2]"), 11)
        expect("valid zero", ps.run_temporary_method(FRAME, "return 0", return_type="integer"), 0)
        expect("valid false", ps.run_temporary_method(FRAME, "return false", return_type="boolean"), False)
        try:
            ps.run_temporary_method(FRAME, "return missingIdentifier", return_type="integer")
        except RuntimeError as exc:
            if "failed during execute" not in str(exc) or getattr(exc, "__notes__", ()):
                raise
        else:
            raise RuntimeError("A broken Method was accepted")
        expect("method removed after error", ps.int(f"{FRAME}.NumNodes"), nodes)

        builtins = ps.st(f'''->string
var metaTable:table
{STATION}.putAttributeNamesIntoTable(metaTable,true,false)
for var rowNo := 1 to metaTable.YDim
    if metaTable[1,rowNo] = "ProcTime"
        return to_str(metaTable[2,rowNo])
    end
next
return "missing"''')
        expect("built-in attribute type", builtins, "time")
        attributes = ps.st(f'''->string
var payload:string := ""
for var attrNo := 1 to {STATION}.NumAttr
    payload := to_str(payload, {STATION}.getAttrName(attrNo), ":",
        {STATION}.getAttrType(attrNo), strChr(10))
next
return payload''')
        if not isinstance(attributes, str) or not {"BatchLimit:integer", "Adjust:method"}.issubset(
            attributes.splitlines()
        ):
            raise RuntimeError(f"Custom attribute metadata mismatch: {attributes!r}")

        remote.SetValue(f"{STATION}.ProcTime", 17)
        expect("duration readback", simtalk_bool(ps.st(f"->boolean; return {STATION}.ProcTime = 17")), True)
        expect("custom attribute before", remote.GetValue(f"{STATION}.BatchLimit"), 12)
        remote.SetValue(f"{STATION}.BatchLimit", 21)
        expect("custom attribute after", ps.int(f'{STATION}.getAttribute("BatchLimit")'), 21)

        program = "param amount:integer -> integer\nreturn amount + 5"
        remote.SetValue(f"{STATION}.&Adjust.Program", program)
        expect("custom method source", ps.st(f"->string; return {STATION}.&Adjust.Program"), program)
        expect("custom method return", ps.int(f"{STATION}.Adjust(37)"), 42)
        # A control callback uses the absolute owner path and @ for the exiting MU.
        remote.SetValue(f"{STATION}.&OnLeave.Program", f"{STATION}.ExitCount += 1\n@.move({DRAIN})")
        expect("control binding", ps.st(
            f'->string; {STATION}.ExitCtrl := "self.OnLeave"; '
            f'return to_str({STATION}.getAttribute("ExitCtrl"))'
        ), "self.OnLeave")
        expect("simulation horizon", ps.simulate(FRAME, "0:02:00", max_wait_s=30), True)
        hits = ps.int(f"{STATION}.ExitCount")
        finished = ps.int(f"{DRAIN}.StatNumIn")
        if hits <= 0 or hits != finished:
            raise RuntimeError(f"Expected positive callback and drain counts to match: {hits}, {finished}")
        print(f"PASS build={ps.int('version')} rows={batch.splitlines()!r} changed_rows={changed} "
              f"ProcTime=17 BatchLimit=21 Adjust(37)=42 callbacks={hits} finished={finished}")


if __name__ == "__main__":
    main()
