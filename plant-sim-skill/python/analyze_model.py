#!/usr/bin/env python3
"""Summarize a Plant Simulation .psfm model as Markdown or JSON.

The report is static and deterministic: it reads per-object YAML, resolves Origin
inheritance, groups objects by frame, reconstructs material-flow edges, and lists
control methods and resolved operational settings. Use COM afterwards to confirm
runtime-only behavior and KPIs.
"""

from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import json
import os
import re
from pathlib import Path
from typing import Any

from resolve_inherited import build_index, chain, find_model_root, resolve


GUID_RE = r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}"
SETTING_KEYS = (
    "Interval",
    "ProcTime",
    "Capacity",
    "Length",
    "Speed",
    "ObjectAngle",
    "Path",
    "MainMU",
    "AssemblyMode",
    "Number",
    "XDim",
    "YDim",
    "Active",
    "BrokerPath",
    "WorkersTravelMode",
    "ShiftcalendarObject",
    "Station",
)
CONFIG_BLOCK_KEYS = (
    "$ShiftPlan",
    "$Resources",
    "$WorkersToCreate",
    "$ProcImp",
    "$FailImp",
    "$TransportImp",
)
BUSINESS_TYPES = frozenset(
    {
        "AssemblyStation",
        "Broker",
        "Buffer",
        "Conveyor",
        "DismantleStation",
        "Drain",
        "EventController",
        "FlowControl",
        "Interface",
        "ParallelStation",
        "PickAndPlace",
        "ShiftCalendar",
        "Sorter",
        "Source",
        "Station",
        "Track",
        "WorkerPool",
        "Workplace",
    }
)
EMPTY_VALUES = {"", "~", "null", "void", '""', "\"VOID\""}
CARRIER_PATH_TOKENS = ("carrier", "pallet", "palett", "container", "fixture", "skid", "tooling")


def normalized_rel(rel: str) -> str:
    return rel.replace("\\", "/")


def is_model_record(rec: dict[str, Any]) -> bool:
    return normalized_rel(rec["rel"]).startswith("Models/")


def object_path(rec: dict[str, Any]) -> str:
    rel = normalized_rel(rec["rel"])
    parent = rel.rsplit("/", 1)[0]
    frame = "." + parent.replace("/", ".")
    if rel.endswith("/$.yaml"):
        return frame
    return f"{frame}.{rec['name']}"


def frame_path(rec: dict[str, Any]) -> str:
    rel = normalized_rel(rec["rel"])
    parent = rel.rsplit("/", 1)[0]
    return "." + parent.replace("/", ".")


def scalar(value: Any) -> str | None:
    if value is None:
        return None
    text = str(value).strip()
    if "\n" in text:
        return None
    return text


def resolved_scalar(uuid: str, key: str, index: dict[str, dict[str, Any]]) -> dict[str, Any] | None:
    value, source, hops = resolve(uuid, key, index)
    value = scalar(value)
    if value is None:
        return None
    return {"value": value, "source": normalized_rel(source), "hops": hops}


def parse_successors(block: str | None) -> list[tuple[str, str]]:
    if not block:
        return []
    targets = re.findall(rf"(?im)^\s+\$Succ:\s*({GUID_RE})(?:\s+#.*)?\s*$", block)
    connectors = re.findall(rf"(?im)^\s+UUID:\s*({GUID_RE})(?:\s+#.*)?\s*$", block)
    return [(connectors[i].lower(), targets[i].lower()) for i in range(min(len(targets), len(connectors)))]


def control_values(uuid: str, index: dict[str, dict[str, Any]]) -> dict[str, dict[str, Any]]:
    keys: set[str] = set()
    for ancestor in chain(uuid, index):
        keys.update(key for key in ancestor["attrs"] if key.endswith("Ctrl"))
    result: dict[str, dict[str, Any]] = {}
    for key in sorted(keys):
        item = resolved_scalar(uuid, key, index)
        if item and item["value"].lower() not in EMPTY_VALUES:
            result[key] = item
    return result


