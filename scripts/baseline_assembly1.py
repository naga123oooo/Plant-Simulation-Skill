"""Baseline the Small Parts Production 'Assembly1' frame over 1 simulated day, via
Python COM. Prints throughput + key KPIs to compare against the from-scratch analog.
Run:  py scripts\\baseline_assembly1.py
"""
import sys, os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "plant-sim-skill", "python"))
from psim import PlantSim  # noqa: E402

MODEL = r"D:\Plant Simulation Skill\models\Small Parts Production.psfm\$.spp"
FRAME = ".Models.Assembly1"


def main() -> int:
    with PlantSim() as ps:
        ps.load(MODEL)
        print("[load] OK")
        print(f"nodes        : {ps.int(f'{FRAME}.NumNodes')}")
        print(f"drain exists : {ps.st(f'->boolean; return existsObject(\"{FRAME}.Drain\")')}")
        print(f"end (preset) : {ps.str(f'{FRAME}.EventController.End')}")

        ended = ps.simulate(FRAME, "24:00:00")
        print(f"ended        : {ended}")
        print(f"simtime      : {ps.str(f'{FRAME}.EventController.SimTime')}")

        thru = ps.int(f"{FRAME}.Drain.StatNumIn")
        print("-" * 40)
        print(f"THROUGHPUT   : {FRAME}.Drain.StatNumIn = {thru} parts/day")
        # a couple more if present
        for name, expr in [
            ("source out", f"{FRAME}.Source.StatNumOut"),
            ("pallets out", f"{FRAME}.Source_Paletts.StatNumOut"),
        ]:
            try:
                print(f"{name:<12} : {ps.int(expr)}")
            except Exception as e:
                print(f"{name:<12} : n/a ({e})")
        return 0 if (ended and thru > 0) else 1


if __name__ == "__main__":
    raise SystemExit(main())
