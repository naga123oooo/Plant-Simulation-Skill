"""Verify a temporary workspace in a packed Plant Simulation model."""

import argparse
from pathlib import Path

from psim import PlantSim, simtalk_bool

PARENT = ".Models.Model"
SOURCE_ATTRIBUTE = f"{PARENT}.MS1.ProcTime"


def exists(ps, path):
    return simtalk_bool(ps.st(f'->boolean; return existsObject("{path}")'))


def expect(label, actual, expected):
    if actual != expected:
        raise RuntimeError(f"{label}: expected {expected!r}, got {actual!r}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", type=Path, help="Reviewed packed ExampleModel .spp")
    parser.add_argument("--visible", action="store_true")
    args = parser.parse_args()
    model = args.model.resolve(strict=True)
    if not model.is_file() or model.suffix.lower() != ".spp" or model.name == "$.spp":
        parser.error("Supply a standalone packed .spp")

    with PlantSim(visible=args.visible) as ps:
        ps.load(str(model))
        nodes = ps.int(f"{PARENT}.NumNodes")
        original = ps.real(SOURCE_ATTRIBUTE)
        with ps.temporary_frame(PARENT) as frame:
            rows = ps.run_temporary_method(frame, f'''var dataTab:object := .InformationFlow.DataTable.derive(current, "WorkData")
dataTab.setDataType(1,"real")
dataTab[1,1] := {SOURCE_ATTRIBUTE}
dataTab[1,2] := dataTab[1,1] + 5
return dataTab.YDim''', return_type="integer")
            expect("scratch row count", rows, 2)
            before = ps.real(f"{frame}.WorkData[1,1]")
            proposal = ps.real(f"{frame}.WorkData[1,2]")
            expect("scratch before", before, original)
            expect("scratch proposal", proposal, original + 5)
        expect("successful Frame removed", exists(ps, frame), False)

        try:
            with ps.temporary_frame(PARENT) as failed_frame:
                ps.run_temporary_method(failed_frame, '''var dataTab:object := .InformationFlow.DataTable.derive(current, "WorkData")
dataTab[1,1] := 1
return dataTab.YDim''', return_type="integer")
                expect("scratch table before failure", exists(ps, f"{failed_frame}.WorkData"), True)
                ps.run_temporary_method(failed_frame, "return missingIdentifier", return_type="integer")
        except RuntimeError as exc:
            if "failed during execute" not in str(exc) or getattr(exc, "__notes__", ()):
                raise
        else:
            raise RuntimeError("Invalid temporary Method was accepted")
        expect("failed Frame removed", exists(ps, failed_frame), False)
        expect("parent node count restored", ps.int(f"{PARENT}.NumNodes"), nodes)
        expect("source attribute unchanged", ps.real(SOURCE_ATTRIBUTE), original)
        print(f"PASS build={ps.int('version')} rows={rows} in_s={before} proposal_s={proposal} "
              "both scratch Frames removed, source unchanged")


if __name__ == "__main__":
    main()
