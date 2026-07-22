#!/usr/bin/env python3
"""Validate a Plant Simulation engineering model contract without dependencies."""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Any


TIME_RE = re.compile(r"^(\d{2}):(\d{2}):(\d{2})$")
TOP_LEVEL_KEYS = (
    "schema_version",
    "project",
    "calendar",
    "entities",
    "objects",
    "routes",
    "transfers",
    "controls",
    "resources",
    "outputs",
    "acceptance",
    "assumptions",
    "open_questions",
)


class DuplicateKeyError(ValueError):
    pass


def no_duplicate_keys(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise DuplicateKeyError(f"duplicate JSON key: {key}")
        result[key] = value
    return result


def parse_time(value: Any, path: str, errors: list[str]) -> int | None:
    if not isinstance(value, str):
        errors.append(f"{path}: expected HH:MM:SS string")
        return None
    match = TIME_RE.fullmatch(value)
    if match is None:
        errors.append(f"{path}: invalid time {value!r}; expected HH:MM:SS")
        return None
    hour, minute, second = (int(part) for part in match.groups())
    if hour > 23 or minute > 59 or second > 59:
        errors.append(f"{path}: time is outside 00:00:00-23:59:59")
        return None
    return hour * 3600 + minute * 60 + second


def require_mapping(parent: dict[str, Any], key: str, path: str, errors: list[str]) -> dict[str, Any]:
    value = parent.get(key)
    if not isinstance(value, dict):
        errors.append(f"{path}.{key}: expected object")
        return {}
    return value


def require_list(parent: dict[str, Any], key: str, path: str, errors: list[str]) -> list[Any]:
    value = parent.get(key)
    if not isinstance(value, list):
        errors.append(f"{path}.{key}: expected array")
        return []
    return value


def require_text(parent: dict[str, Any], key: str, path: str, errors: list[str]) -> str:
    value = parent.get(key)
    if not isinstance(value, str) or not value.strip():
        errors.append(f"{path}.{key}: expected non-empty string")
        return ""
    return value.strip()


def build_id_map(items: list[Any], path: str, errors: list[str]) -> dict[str, dict[str, Any]]:
    result: dict[str, dict[str, Any]] = {}
    seen_folded: dict[str, str] = {}
    for index, item in enumerate(items):
        item_path = f"{path}[{index}]"
        if not isinstance(item, dict):
            errors.append(f"{item_path}: expected object")
            continue
        item_id = require_text(item, "id", item_path, errors)
        if not item_id:
            continue
        folded = item_id.casefold()
        if folded in seen_folded:
            errors.append(f"{item_path}.id: duplicate id {item_id!r}; first seen as {seen_folded[folded]!r}")
            continue
        seen_folded[folded] = item_id
        result[item_id] = item
    return result


def require_ref(value: Any, choices: dict[str, Any], path: str, errors: list[str]) -> None:
    if not isinstance(value, str) or not value:
        errors.append(f"{path}: expected non-empty reference")
    elif value not in choices:
        errors.append(f"{path}: unresolved reference {value!r}")


def validate_contract(document: Any, require_ready: bool) -> tuple[list[str], list[str], dict[str, Any]]:
    errors: list[str] = []
    warnings: list[str] = []
    facts: dict[str, Any] = {}

    if not isinstance(document, dict):
        return ["$: expected a JSON object"], warnings, facts

    for key in TOP_LEVEL_KEYS:
        if key not in document:
            errors.append(f"$.{key}: required key is missing")
    unknown = sorted(set(document) - set(TOP_LEVEL_KEYS))
    for key in unknown:
        errors.append(f"$.{key}: unknown top-level key")

    if document.get("schema_version") != "1.0":
        errors.append("$.schema_version: expected '1.0'")

    project = require_mapping(document, "project", "$", errors)
    require_text(project, "name", "$.project", errors)
    require_text(project, "target_version", "$.project", errors)
    target_frame = require_text(project, "target_frame", "$.project", errors)
    require_text(project, "mechanism", "$.project", errors)
    if target_frame and not target_frame.startswith("."):
        errors.append("$.project.target_frame: expected an absolute Plant Simulation path beginning with '.'")
    layout_policy = project.get("layout_policy")
    if layout_policy not in {"exact", "translated", "conceptual", "free"}:
        errors.append("$.project.layout_policy: expected exact, translated, conceptual, or free")
    simulation_days = project.get("simulation_days")
    if not isinstance(simulation_days, int) or isinstance(simulation_days, bool) or simulation_days < 1:
        errors.append("$.project.simulation_days: expected integer >= 1")

    calendar = require_mapping(document, "calendar", "$", errors)
    calendar_enabled = calendar.get("enabled")
    if not isinstance(calendar_enabled, bool):
        errors.append("$.calendar.enabled: expected boolean")
    workdays = require_list(calendar, "workdays", "$.calendar", errors)
    allowed_days = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
    if len(workdays) != len(set(str(day) for day in workdays)):
        errors.append("$.calendar.workdays: duplicate workday")
    for index, day in enumerate(workdays):
        if day not in allowed_days:
            errors.append(f"$.calendar.workdays[{index}]: unsupported weekday {day!r}")

    shifts = require_list(calendar, "shifts", "$.calendar", errors)
    shift_map = build_id_map(shifts, "$.calendar.shifts", errors)
    scheduled_seconds = 0
    for index, shift in enumerate(shifts):
        if not isinstance(shift, dict):
            continue
        path = f"$.calendar.shifts[{index}]"
        start = parse_time(shift.get("start"), f"{path}.start", errors)
        end = parse_time(shift.get("end"), f"{path}.end", errors)
        breaks = require_list(shift, "breaks", path, errors)
        if start is not None and end is not None:
            duration = (end - start) % 86400
            if duration == 0:
                errors.append(f"{path}: shift duration must be greater than zero")
            break_seconds = 0
            for break_index, pause in enumerate(breaks):
                pause_path = f"{path}.breaks[{break_index}]"
                if not isinstance(pause, dict):
                    errors.append(f"{pause_path}: expected object")
                    continue
                pause_start = parse_time(pause.get("start"), f"{pause_path}.start", errors)
                pause_end = parse_time(pause.get("end"), f"{pause_path}.end", errors)
                if pause_start is not None and pause_end is not None:
                    pause_duration = (pause_end - pause_start) % 86400
                    if pause_duration == 0:
                        errors.append(f"{pause_path}: break duration must be greater than zero")
                    break_seconds += pause_duration
            if break_seconds >= duration:
                errors.append(f"{path}.breaks: total break time must be shorter than the shift")
            scheduled_seconds += max(0, duration - break_seconds)
    if calendar_enabled and (not workdays or not shifts):
        errors.append("$.calendar: enabled calendar requires at least one workday and one shift")
    if not calendar_enabled and (workdays or shifts):
        warnings.append("$.calendar: disabled calendar still contains workdays or shifts")
    facts["scheduled_hours_per_workday"] = round(scheduled_seconds / 3600, 4)

    entities = require_list(document, "entities", "$", errors)
    entity_map = build_id_map(entities, "$.entities", errors)
    object_items = require_list(document, "objects", "$", errors)
    object_map = build_id_map(object_items, "$.objects", errors)

    seen_names: dict[str, str] = {}
    for index, obj in enumerate(object_items):
        if not isinstance(obj, dict):
            continue
        path = f"$.objects[{index}]"
        name = require_text(obj, "name", path, errors)
        require_text(obj, "type", path, errors)
        require_text(obj, "role", path, errors)
        folded = name.casefold()
        if name and folded in seen_names:
            errors.append(f"{path}.name: duplicate object name {name!r}")
        elif name:
            seen_names[folded] = name
        position = obj.get("position")
        if position is not None and (
            not isinstance(position, list)
            or len(position) != 3
            or any(not isinstance(value, (int, float)) or isinstance(value, bool) for value in position)
        ):
            errors.append(f"{path}.position: expected null or three numeric coordinates")
        if layout_policy in {"exact", "translated"} and position is None:
            errors.append(f"{path}.position: required by {layout_policy!r} layout policy")
        if not isinstance(obj.get("parameters"), dict):
            errors.append(f"{path}.parameters: expected object")

    carrier_ids: set[str] = set()
    transporter_ids: set[str] = set()
    for index, entity in enumerate(entities):
        if not isinstance(entity, dict):
            continue
        path = f"$.entities[{index}]"
        role = entity.get("role")
        if role not in {"product", "component", "carrier", "transporter", "worker"}:
            errors.append(f"{path}.role: unsupported role {role!r}")
        require_text(entity, "class_path", path, errors)
        source = entity.get("source_object")
        if source is not None:
            require_ref(source, object_map, f"{path}.source_object", errors)
        entity_id = entity.get("id")
        finite_count = entity.get("finite_count")
        if finite_count is not None and (
            not isinstance(finite_count, int) or isinstance(finite_count, bool) or finite_count < 1
        ):
            errors.append(f"{path}.finite_count: expected null or integer >= 1")
        if role == "carrier":
            if isinstance(entity_id, str):
                carrier_ids.add(entity_id)
            if finite_count is None:
                errors.append(f"{path}.finite_count: carrier population must be finite and explicit")
        if role == "transporter" and isinstance(entity_id, str):
            transporter_ids.add(entity_id)

    routes = require_list(document, "routes", "$", errors)
    route_map = build_id_map(routes, "$.routes", errors)
    carrier_cycle_entities: set[str] = set()
    for index, route in enumerate(routes):
        if not isinstance(route, dict):
            continue
        path = f"$.routes[{index}]"
        entity = route.get("entity")
        require_ref(entity, entity_map, f"{path}.entity", errors)
        kind = route.get("kind")
        if kind not in {"linear", "cycle", "network"}:
            errors.append(f"{path}.kind: expected linear, cycle, or network")
        nodes = require_list(route, "nodes", path, errors)
        if len(nodes) < 2:
            errors.append(f"{path}.nodes: expected at least two object references")
        for node_index, node in enumerate(nodes):
            require_ref(node, object_map, f"{path}.nodes[{node_index}]", errors)
        closed = route.get("closed")
        if not isinstance(closed, bool):
            errors.append(f"{path}.closed: expected boolean")
        if kind == "cycle" and closed is not True:
            errors.append(f"{path}: cycle route must set closed=true")
        if kind == "linear" and closed is not False:
            errors.append(f"{path}: linear route must set closed=false")
        if entity in carrier_ids and kind == "cycle" and closed is True:
            carrier_cycle_entities.add(entity)
    for carrier_id in sorted(carrier_ids - carrier_cycle_entities):
        errors.append(f"$.routes: carrier {carrier_id!r} requires a closed cycle route")

    controls = require_list(document, "controls", "$", errors)
    control_map = build_id_map(controls, "$.controls", errors)
    allowed_triggers = {
        "InitCtrl", "EntranceCtrl", "ExitCtrl", "ProcCtrl", "FailCtrl",
        "BwExitCtrl", "scheduled", "manual",
    }
    for index, control in enumerate(controls):
        if not isinstance(control, dict):
            continue
        path = f"$.controls[{index}]"
        require_ref(control.get("owner"), object_map, f"{path}.owner", errors)
        if control.get("trigger") not in allowed_triggers:
            errors.append(f"{path}.trigger: unsupported trigger {control.get('trigger')!r}")
        require_text(control, "purpose", path, errors)

    transfers = require_list(document, "transfers", "$", errors)
    transfer_map = build_id_map(transfers, "$.transfers", errors)
    carrier_actions: dict[str, set[str]] = {carrier_id: set() for carrier_id in carrier_ids}
    for index, transfer in enumerate(transfers):
        if not isinstance(transfer, dict):
            continue
        path = f"$.transfers[{index}]"
        action = transfer.get("action")
        if action not in {"move", "load", "unload", "assemble", "dismantle"}:
            errors.append(f"{path}.action: unsupported action {action!r}")
        require_ref(transfer.get("entity"), entity_map, f"{path}.entity", errors)
        require_ref(transfer.get("from"), object_map, f"{path}.from", errors)
        require_ref(transfer.get("to"), object_map, f"{path}.to", errors)
        require_ref(transfer.get("control"), control_map, f"{path}.control", errors)
        carrier = transfer.get("carrier")
        if action in {"load", "unload"}:
            require_ref(carrier, entity_map, f"{path}.carrier", errors)
            if carrier not in carrier_ids:
                errors.append(f"{path}.carrier: load/unload requires an entity with role='carrier'")
            elif isinstance(carrier, str):
                carrier_actions[carrier].add(action)
        elif carrier is not None:
            require_ref(carrier, entity_map, f"{path}.carrier", errors)
    for carrier_id, actions in carrier_actions.items():
        missing_actions = {"load", "unload"} - actions
        if missing_actions:
            errors.append(
                f"$.transfers: carrier {carrier_id!r} is missing "
                + " and ".join(sorted(missing_actions))
                + " transfer"
            )

    resources = require_mapping(document, "resources", "$", errors)
    workers = require_list(resources, "workers", "$.resources", errors)
    agvs = require_list(resources, "agvs", "$.resources", errors)
    worker_map = build_id_map(workers, "$.resources.workers", errors)
    agv_map = build_id_map(agvs, "$.resources.agvs", errors)
    for index, worker in enumerate(workers):
        if not isinstance(worker, dict):
            continue
        path = f"$.resources.workers[{index}]"
        count = worker.get("count")
        if not isinstance(count, int) or isinstance(count, bool) or count < 1:
            errors.append(f"{path}.count: expected integer >= 1")
        services = require_list(worker, "services", path, errors)
        if not services or any(not isinstance(service, str) or not service for service in services):
            errors.append(f"{path}.services: expected at least one non-empty service")
        serves = require_list(worker, "serves", path, errors)
        if not serves:
            errors.append(f"{path}.serves: expected at least one object reference")
        for serve_index, obj_id in enumerate(serves):
            require_ref(obj_id, object_map, f"{path}.serves[{serve_index}]", errors)
    for index, agv in enumerate(agvs):
        if not isinstance(agv, dict):
            continue
        path = f"$.resources.agvs[{index}]"
        entity = agv.get("entity")
        require_ref(entity, entity_map, f"{path}.entity", errors)
        if entity not in transporter_ids:
            errors.append(f"{path}.entity: AGV requires an entity with role='transporter'")
        count = agv.get("count")
        if not isinstance(count, int) or isinstance(count, bool) or count < 1:
            errors.append(f"{path}.count: expected integer >= 1")
        track = agv.get("track")
        require_ref(track, object_map, f"{path}.track", errors)
        if track in object_map and "track" not in str(object_map[track].get("type", "")).casefold():
            errors.append(f"{path}.track: referenced object is not a Track")
        require_ref(agv.get("init_control"), control_map, f"{path}.init_control", errors)

    outputs = require_mapping(document, "outputs", "$", errors)
    required_metrics = require_list(outputs, "required_metrics", "$.outputs", errors)
    metrics = require_list(outputs, "metrics", "$.outputs", errors)
    tables = require_list(outputs, "tables", "$.outputs", errors)
    charts = require_list(outputs, "charts", "$.outputs", errors)
    metric_map = build_id_map(metrics, "$.outputs.metrics", errors)
    table_map = build_id_map(tables, "$.outputs.tables", errors)
    chart_map = build_id_map(charts, "$.outputs.charts", errors)
    for metric_id in required_metrics:
        require_ref(metric_id, metric_map, "$.outputs.required_metrics", errors)
    for index, metric in enumerate(metrics):
        if not isinstance(metric, dict):
            continue
        path = f"$.outputs.metrics[{index}]"
        require_text(metric, "source", path, errors)
        require_text(metric, "aggregation", path, errors)
        if "scheduled_time_only" in metric and not isinstance(metric["scheduled_time_only"], bool):
            errors.append(f"{path}.scheduled_time_only: expected boolean")
    for index, table in enumerate(tables):
        if not isinstance(table, dict):
            continue
        path = f"$.outputs.tables[{index}]"
        columns = require_list(table, "columns", path, errors)
        if not columns or any(not isinstance(column, str) or not column for column in columns):
            errors.append(f"{path}.columns: expected at least one non-empty column")
        require_text(table, "sample", path, errors)
    for index, chart in enumerate(charts):
        if not isinstance(chart, dict):
            continue
        path = f"$.outputs.charts[{index}]"
        require_text(chart, "type", path, errors)
        source_table = chart.get("source_table")
        require_ref(source_table, table_map, f"{path}.source_table", errors)
        series = require_list(chart, "series", path, errors)
        if not series:
            errors.append(f"{path}.series: expected at least one series")
        if source_table in table_map:
            columns = table_map[source_table].get("columns", [])
            for series_index, series_name in enumerate(series):
                if series_name not in columns:
                    errors.append(f"{path}.series[{series_index}]: {series_name!r} is not a column in table {source_table!r}")

    acceptance = require_mapping(document, "acceptance", "$", errors)
    check_ids: dict[str, str] = {}
    for category in ("static", "functional", "simulation"):
        checks = require_list(acceptance, category, "$.acceptance", errors)
        if not checks:
            errors.append(f"$.acceptance.{category}: expected at least one executable check")
        for index, check in enumerate(checks):
            path = f"$.acceptance.{category}[{index}]"
            if not isinstance(check, dict):
                errors.append(f"{path}: expected object")
                continue
            check_id = require_text(check, "id", path, errors)
            require_text(check, "probe", path, errors)
            if "expected" not in check:
                errors.append(f"{path}.expected: required key is missing")
            folded = check_id.casefold()
            if check_id and folded in check_ids:
                errors.append(f"{path}.id: duplicate acceptance id {check_id!r}")
            elif check_id:
                check_ids[folded] = check_id

    assumptions = require_list(document, "assumptions", "$", errors)
    open_questions = require_list(document, "open_questions", "$", errors)
    for path, values in (("$.assumptions", assumptions), ("$.open_questions", open_questions)):
        for index, value in enumerate(values):
            if not isinstance(value, str) or not value.strip():
                errors.append(f"{path}[{index}]: expected non-empty string")
    if open_questions:
        message = f"$.open_questions: {len(open_questions)} unresolved question(s); contract is not frozen"
        if require_ready:
            errors.append(message)
        else:
            warnings.append(message)

    facts.update(
        {
            "entities": len(entity_map),
            "objects": len(object_map),
            "routes": len(route_map),
            "transfers": len(transfer_map),
            "controls": len(control_map),
            "workers": len(worker_map),
            "agvs": len(agv_map),
            "metrics": len(metric_map),
            "tables": len(table_map),
            "charts": len(chart_map),
        }
    )
    return errors, warnings, facts


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate a Plant Simulation engineering model contract.")
    parser.add_argument("contract", type=Path, help="Path to model-contract JSON")
    parser.add_argument(
        "--require-ready",
        action="store_true",
        help="Fail when open_questions is not empty; use this gate before editing a model.",
    )
    parser.add_argument("--json", action="store_true", help="Emit a machine-readable validation result.")
    args = parser.parse_args()

    try:
        raw = args.contract.read_text(encoding="utf-8-sig")
        document = json.loads(raw, object_pairs_hook=no_duplicate_keys)
    except (OSError, UnicodeError, json.JSONDecodeError, DuplicateKeyError) as exc:
        if args.json:
            print(json.dumps({"ok": False, "errors": [str(exc)], "warnings": [], "facts": {}}, indent=2))
        else:
            print(f"[FAIL] Could not read contract: {exc}")
        return 2

    errors, warnings, facts = validate_contract(document, args.require_ready)
    ok = not errors
    if args.json:
        print(json.dumps({"ok": ok, "errors": errors, "warnings": warnings, "facts": facts}, indent=2))
    else:
        for warning in warnings:
            print(f"[WARN] {warning}")
        for error in errors:
            print(f"[ERROR] {error}")
        if ok:
            print(
                "[PASS] model contract is valid: "
                f"objects={facts.get('objects', 0)} routes={facts.get('routes', 0)} "
                f"controls={facts.get('controls', 0)} charts={facts.get('charts', 0)} "
                f"scheduled_hours/day={facts.get('scheduled_hours_per_workday', 0)}"
            )
        else:
            print(f"[FAIL] model contract has {len(errors)} error(s)")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