def resolved_block(uuid: str, key: str, index: dict[str, dict[str, Any]]) -> dict[str, Any] | None:
    value, source, hops = resolve(uuid, key, index)
    if value is None:
        return None
    text = str(value).strip()
    if not text:
        return None
    return {"value": text, "source": normalized_rel(source), "hops": hops}


def embedded_mu_creations(uuid: str, index: dict[str, dict[str, Any]]) -> dict[str, Any] | None:
    paths: set[str] = set()
    sources: set[str] = set()
    for ancestor in chain(uuid, index):
        block = ancestor["attrs"].get("$CustomAttributes")
        if not block:
            continue
        found = re.findall(r"(?i)(\.[A-Za-z_][A-Za-z0-9_.]*)\.create\s*\(", str(block))
        if found:
            paths.update(found)
            sources.add(normalized_rel(ancestor["rel"]))
    if not paths:
        return None
    return {"mu_paths": sorted(paths), "sources": sorted(sources)}


def program_mu_creations(uuid: str, index: dict[str, dict[str, Any]]) -> dict[str, Any] | None:
    program, source, _hops = resolve(uuid, "Program", index)
    if not program:
        return None
    paths = set(re.findall(r"(?i)(\.[A-Za-z_][A-Za-z0-9_.]*)\.create\s*\(", str(program)))
    if not paths:
        return None
    return {
        "mu_paths": sorted(paths),
        "sources": [normalized_rel(source)] if source else [],
    }


def strongly_connected_components(
    nodes: set[str],
    connections: list[dict[str, str]],
) -> list[list[str]]:
    """Return deterministic cyclic SCCs for the visible material-flow graph."""
    graph: dict[str, list[str]] = {node: [] for node in nodes}
    self_loops: set[str] = set()
    for edge in connections:
        source = edge["source"]
        target = edge["target"]
        if source not in nodes or target not in nodes:
            continue
        graph[source].append(target)
        if source == target:
            self_loops.add(source)
    for targets in graph.values():
        targets.sort()

    next_index = 0
    indices: dict[str, int] = {}
    lowlinks: dict[str, int] = {}
    stack: list[str] = []
    on_stack: set[str] = set()
    components: list[list[str]] = []

    def visit(node: str) -> None:
        nonlocal next_index
        indices[node] = next_index
        lowlinks[node] = next_index
        next_index += 1
        stack.append(node)
        on_stack.add(node)

        for target in graph[node]:
            if target not in indices:
                visit(target)
                lowlinks[node] = min(lowlinks[node], lowlinks[target])
            elif target in on_stack:
                lowlinks[node] = min(lowlinks[node], indices[target])

        if lowlinks[node] != indices[node]:
            return
        component: list[str] = []
        while True:
            member = stack.pop()
            on_stack.remove(member)
            component.append(member)
            if member == node:
                break
        component.sort()
        if len(component) > 1 or component[0] in self_loops:
            components.append(component)

    for node in sorted(nodes):
        if node not in indices:
            visit(node)
    return sorted(components, key=lambda component: (-len(component), component))


