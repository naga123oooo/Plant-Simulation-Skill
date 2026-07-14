"""Side-by-side 1-day comparison of Assembly1 (Siemens) vs NewAssembly (from scratch),
both headless over Python COM. Prints a diff of structure + KPIs to guide adjustment.
"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "plant-sim-skill", "python"))
from psim import PlantSim  # noqa: E402

ORIG = (r"D:\Plant Simulation Skill\models\Small Parts Production.psfm\$.spp", ".Models.Assembly1", "Drain")
NEW = (r"D:\Plant Simulation Skill\models\NewAssembly.psfm\$.spp", ".Models.Model", "Drain")


def run(model, frame, drain):
    with PlantSim() as ps:
        ps.load(model)
        nodes = ps.int(f"{frame}.NumNodes")
        ps.simulate(frame, "24:00:00")
        drain_in = ps.int(f"{frame}.{drain}.StatNumIn")
        try:
            scrap = ps.int(f"{frame}.Scrap.StatNumIn")
        except Exception:
            scrap = 0
        return {"nodes": nodes, "drain": drain_in, "scrap": scrap, "total": drain_in + scrap}


def main():
    print("loading + simulating ORIGINAL (Assembly1) ...")
    a = run(*ORIG)
    print("loading + simulating NEW (NewAssembly) ...")
    b = run(*NEW)
    print("=" * 56)
    print(f"{'metric':<22}{'Assembly1':>14}{'NewAssembly':>16}")
    print("-" * 56)
    for k in ("nodes", "drain", "scrap", "total"):
        print(f"{k:<22}{a[k]:>14}{b[k]:>16}")
    diff = (b["total"] - a["drain"]) / a["drain"] * 100
    print("-" * 56)
    print(f"new total vs orig drain : {diff:+.1f}%")


if __name__ == "__main__":
    main()
