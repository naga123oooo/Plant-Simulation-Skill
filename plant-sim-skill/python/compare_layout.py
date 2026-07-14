#!/usr/bin/env python3
"""Compare two statically resolved `.psfm` frame layouts.

This tool never starts Plant Simulation. It resolves Origin inheritance in both
models, matches direct frame objects by name, and verifies object type, translated
Coordinate3D, conveyor/Track `$CurveSegments`, and the matching Length values.
Use a separate COM regression to prove runtime behavior.
"""

from __future__ import annotations

import argparse
import ast
import math
import re
from typing import Any

from analyze_model import build_report
from resolve_inherited import find_model_root


def parse_literal(value: str, label: str) -> Any:
    try:
        return ast.literal_eval(value)
    except (SyntaxError, ValueError) as exc:
        raise ValueError(f"cannot parse {label}: {value!r}") from exc


def parse_segments(block: str, label: str) -> list[Any]:
    result: list[Any] = []
    for line in block.splitlines():
        match = re.match(r"^\s*-\s+(.+?)\s*$", line)
        if match:
            result.append(parse_literal(match.group(1), label))
    if not result:
        raise ValueError(f"no segment rows in {label}")
    return result


def equivalent(left: Any, right: Any, tolerance: float) -> bool:
    if isinstance(left, (int, float)) and isinstance(right, (int, float)):
        return math.isclose(float(left), float(right), rel_tol=0.0, abs_tol=tolerance)
    if isinstance(left, (list, tuple)) and isinstance(right, (list, tuple)):
        return len(left) == len(right) and all(
            equivalent(a, b, tolerance) for a, b in zip(left, right)
        )
    return left == right


def frame_data(
    model: str, frame: str
) -> tuple[dict[str, dict[str, Any]], dict[str, Any] | None]:
    report = build_report(find_model_root(model), include_libraries=False)
    objects = {
        item["name"]: item
        for item in report["objects"]
        if item["frame"] == frame
    }
    frame_record = next((item for item in report["frames"] if item["path"] == frame), None)
    return objects, frame_record


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Compare resolved object positions and path geometry between two .psfm frames."
    )
    parser.add_argument("source", help="source .psfm folder or $.spp")
    parser.add_argument("target", help="target .psfm folder or $.spp")
    parser.add_argument("--source-frame", required=True, help="full source frame path")
    parser.add_argument("--target-frame", required=True, help="full target frame path")
    parser.add_argument(
        "--translation",
        nargs=3,
        type=float,
        metavar=("X", "Y", "Z"),
        default=(0.0, 0.0, 0.0),
        help="expected target position minus source position (default: 0 0 0)",
    )
    parser.add_argument("--tolerance", type=float, default=1e-9)
    parser.add_argument(
        "--objects",
        help="comma-separated source object names; default compares every direct source object",
    )
    parser.add_argument("--ignore-types", action="store_true")
    parser.add_argument("--ignore-curves", action="store_true")
    parser.add_argument("--ignore-axes-origin", action="store_true")
    args = parser.parse_args()

    source, source_frame = frame_data(args.source, args.source_frame)
    target, target_frame = frame_data(args.target, args.target_frame)
    names = sorted(source)
    if args.objects:
        names = sorted({name.strip() for name in args.objects.split(",") if name.strip()})

    errors: list[str] = []
    position_count = 0
    type_count = 0
    curve_count = 0
    length_count = 0
    axes_count = 0

    compare_axes = not args.ignore_axes_origin and all(value == 0 for value in args.translation)
    if compare_axes:
        src_axes = source_frame.get("axes_origin") if source_frame else None
        dst_axes = target_frame.get("axes_origin") if target_frame else None
        if src_axes:
            axes_count = 1
            if not dst_axes:
                errors.append("target frame has no resolved AxesOrigin")
            else:
                try:
                    left_axes = parse_literal(src_axes["value"], "source frame AxesOrigin")
                    right_axes = parse_literal(dst_axes["value"], "target frame AxesOrigin")
                    if not equivalent(left_axes, right_axes, args.tolerance):
                        errors.append(
                            f"target AxesOrigin {right_axes} != source {left_axes}"
                        )
                except ValueError as exc:
                    errors.append(str(exc))

    for name in names:
        src = source.get(name)
        dst = target.get(name)
        if src is None:
            errors.append(f"source object missing: {name}")
            continue
        if dst is None:
            errors.append(f"target object missing: {name}")
            continue

        if not args.ignore_types:
            type_count += 1
            if src["type"] != dst["type"]:
                errors.append(f"{name}: type {dst['type']} != source {src['type']}")

        src_pos = src.get("position")
        dst_pos = dst.get("position")
        if src_pos:
            position_count += 1
            if not dst_pos:
                errors.append(f"{name}: target has no resolved Coordinate3D")
            else:
                try:
                    left = parse_literal(src_pos["value"], f"{name} source Coordinate3D")
                    right = parse_literal(dst_pos["value"], f"{name} target Coordinate3D")
                    expected = [float(left[i]) + args.translation[i] for i in range(3)]
                    if not equivalent(expected, right, args.tolerance):
                        errors.append(
                            f"{name}: target position {right} != expected {expected}"
                        )
                except (IndexError, TypeError, ValueError) as exc:
                    errors.append(str(exc))

        if args.ignore_curves:
            continue
        src_curve = src.get("geometry", {}).get("curve_segments")
        if not src_curve:
            continue
        curve_count += 1
        dst_curve = dst.get("geometry", {}).get("curve_segments")
        if not dst_curve:
            errors.append(f"{name}: target has no resolved $CurveSegments")
            continue
        try:
            left_curve = parse_segments(src_curve["value"], f"{name} source $CurveSegments")
            right_curve = parse_segments(dst_curve["value"], f"{name} target $CurveSegments")
            if not equivalent(left_curve, right_curve, args.tolerance):
                errors.append(
                    f"{name}: target $CurveSegments {right_curve} != source {left_curve}"
                )
        except ValueError as exc:
            errors.append(str(exc))

        src_length = src.get("settings", {}).get("Length")
        dst_length = dst.get("settings", {}).get("Length")
        if src_length:
            length_count += 1
            if not dst_length:
                errors.append(f"{name}: target has no resolved Length")
            else:
                try:
                    left_length = float(src_length["value"])
                    right_length = float(dst_length["value"])
                    if not math.isclose(
                        left_length, right_length, rel_tol=0.0, abs_tol=args.tolerance
                    ):
                        errors.append(
                            f"{name}: target Length {right_length} != source {left_length}"
                        )
                except ValueError:
                    errors.append(f"{name}: Length is not numeric")

    print(f"[layout] source frame objects selected: {len(names)}")
    print(f"[layout] target objects matched: {sum(name in target for name in names)}")
    print(f"[layout] positions compared: {position_count}")
    if compare_axes:
        print(f"[layout] frame AxesOrigin compared: {axes_count}")
    if not args.ignore_types:
        print(f"[layout] types compared: {type_count}")
    if not args.ignore_curves:
        print(f"[layout] curved paths compared: {curve_count}")
        print(f"[layout] path lengths compared: {length_count}")

    if errors:
        for error in errors:
            print(f"[layout] ERROR: {error}")
        print("RESULT: FAIL")
        return 1

    print("RESULT: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