def derive_mechanisms(
    objects: list[dict[str, Any]],
    connections: list[dict[str, str]],
) -> dict[str, Any]:
    """Derive conservative structural mechanisms without claiming runtime behavior."""
    visible_paths = {item["path"] for item in objects}
    carrier_sources: list[dict[str, Any]] = []
    for item in objects:
        if item["type"] != "Source":
            continue
        path_setting = item["settings"].get("Path", {}).get("value", "")
        mu_path = str(path_setting).strip().strip('"')
        if not any(token in mu_path.lower() for token in CARRIER_PATH_TOKENS):
            continue
        number = item["settings"].get("Number", {}).get("value")
        carrier_sources.append(
            {
                "path": item["path"],
                "mu_path": mu_path,
                "number": number,
                "finite": number not in (None, "-1"),
                "successors": [
                    edge["target"]
                    for edge in item["successors"]
                    if edge["target"] in visible_paths
                ],
            }
        )

    cycles: list[dict[str, Any]] = []
    for component in strongly_connected_components(visible_paths, connections):
        members = set(component)
        entries = [
            {"source": edge["source"], "target": edge["target"]}
            for edge in connections
            if edge["source"] not in members and edge["target"] in members
        ]
        exits = [
            {"source": edge["source"], "target": edge["target"]}
            for edge in connections
            if edge["source"] in members and edge["target"] not in members
        ]
        associated_sources = [
            source["path"]
            for source in carrier_sources
            if any(successor in members for successor in source["successors"])
        ]
        cycles.append(
            {
                "size": len(component),
                "nodes": component,
                "entries": sorted(entries, key=lambda edge: (edge["source"], edge["target"])),
                "exits": sorted(exits, key=lambda edge: (edge["source"], edge["target"])),
                "carrier_sources": associated_sources,
            }
        )

    track_transport = []
    objects_by_path = {item["path"]: item for item in objects}
    for item in objects:
        if item["type"] != "Track":
            continue
        created_paths: set[str] = set()
        creation_sources: set[str] = set()
        embedded = item.get("embedded_mu_creations")
        if embedded:
            created_paths.update(embedded["mu_paths"])
            creation_sources.update(embedded["sources"])
        for control in item["controls"].values():
            control_path = control["value"].strip().strip('"')
            method = objects_by_path.get(control_path)
            created = method.get("program_mu_creations") if method else None
            if created:
                created_paths.update(created["mu_paths"])
                creation_sources.update(created["sources"])
        track_transport.append(
            {
                "path": item["path"],
                "position": item["position"]["value"] if item["position"] else None,
                "length": item["settings"].get("Length", {}).get("value"),
                "curve_segments": item.get("geometry", {}).get("curve_segments"),
                "controls": {key: value["value"] for key, value in item["controls"].items()},
                "created_mu_paths": sorted(created_paths),
                "creation_sources": sorted(creation_sources),
            }
        )

    return {
        "carrier_sources": sorted(carrier_sources, key=lambda item: item["path"]),
        "cycles": cycles,
        "track_transport": sorted(track_transport, key=lambda item: item["path"]),
    }


