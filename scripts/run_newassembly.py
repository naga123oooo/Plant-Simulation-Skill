"""Run the from-scratch NewAssembly closed-loop pallet line for 1 simulated day.

NewAssembly is a closed-loop, worker-served pallet line built entirely from scratch
(no copy from the Siemens demo): pallets recirculate a conveyor loop (corners via
ObjectAngle), pick up a part at Load, are processed at worker-served MS1/MS2, and are
unloaded at Unload; counts are tracked by LoadCtrl/UnloadCtrl methods.
"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "plant-sim-skill", "python"))
from psim import PlantSim  # noqa: E402

MODEL = r"D:\Plant Simulation Skill\models\NewAssembly.psfm\$.spp"
F = ".Models.Model"


def main():
    with PlantSim() as ps:
        ps.load(MODEL)
        print("[load] OK  nodes =", ps.int(f"{F}.NumNodes"))
        path = ps.st(
            "->string; var o:object := " + F + ".PalletSource; var s:string := o.Name; "
            "var n:integer := 0; while o.NumSucc >= 1 and n < 14; o := o.succ(1); "
            's := to_str(s, ">", o.Name); n += 1; end; return s'
        )
        print("[loop topology]", path)
        ended = ps.simulate(F, "24:00:00")
        print("ended          :", ended)
        print("simtime        :", ps.str(f"{F}.EventController.SimTime"))
        print("-" * 40)
        print("Pallets on loop:", ps.int(f"{F}.PalletSource.StatNumOut"))
        print("LoadedCount    :", ps.int(f"{F}.LoadedCount"))
        print("FinishedCount  :", ps.int(f"{F}.FinishedCount"), "/ day")
        print("MS1 util       :", round(ps.real(f"{F}.MS1.StatWorkingPortion") * 100, 1), "%")
        print("MS2 util       :", round(ps.real(f"{F}.MS2.StatWorkingPortion") * 100, 1), "%")


if __name__ == "__main__":
    main()
