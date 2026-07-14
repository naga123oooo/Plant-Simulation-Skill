"""Drive Siemens Tecnomatix Plant Simulation headless over COM, from Python.

A thin, dependency-light wrapper over the RemoteControl COM automation interface
(the same one the PowerShell harness uses) for the edit -> validate -> simulate loop.
Requires Windows, Plant Simulation installed, and `pywin32` (`py -m pip install pywin32`).

The golden rule still applies: LoadModel does NOT catch SimTalk method-body errors, so
always functionally test a method with `st(...)` and assert the return.

As a library:
    from psim import PlantSim
    with PlantSim(trust_model=True) as ps:  # only for reviewed/local model code
        ps.load(r"D:\\models\\MyLine.psfm\\$.spp")
        print(ps.st("->integer; return version"))
        ps.simulate(".Models.Model", "24:00:00")
        print(ps.int(".Models.Model.Drain.StatNumIn"))

As a CLI:
    py psim.py version
    py psim.py validate "<model>\\$.spp"
    py psim.py --trust-model run "<model>\\$.spp" "->integer; return version"
    py psim.py --trust-model sim "<model>\\$.spp" --frame .Models.Model --end 24:00:00 --drain Drain
"""

from __future__ import annotations

import argparse
import sys
import time

try:
    import win32com.client as win32
    import pythoncom
except ImportError:  # pragma: no cover - environment guard
    sys.stderr.write("pywin32 not installed. Run: py -m pip install pywin32\n")
    raise

DEFAULT_PROGID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"


class PlantSim:
    """A headless Plant Simulation COM session."""

    def __init__(
        self,
        progid: str = DEFAULT_PROGID,
        visible: bool = False,
        trust_model: bool = False,
    ):
        self.rc = win32.Dispatch(progid)
        # Suppress every interactive/graphical path so a load can't block.
        self.rc.SetNoMessageBox(True)
        self.rc.SetVisible(visible)
        self.rc.SetSuppressStartOf3D(True)
        self.rc.SetSuppressOpenGL(True)
        if trust_model:
            try:
                self.rc.SetTrustModels(True)
            except Exception:
                pass

    # --- lifecycle -------------------------------------------------------
    def load(self, model_spp: str) -> None:
        """Open a model. `model_spp` is the `$.spp` sentinel inside the .psfm folder."""
        self.rc.LoadModel(model_spp)

    def close(self) -> None:
        for fn in ("CloseModel", "Quit"):
            try:
                getattr(self.rc, fn)()
            except Exception:
                pass
        self.rc = None

    def __enter__(self) -> "PlantSim":
        return self

    def __exit__(self, *exc) -> None:
        self.close()

    # --- SimTalk ---------------------------------------------------------
    def st(self, code: str):
        """Execute SimTalk and return its value. Value-returning code needs a
        declared return type, e.g. '->integer; return ...'."""
        return self.rc.ExecuteSimTalk(code)

    def int(self, path_expr: str) -> int:
        return int(self.st(f"->integer; return {path_expr}"))

    def real(self, path_expr: str) -> float:
        return float(self.st(f"->real; return {path_expr}"))

    def str(self, path_expr: str) -> str:
        return "" + self.st(f"->string; return to_str({path_expr})")

    # --- simulation ------------------------------------------------------
    def simulate(self, frame: str, end: str = "24:00:00", max_wait_s: int = 600) -> bool:
        """Run one simulation of `frame`'s EventController to `end` (a time string
        like '24:00:00' or '1:00:00:00'). Returns True if it finished in time."""
        ec = f"{frame}.EventController"
        self.st(f'->boolean; {ec}.Realtime := false; {ec}.End := str_to_time("{end}"); return true')
        # reset then run, so stats start clean
        try:
            self.rc.ResetSimulation(ec)
        except Exception:
            pass
        # ResetSimulation can restore the model's RealTime default.
        self.st(f"{ec}.RealTime := false")
        self.rc.StartSimulation(ec)
        waited = 0.0
        while self.rc.IsSimulationRunning() and waited < max_wait_s:
            time.sleep(0.5)
            waited += 0.5
            pythoncom.PumpWaitingMessages()
        return not self.rc.IsSimulationRunning()


# --- CLI -----------------------------------------------------------------
def _main(argv=None) -> int:
    p = argparse.ArgumentParser(description="Headless Plant Simulation over COM (Python).")
    p.add_argument("--progid", default=DEFAULT_PROGID)
    p.add_argument(
        "--trust-model",
        action="store_true",
        help="trust and execute embedded model code; use only for reviewed models",
    )
    sub = p.add_subparsers(dest="cmd", required=True)

    sub.add_parser("version")

    sv = sub.add_parser("validate"); sv.add_argument("model")

    sr = sub.add_parser("run"); sr.add_argument("model"); sr.add_argument("simtalk")

    ss = sub.add_parser("sim")
    ss.add_argument("model")
    ss.add_argument("--frame", default=".Models.Model")
    ss.add_argument("--end", default="24:00:00")
    ss.add_argument("--drain", default="Drain")

    a = p.parse_args(argv)

    if a.cmd == "version":
        with PlantSim(a.progid, trust_model=a.trust_model) as ps:
            print(ps.int("version"))
        return 0

    if a.cmd == "validate":
        try:
            with PlantSim(a.progid, trust_model=a.trust_model) as ps:
                ps.load(a.model)
                print("RESULT: PASS")
            return 0
        except Exception as e:
            print(f"RESULT: FAIL\n[com] ERROR: {e}")
            return 1

    if a.cmd == "run":
        with PlantSim(a.progid, trust_model=a.trust_model) as ps:
            ps.load(a.model)
            print(ps.st(a.simtalk))
        return 0

    if a.cmd == "sim":
        with PlantSim(a.progid, trust_model=a.trust_model) as ps:
            ps.load(a.model)
            ended = ps.simulate(a.frame, a.end)
            thru = ps.int(f"{a.frame}.{a.drain}.StatNumIn")
            print(f"ended      : {ended}")
            print(f"throughput : {a.frame}.{a.drain}.StatNumIn = {thru}")
            return 0 if (ended and thru > 0) else 1

    return 2


if __name__ == "__main__":
    raise SystemExit(_main())
