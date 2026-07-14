"""Learn Assembly1's real parameters over COM (no YAML copy) to inform a faithful
from-scratch analog: processing times, parallelism, conveyor geometry, MU, workers.
"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "plant-sim-skill", "python"))
from psim import PlantSim  # noqa: E402

MODEL = r"D:\Plant Simulation Skill\models\Small Parts Production.psfm\$.spp"
F = ".Models.Assembly1"


def probe(ps, label, expr, kind="str"):
    try:
        if kind == "int":
            v = ps.int(expr)
        elif kind == "real":
            v = ps.real(expr)
        elif kind == "bool":
            v = ps.st(f"->boolean; return {expr}")
        else:
            v = ps.str(expr)
        print(f"{label:<26}: {v}")
    except Exception as e:
        print(f"{label:<26}: n/a ({str(e)[:60]})")


def main():
    with PlantSim() as ps:
        ps.load(MODEL)
        probe(ps, "Source.Interval", f"{F}.Source.Interval")
        probe(ps, "Source.MU (name)", f"{F}.Source.Mu.Name")
        probe(ps, "Source.DeliveryTable?", f"existsObject(\"{F}.Source.DeliveryTable\")", "bool")
        for s in ["MS1", "MS2", "MS3", "MS4", "MS5", "AS1", "AS2", "AS3", "AS4", "AS5"]:
            probe(ps, f"{s}.ProcTime", f"{F}.{s}.ProcTime")
        probe(ps, "ParallelProc.ProcTime", f"{F}.ParallelProc.ProcTime")
        probe(ps, "ParallelProc.XDim", f"{F}.ParallelProc.XDim", "int")
        probe(ps, "ParallelProc.YDim", f"{F}.ParallelProc.YDim", "int")
        probe(ps, "F0.Length", f"{F}.F0.Length", "real")
        probe(ps, "F0.Speed", f"{F}.F0.Speed", "real")
        probe(ps, "WorkerPool NumChildren", f"{F}.WorkerPool.NumMU", "int")
        probe(ps, "Workers in pool", f"{F}.WorkerPool.statNumberOfWorkers", "int")
        probe(ps, "MS1 ShiftCalendar", f"{F}.MS1.ShiftcalendarObject")
        # shift calendar times
        probe(ps, "ShiftCalendar exists", f"existsObject(\"{F}.ShiftCalendar\")", "bool")


if __name__ == "__main__":
    main()
