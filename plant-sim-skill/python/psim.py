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
import re
import sys
import threading
import time
from contextlib import contextmanager
from uuid import uuid4

try:
    import win32com.client as win32
    import pythoncom
    import win32process
except ImportError:  # pragma: no cover - environment guard
    sys.stderr.write("pywin32 not installed. Run: py -m pip install pywin32\n")
    raise

DEFAULT_PROGID = "Tecnomatix.PlantSimulation.RemoteControl.24.4"
_PATH = re.compile(r"(?:\.[A-Za-z_][A-Za-z0-9_]*)+")
_ACTIVATION_LOCK = threading.Lock()


def simtalk_bool(value) -> bool:
    """Read a boolean without treating void or an arbitrary string as false."""
    if isinstance(value, bool):
        return value
    if isinstance(value, str) and value.strip().casefold() in {"true", "false"}:
        return value.strip().casefold() == "true"
    raise ValueError(f"Expected a SimTalk boolean, got {value!r}")


class PlantSim:
    """A thread-bound Plant Simulation COM session."""

    def __init__(
        self,
        progid: str = DEFAULT_PROGID,
        visible: bool = False,
        trust_model: bool = False,
    ):
        self._owner = threading.current_thread()
        self._target = None
        # Dispatch(ProgID) can connect to an already registered object.
        with _ACTIVATION_LOCK:
            previous_pids = set(win32process.EnumProcesses())
            remote = win32.DispatchEx(progid)
            pid = int(remote.GetCurrentProcessId())
            if pid <= 0 or pid in previous_pids:
                raise RuntimeError(f"COM activation did not return a new process (PID {pid})")
        self._remote = remote
        self._owned = True
        try:
            self.rc.SetNoMessageBox(True)
            self.rc.SetVisible(visible)
            self.rc.SetSuppressStartOf3D(True)
            self.rc.SetSuppressOpenGL(True)
            if trust_model:
                try:
                    self.rc.SetTrustModels(True)
                except Exception:
                    pass
        except Exception:
            self.close()
            raise

    @property
    def rc(self):
        if threading.current_thread() is not self._owner:
            raise RuntimeError("Access the COM session from the thread that opened it")
        if self._remote is None:
            raise RuntimeError("COM session is closed")
        return self._remote

    @classmethod
    def attach_active(
        cls, expected_pid: int, marker: str, progid: str = DEFAULT_PROGID
    ) -> "PlantSim":
        """Borrow the registered active object only if PID and a unique model marker match."""
        if expected_pid <= 0 or not _PATH.fullmatch(marker):
            raise ValueError("A positive PID and a model marker with an absolute path are required")
        try:
            remote = win32.GetActiveObject(progid)
        except pythoncom.com_error as exc:
            raise RuntimeError(f"No accessible active COM object for {progid}: {exc}") from exc
        session = cls.__new__(cls)
        session._owner = threading.current_thread()
        session._remote = remote
        session._owned = False
        session._target = (expected_pid, marker)
        try:
            session.verify_target(expected_pid, marker)
        except Exception:
            session.close()
            raise
        return session

    def verify_target(self, expected_pid: int, marker: str) -> None:
        """Confirm the process and a caller-known unique marker in the loaded model."""
        if expected_pid <= 0 or not _PATH.fullmatch(marker):
            raise ValueError("A positive PID and a model marker with an absolute path are required")
        pid = int(self.rc.GetCurrentProcessId())
        if pid != expected_pid:
            raise RuntimeError(f"Unexpected Plant Simulation PID: expected {expected_pid}, got {pid}")
        if not simtalk_bool(self.rc.ExecuteSimTalk(f'->boolean; return existsObject("{marker}")')):
            raise RuntimeError(f"PID {pid} does not have the expected model marker {marker}")

    # --- lifecycle -------------------------------------------------------
    def load(self, model_spp: str) -> None:
        """Open an .spp or the `$.spp` entry point of a folder model."""
        if not self._owned:
            raise RuntimeError("LoadModel is reserved for sessions created by this script")
        self.rc.LoadModel(model_spp)

    def close(self) -> None:
        if threading.current_thread() is not self._owner:
            raise RuntimeError("Close the COM session from the thread that opened it")
        remote = self._remote
        if remote is not None and self._owned:
            for fn in ("CloseModel", "Quit"):
                try:
                    getattr(remote, fn)()
                except Exception:
                    pass
        self._remote = None

    def __enter__(self) -> "PlantSim":
        return self

    def __exit__(self, *exc) -> None:
        self.close()

    # --- SimTalk ---------------------------------------------------------
    def st(self, code: str):
        """Execute SimTalk and return its value. Value-returning code needs a
        declared return type, e.g. '->integer; return ...'."""
        if self._target is not None:
            self.verify_target(*self._target)
        return self.rc.ExecuteSimTalk(code)

    def int(self, path_expr: str) -> int:
        return int(self.st(f"->integer; return {path_expr}"))

    def real(self, path_expr: str) -> float:
        return float(self.st(f"->real; return {path_expr}"))

    def str(self, path_expr: str) -> str:
        return "" + self.st(f"->string; return to_str({path_expr})")

    @contextmanager
    def temporary_frame(self, parent: str):
        """Yield the path of a scratch Frame and verify its removal on exit.

        Keep scratch objects inside the Frame. SimTalk can still access the
        rest of the model, and changes outside the Frame are not reverted.
        """
        if not _PATH.fullmatch(parent):
            raise ValueError("An absolute parent Frame path is required")
        if self.rc.IsSimulationRunning():
            raise RuntimeError("Stop the simulation before creating a temporary Frame")
        if not simtalk_bool(self.st(f'->boolean; return existsObject("{parent}")')):
            raise RuntimeError(f"Parent Frame is absent: {parent}")
        if self.st(f"->string; return {parent}.InternalClassName") != "Network":
            raise RuntimeError(f"Expected a Frame at {parent}")

        name = f"AgentScratch_{uuid4().hex}"
        frame = f"{parent}.{name}"
        exists = f'->boolean; return existsObject("{frame}")'
        if simtalk_bool(self.st(exists)):
            raise RuntimeError(f"Temporary Frame name already exists: {frame}")
        failure = None
        try:
            self.st(f'.MaterialFlow.Frame.derive({parent}, "{name}")')
            if not simtalk_bool(self.st(exists)):
                raise RuntimeError(f"Temporary Frame did not appear: {frame}")
            if self.st(f"->string; return {frame}.InternalClassName") != "Network":
                raise RuntimeError(f"Unexpected object at temporary Frame path: {frame}")
            yield frame
        except BaseException as exc:
            failure = exc
            raise
        finally:
            try:
                if simtalk_bool(self.st(exists)):
                    if self.st(f"->string; return {frame}.InternalClassName") != "Network":
                        raise RuntimeError("Object at the scratch path is no longer a Frame")
                    self.st(f"{frame}.deleteObject")
                    if simtalk_bool(self.st(exists)):
                        raise RuntimeError("Frame still exists after deletion")
            except Exception as exc:
                message = f"Could not confirm removal of temporary Frame {frame}: {exc}"
                if failure is None:
                    raise RuntimeError(message) from exc
                failure.add_note(message)

    def run_temporary_method(self, frame: str, body: str, *, return_type: str = "string"):
        """Create, run and remove a temporary Method in the current COM model.

        Supply a SimTalk body without a signature. Writes in the body are not
        rolled back on error. Check the returned value against the task.
        """
        if not _PATH.fullmatch(frame) or not body.strip():
            raise ValueError("An absolute Frame path and non-empty Method body are required")
        if return_type not in {"string", "integer", "boolean"}:
            raise ValueError("Temporary Methods must return a string, integer, or boolean")
        if self.rc.IsSimulationRunning():
            raise RuntimeError("Stop the simulation before editing the model")
        if not simtalk_bool(self.st(f'->boolean; return existsObject("{frame}")')):
            raise RuntimeError(f"Target Frame is absent: {frame}")
        if self.st(f"->string; return {frame}.InternalClassName") != "Network":
            raise RuntimeError(f"Expected a Frame at {frame}")

        name = f"AgentTmp_{uuid4().hex}"
        method = f"{frame}.{name}"
        exists = f'->boolean; return existsObject("{method}")'
        if simtalk_bool(self.st(exists)):
            raise RuntimeError(f"Temporary Method name already exists: {method}")
        source = f"->{return_type}\n{body.strip()}"
        program = f"{frame}.&{name}.Program"
        failure = None
        stage = "derive"
        try:
            self.st(f'.InformationFlow.&Method.derive({frame}, "{name}")')
            if not simtalk_bool(self.st(exists)):
                raise RuntimeError("Method did not appear")
            stage = "write and read back Program"
            if self._target is not None:
                self.verify_target(*self._target)
            self.rc.SetValue(program, source)
            if self.st(f"->string; return {program}") != source:
                raise RuntimeError("Program readback differs")
            stage = "execute"
            # An integer/boolean wrapper can coerce a failed Method into 0/false.
            # Test the rendered result with a string wrapper before converting.
            observed = self.st(f"->string; return to_str({method})")
            if not isinstance(observed, str) or not observed.strip():
                raise RuntimeError("Method returned void or empty feedback")
            if return_type == "integer":
                return int(observed)
            if return_type == "boolean":
                return simtalk_bool(observed)
            return observed
        except Exception as exc:
            failure = RuntimeError(f"{method} failed during {stage}: {exc}")
            raise failure from exc
        finally:
            try:
                if simtalk_bool(self.st(exists)):
                    self.st(f"{frame}.&{name}.deleteObject")
                    if simtalk_bool(self.st(exists)):
                        raise RuntimeError("Method still exists after deletion")
            except Exception as exc:
                message = f"Could not confirm removal of temporary Method {method}: {exc}"
                if failure is None:
                    raise RuntimeError(message) from exc
                failure.add_note(message)

    # --- simulation ------------------------------------------------------
    def simulate(self, frame: str, end: str = "24:00:00", max_wait_s: int = 600) -> bool:
        """Reset and run an owned model. True means the requested horizon was reached."""
        if not self._owned:
            raise RuntimeError("simulate resets the model and is reserved for owned sessions")
        if not _PATH.fullmatch(frame) or not re.fullmatch(r"(?:\d+:)?\d+:[0-5]\d:[0-5]\d", end):
            raise ValueError("Expected an absolute frame path and an H:MM:SS or D:H:MM:SS end")
        if max_wait_s <= 0:
            raise ValueError("max_wait_s must be positive")
        ec = f"{frame}.EventController"
        if self.rc.IsSimulationRunning():
            raise RuntimeError("Stop the current run before resetting the EventController")
        self.rc.ResetSimulation(ec)
        configured = self.st(
            f'->boolean; {ec}.RealTime := false; {ec}.End := str_to_time("{end}"); '
            f'return (not {ec}.RealTime) and ({ec}.End = str_to_time("{end}"))'
        )
        if not simtalk_bool(configured):
            raise RuntimeError("EventController did not accept RealTime or End")
        deadline = time.monotonic() + max_wait_s
        self.rc.StartSimulation(ec)
        while self.rc.IsSimulationRunning():
            if time.monotonic() >= deadline:
                self.rc.StopSimulation()
                return False
            time.sleep(0.5)
            pythoncom.PumpWaitingMessages()
        return simtalk_bool(self.st(f'->boolean; return {ec}.SimTime >= str_to_time("{end}")'))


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