def build_report(root: str, include_libraries: bool = False) -> dict[str, Any]:
    index = build_index(root)
    if not index:
        raise SystemExit(f"no objects with a UUID found under {root}")

    selected = {
        uuid: rec
        for uuid, rec in index.items()
        if include_libraries or is_model_record(rec)
    }
    paths = {uuid: object_path(rec) for uuid, rec in selected.items()}
    frames = {
        object_path(rec): rec
        for rec in selected.values()
        if os.path.basename(rec["rel"]) == "$.yaml"
    }

    connector_map: dict[str, dict[str, str]] = {}
    outgoing: dict[str, list[dict[str, str]]] = defaultdict(list)
    incoming: dict[str, list[dict[str, str]]] = defaultdict(list)
    warnings: list[str] = []

    for source_uuid, rec in selected.items():
        for connector, target_uuid in parse_successors(rec["attrs"].get("$Successors")):
            edge = {
                "connector": connector,
                "source_uuid": source_uuid,
                "source": paths[source_uuid],
                "target_uuid": target_uuid,
                "target": paths.get(target_uuid, f"<unresolved:{target_uuid}>")
            }
            if connector in connector_map:
                warnings.append(f"duplicate connector UUID {connector}")
            connector_map[connector] = edge
            outgoing[source_uuid].append(edge)
            incoming[target_uuid].append(edge)
            if target_uuid not in index:
                warnings.append(f"unresolved successor {target_uuid} from {paths[source_uuid]}")

    objects: list[dict[str, Any]] = []
    methods: list[dict[str, Any]] = []
    for uuid, rec in sorted(selected.items(), key=lambda item: paths[item[0]].lower()):
        if os.path.basename(rec["rel"]) == "$.yaml":
            continue
        origin = index.get(rec["origin"])
        if rec["origin"] and not origin:
            warnings.append(f"unresolved Origin {rec['origin']} for {paths[uuid]}")

        settings: dict[str, dict[str, Any]] = {}
        for key in SETTING_KEYS:
            item = resolved_scalar(uuid, key, index)
            if item is not None:
                settings[key] = item

        position = resolved_scalar(uuid, "Coordinate3D", index)
        controls = control_values(uuid, index)
        configuration: dict[str, dict[str, Any]] = {}
        for key in CONFIG_BLOCK_KEYS:
            value, source, hops = resolve(uuid, key, index)
            if value is not None:
                configuration[key] = {
                    "value": str(value).strip(),
                    "source": normalized_rel(source),
                    "hops": hops,
                }
        curve_segments = resolved_block(uuid, "$CurveSegments", index)
        geometry = {"curve_segments": curve_segments} if curve_segments else {}
        creations = embedded_mu_creations(uuid, index)
        method_creations = program_mu_creations(uuid, index) if rec["type"] == "Method" else None
        item = {
            "path": paths[uuid],
            "frame": frame_path(rec),
            "name": rec["name"],
            "type": rec["type"] or "Unknown",
            "file": normalized_rel(rec["rel"]),
            "uuid": uuid,
            "origin": rec["origin"],
            "origin_name": origin["name"] if origin else None,
            "position": position,
            "settings": settings,
            "controls": controls,
            "configuration": configuration,
            "geometry": geometry,
            "embedded_mu_creations": creations,
            "program_mu_creations": method_creations,
            "successors": outgoing.get(uuid, []),
            "predecessors": incoming.get(uuid, []),
        }
        objects.append(item)

        if rec["type"] == "Method":
            program, source, hops = resolve(uuid, "Program", index)
            if program is None:
                warnings.append(f"Method has no resolved Program: {paths[uuid]}")
                line_count = 0
            else:
                line_count = max(0, len(str(program).splitlines()) - 1)
            methods.append({
                "path": paths[uuid],
                "program_source": normalized_rel(source) if source else None,
                "inherited_hops": hops,
                "line_count": line_count,
            })

    objects_by_frame: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for item in objects:
        objects_by_frame[item["frame"]].append(item)

    type_counts = Counter(item["type"] for item in objects)
    report = {
        "model": os.path.basename(root),
        "root": os.path.abspath(root),
        "scope": "all objects" if include_libraries else "Models tree",
        "summary": {
            "indexed_objects": len(index),
            "reported_objects": len(objects),
            "frames": len(frames),
            "connections": len(connector_map),
            "methods": len(methods),
            "types": dict(sorted(type_counts.items())),
        },
        "frames": [
            {
                "path": path,
                "file": normalized_rel(rec["rel"]),
                "direct_objects": len(objects_by_frame.get(path, [])),
                "axes_origin": resolved_scalar(rec["attrs"]["UUID"], "AxesOrigin", index),
            }
            for path, rec in sorted(frames.items())
        ],
        "objects": objects,
        "connections": sorted(connector_map.values(), key=lambda edge: (edge["source"], edge["target"])),
        "methods": methods,
        "warnings": sorted(set(warnings)),
    }
    report["mechanisms"] = derive_mechanisms(report["objects"], report["connections"])
    return report


def filter_report(
    report: dict[str, Any],
    frame: str | None = None,
    recursive: bool = False,
    types: set[str] | None = None,
) -> dict[str, Any]:
    if frame and not frame.startswith("."):
        frame = "." + frame

    def in_frame(item: dict[str, Any]) -> bool:
        if not frame:
            return True
        item_frame = item["frame"]
        return item_frame == frame or (recursive and item_frame.startswith(frame + "."))

    objects = [
        item
        for item in report["objects"]
        if in_frame(item) and (not types or item["type"] in types)
    ]
    visible_paths = {item["path"] for item in objects}
    connections = [
        edge
        for edge in report["connections"]
        if edge["source"] in visible_paths and edge["target"] in visible_paths
    ]
    methods = [item for item in report["methods"] if item["path"] in visible_paths]

    frame_paths = {item["frame"] for item in objects}
    frames = []
    for item in report["frames"]:
        path = item["path"]
        if path not in frame_paths and not any(child.startswith(path + ".") for child in frame_paths):
            continue
        frames.append(
            {
                **item,
                "direct_objects": sum(1 for obj in objects if obj["frame"] == path),
            }
        )

    type_counts = Counter(item["type"] for item in objects)
    report["objects"] = objects
    report["connections"] = connections
    report["methods"] = methods
    report["frames"] = frames
    report["filters"] = {
        "frame": frame,
        "recursive": recursive,
        "types": sorted(types) if types else None,
    }
    report["scope"] = "filtered " + report["scope"]
    report["summary"].update(
        {
            "reported_objects": len(objects),
            "frames": len(frames),
            "connections": len(connections),
            "methods": len(methods),
            "types": dict(sorted(type_counts.items())),
        }
    )
    report["mechanisms"] = derive_mechanisms(objects, connections)
    return report


