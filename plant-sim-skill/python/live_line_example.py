"""Build and verify one deterministic line in a dedicated Plant Simulation session."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from uuid import uuid4

from psim import PlantSim, simtalk_bool

FRAME = ".Models.Model"
OBJECTS = (("Feed", "Source"), ("Work", "Station"), ("Finished", "Drain"))


def evidence(stage: str, **details) -> None:
    print(json.dumps({"stage": stage, **details}), flush=True)


def check(ps: PlantSim, expression: str, message: str) -> None:
    if not simtalk_bool(ps.st(f"->boolean; return ({expression})")):
        raise RuntimeError(message)


def ensure_object(ps: PlantSim, frame: str, name: str, class_name: str) -> str:
    path = f"{frame}.{name}"
    plant_class = f".MaterialFlow.{class_name}"
    present = simtalk_bool(ps.st(f'->boolean; return existsObject("{path}")'))
    if not present:
        ps.st(f'{plant_class}.derive({frame}, "{name}")')
        check(ps, f'existsObject("{path}")', f"{path} was not created")
    check(
        ps,
        f"{path}.Class = {plant_class}",
        f"{path} has the wrong class",
    )
    evidence("object", path=path, expected_class=plant_class, created=not present)
    return path


def ensure_edge(ps: PlantSim, source: str, target: str) -> None:
    outgoing = ps.int(f"{source}.NumSucc")
    if outgoing == 0:
        ps.st(f".MaterialFlow.Connector.connect({source}, {target})")
    count = ps.int(f"{source}.NumSucc")
    if count != 1:
        raise RuntimeError(f"{source} has {count} outgoing connectors; expected 1")
    observed = ps.st(f"->string; return to_str({source}.succ(1))")
    check(ps, f"{source}.succ(1) = {target}", f"{source} leads to {observed!r}; expected {target}")
    evidence("connector", source=source, target=target, observed=observed, created=outgoing == 0)


def set_processing_time(ps: PlantSim, pid: int, marker: str, station: str, seconds: int) -> None:
    ps.verify_target(pid, marker)
    path = f"{station}.ProcTime"
    before = ps.st(f"->string; return to_str({path})")
    if not isinstance(before, str) or not before.strip():
        raise RuntimeError(f"{path} returned no previous value")
    if not simtalk_bool(ps.st(f"->boolean; return {path} = {seconds}")):
        ps.st(f"{path} := {seconds}")
    after = ps.st(f"->string; return to_str({path})")
    verified = simtalk_bool(ps.st(f"->boolean; return {path} = {seconds}"))
    evidence("parameter", path=path, before=before, expected_seconds=seconds, after=after, pass_=verified)
    if not verified:
        raise RuntimeError(f"{path} did not retain {seconds} seconds")


def run_line(ps: PlantSim, pid: int, marker: str, finished: str, seconds: int) -> int:
    ps.verify_target(pid, marker)
    if not ps.simulate(FRAME, "1:00:00", max_wait_s=30):
        raise RuntimeError("The model did not reach the one-hour horizon")
    output = ps.int(f"{finished}.StatNumIn")
    evidence("run", processing_seconds=seconds, horizon="1:00:00", finished=output)
    if output <= 0:
        raise RuntimeError("Expected positive finished output")
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prog-id", default=None)
    args = parser.parse_args()
    options = {"progid": args.prog_id} if args.prog_id else {}
    entry = Path(__file__).resolve().parents[1] / "templates" / "empty.psfm" / "$.spp"
    try:
        with PlantSim(**options) as ps:
            pid = int(ps.rc.GetCurrentProcessId())
            ps.load(str(entry.resolve(strict=True)))
            version = ps.int("version")
            evidence("session", pid=pid, version=version, model=str(entry))
            name = f"LiveLine_{uuid4().hex[:12]}"
            marker = ensure_object(ps, FRAME, name, "Frame")
            ps.verify_target(pid, marker)
            feed, station, finished = (ensure_object(ps, marker, *obj) for obj in OBJECTS)
            ps.st(f"{feed}.Interval := 45")
            check(ps, f"{feed}.Interval = 45", "Source interval did not retain 45 seconds")
            ensure_edge(ps, feed, station)
            ensure_edge(ps, station, finished)
            check(ps, f"{finished}.NumSucc = 0", "Unexpected successor at the Drain")
            set_processing_time(ps, pid, marker, station, 90)
            baseline = run_line(ps, pid, marker, finished, 90)
            set_processing_time(ps, pid, marker, station, 60)
            adjusted = run_line(ps, pid, marker, finished, 60)
            if adjusted <= baseline:
                raise RuntimeError(f"Faster station did not increase output: {baseline} -> {adjusted}")
            evidence("result", status="pass", pid=pid, marker=marker, baseline=baseline, adjusted=adjusted)
            return 0
    except Exception as exc:
        evidence("result", status="fail", error=str(exc))
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