def md_escape(value: Any) -> str:
    return str(value).replace("|", "\\|").replace("\n", " ")


def markdown(report: dict[str, Any]) -> str:
    summary = report["summary"]
    lines = [
        f"# Model structure: {report['model']}",
        "",
        "Static `.psfm` analysis. Confirm runtime behavior and KPIs over COM before editing conclusions are treated as proven.",
        "",
        "## Summary",
        "",
        f"- Scope: {report['scope']}",
        f"- Indexed objects: {summary['indexed_objects']}",
        f"- Reported objects: {summary['reported_objects']}",
        f"- Frames: {summary['frames']}",
        f"- Connections: {summary['connections']}",
        f"- Methods: {summary['methods']}",
        "",
        "### Object types",
        "",
        "| Type | Count |",
        "|------|------:|",
    ]
    lines.extend(f"| {md_escape(kind)} | {count} |" for kind, count in summary["types"].items())

    mechanisms = report["mechanisms"]
    lines.extend(["", "## Structurally detected mechanisms", ""])
    if mechanisms["carrier_sources"]:
        lines.extend([
            "### Carrier or fixture sources",
            "",
            "| Source | MU path | Quantity | Finite | Visible successors |",
            "|--------|---------|---------:|:------:|--------------------|",
        ])
        for source in mechanisms["carrier_sources"]:
            successors = ", ".join(source["successors"]) or "-"
            lines.append(
                f"| `{md_escape(source['path'])}` | `{md_escape(source['mu_path'])}` | "
                f"{md_escape(source['number'] if source['number'] is not None else '-')} | "
                f"{'yes' if source['finite'] else 'no'} | {md_escape(successors)} |"
            )
    else:
        lines.append("- No Source with a carrier-, pallet-, container-, or fixture-like MU path was detected.")

    lines.extend(["", "### Material-flow cycles", ""])
    if mechanisms["cycles"]:
        lines.extend([
            "| Size | Nodes | External entries | External exits | Carrier sources entering cycle |",
            "|-----:|-------|------------------|----------------|--------------------------------|",
        ])
        for cycle in mechanisms["cycles"]:
            nodes = ", ".join(cycle["nodes"])
            entries = ", ".join(f"{edge['source']} -> {edge['target']}" for edge in cycle["entries"]) or "-"
            exits = ", ".join(f"{edge['source']} -> {edge['target']}" for edge in cycle["exits"]) or "-"
            sources = ", ".join(cycle["carrier_sources"]) or "-"
            lines.append(
                f"| {cycle['size']} | {md_escape(nodes)} | {md_escape(entries)} | "
                f"{md_escape(exits)} | {md_escape(sources)} |"
            )
    else:
        lines.append("- No directed material-flow cycle was detected in the selected scope.")

    lines.extend(["", "### Track and embedded transporter mechanisms", ""])
    if mechanisms["track_transport"]:
        lines.extend([
            "| Track | Position | Length | Curve source | Created MUs | Controls |",
            "|-------|----------|-------:|--------------|-------------|----------|",
        ])
        for track in mechanisms["track_transport"]:
            curve = track["curve_segments"]
            curve_source = curve["source"] if curve else "-"
            created = ", ".join(track["created_mu_paths"]) or "-"
            controls = ", ".join(f"{key}={value}" for key, value in track["controls"].items()) or "-"
            lines.append(
                f"| `{md_escape(track['path'])}` | {md_escape(track['position'] or '-')} | "
                f"{md_escape(track['length'] or '-')} | `{md_escape(curve_source)}` | "
                f"{md_escape(created)} | {md_escape(controls)} |"
            )
    else:
        lines.append("- No Track objects were detected in the selected scope.")

    lines.extend([
        "",
        "These are graph and configuration findings only. Sensors, controls, and COM runtime tests are still required to prove loading, unloading, and recirculation behavior.",
    ])

    lines.extend(["", "## Frame tree", ""])
    for frame in report["frames"]:
        depth = max(0, frame["path"].count(".") - 1)
        axes = frame["axes_origin"]["value"] if frame.get("axes_origin") else "-"
        lines.append(
            f"{'  ' * depth}- `{frame['path']}` — {frame['direct_objects']} direct object(s), "
            f"AxesOrigin={axes}"
        )

    by_frame: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for item in report["objects"]:
        by_frame[item["frame"]].append(item)
    for frame, items in sorted(by_frame.items()):
        lines.extend([
            "",
            f"## Frame `{frame}`",
            "",
            "| Object | Type | Position | Key settings | Config blocks | Controls | Successors |",
            "|--------|------|----------|--------------|---------------|----------|------------|",
        ])
        for item in items:
            position = item["position"]["value"] if item["position"] else "-"
            settings = ", ".join(f"{key}={value['value']}" for key, value in item["settings"].items()) or "-"
            configuration = ", ".join(item["configuration"]) or "-"
            controls = ", ".join(f"{key}={value['value']}" for key, value in item["controls"].items()) or "-"
            successors = ", ".join(edge["target"] for edge in item["successors"]) or "-"
            lines.append(
                f"| `{md_escape(item['path'])}` | {md_escape(item['type'])} | "
                f"{md_escape(position)} | {md_escape(settings)} | {md_escape(configuration)} | "
                f"{md_escape(controls)} | {md_escape(successors)} |"
            )

    lines.extend([
        "",
        "## Methods",
        "",
        "| Method | Program source | Inherited hops | Lines |",
        "|--------|----------------|---------------:|------:|",
    ])
    for item in report["methods"]:
        lines.append(
            f"| `{md_escape(item['path'])}` | `{md_escape(item['program_source'] or '-')}` | "
            f"{item['inherited_hops']} | {item['line_count']} |"
        )

    lines.extend(["", "## Analysis warnings", ""])
    if report["warnings"]:
        lines.extend(f"- {warning}" for warning in report["warnings"])
    else:
        lines.append("- None.")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description="Analyze a Plant Simulation .psfm model structure.")
    parser.add_argument("model", help=".psfm folder or its $.spp entry point")
    parser.add_argument("--format", choices=("markdown", "json"), default="markdown")
    parser.add_argument("--output", help="write the report to this file instead of stdout")
    parser.add_argument("--include-libraries", action="store_true", help="report class libraries as well as Models/")
    parser.add_argument("--frame", help="report objects directly inside this frame path")
    parser.add_argument("--recursive", action="store_true", help="include descendant frames; requires --frame")
    type_group = parser.add_mutually_exclusive_group()
    type_group.add_argument("--business-only", action="store_true", help="show production-flow and resource objects only")
    type_group.add_argument("--types", help="comma-separated InternalClassType filter")
    args = parser.parse_args()
    if args.recursive and not args.frame:
        parser.error("--recursive requires --frame")

    root = find_model_root(args.model)
    report = build_report(root, include_libraries=args.include_libraries)
    types = BUSINESS_TYPES if args.business_only else None
    if args.types:
        types = {item.strip() for item in args.types.split(",") if item.strip()}
        if not types:
            parser.error("--types must contain at least one InternalClassType")
    if args.frame or types:
        report = filter_report(report, frame=args.frame, recursive=args.recursive, types=types)
        if not report["objects"]:
            raise SystemExit("no objects match the requested analysis filters")
    output = json.dumps(report, ensure_ascii=False, indent=2) + "\n" if args.format == "json" else markdown(report)
    if args.output:
        Path(args.output).write_text(output, encoding="utf-8")
        print(f"wrote {args.output}")
    else:
        print(output, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
