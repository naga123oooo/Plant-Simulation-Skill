#!/usr/bin/env python3
"""Resolve a Plant Simulation object's *effective* attributes by walking its Origin chain.

Why this exists
---------------
A `.psfm` model is an **inheritance graph, not a flat snapshot**. Every object's
`Origin:` points to its parent class, and an object's YAML stores **only the attributes
explicitly set on it** (copy-on-write / delta storage). So a live frame object can omit
*any* attribute and inherit it from an ancestor -- this applies to geometry
(`Coordinate3D`, `$CurveSegments`) but **equally to method bodies (`Program:`), table
contents (`$Data:`), `ProcTime`, controls, etc.** To read or replicate a model you must
resolve the inheritance chain for whatever attribute you care about, not just read the
live instance file.

This tool indexes every object by UUID, then walks `Origin -> parent.UUID` to find the
nearest ancestor that *defines* a requested attribute, and reports the resolved value +
where it came from. Pure stdlib (no pywin32 / COM).

Usage
-----
  # one object: chain + resolved geometry, and (for Method/DataTable) Program / $Data
  python resolve_inherited.py "<model.psfm>" --object MS1
  python resolve_inherited.py "<model.psfm>" --object QualityCheck     # a Method -> Program
  python resolve_inherited.py "<model.psfm>" --object Orders           # a DataTable -> $Data

  # resolve ANY attribute by name (scalar or block)
  python resolve_inherited.py "<model.psfm>" --object MS1 --attr ProcTime
  python resolve_inherited.py "<model.psfm>" --frame Assembly1 --attr Program   # who defines it

  # material-flow layout table / paste-ready geometry for a frame
  python resolve_inherited.py "<model.psfm>" --frame Assembly1 --mf
  python resolve_inherited.py "<model.psfm>" --frame Assembly1 --mf --emit

  # audit: every object in the model whose <attr> is INHERITED (not stored locally)
  python resolve_inherited.py "<model.psfm>" --inherited Program

The model path may be the `.psfm` folder OR its `$.spp` sentinel inside it.
"""
from __future__ import annotations
import argparse
import os
import re

# huge serialized blocks we never need -- consume but don't store (saves memory)
SKIP_BLOCKS = {"$IconArray", "$IconAttributes"}
# Plant-generated YAML is mostly identifier-like keys, but the complete 3D state is
# stored under the legal top-level key `3D:`. Keep the parser deliberately narrow
# while admitting that numeric-leading key; otherwise every 3D block disappears from
# inheritance resolution and downstream analysis without an error.
KEY_RE = re.compile(r"^(\$?(?:[A-Za-z][\w]*|3D)):(.*)$")
NESTED_KEY_RE = re.compile(r"^ (\$?[A-Za-z][\w]*):(.*)$")

MF_TYPES = {"Source", "Station", "Conveyor", "Buffer", "AssemblyStation",
            "DismantleStation", "ParallelStation", "Drain", "FlowControl",
            "PickAndPlace", "Sorter", "Store", "Track", "TwoLaneTrack",
            "Turnplate", "Turntable", "Converter", "AngularConverter", "Cycle",
            "Interface", "Line", "PlaceBuffer"}


def find_model_root(path: str) -> str:
    path = os.path.abspath(path)
    if os.path.isfile(path):
        path = os.path.dirname(path)
    if not os.path.isdir(path):
        raise SystemExit(f"not a folder: {path}")
    return path


def parse_yaml(filepath: str) -> dict:
    """Capture every top-level key -> its block. Single-line keys store the scalar value;
    multi-line keys store the full block text (key line + indented/list continuation)."""
    out: dict = {}
    try:
        with open(filepath, "r", encoding="utf-8", errors="replace") as fh:
            lines = fh.read().splitlines()
    except OSError:
        return out
    i, n = 0, len(lines)
    while i < n:
        m = KEY_RE.match(lines[i])
        if not m:
            i += 1
            continue
        key = m.group(1)
        block = [lines[i]]
        j = i + 1
        # A scalar remains one line. Once an indented/list continuation begins, retain
        # blank lines inside the block until the next top-level key. SimTalk Program
        # bodies commonly contain blank lines; stopping there silently truncated the
        # method and hid dependencies below the first declaration section.
        has_continuation = j < n and lines[j][:1] in (" ", "\t", "-")
        if has_continuation:
            while j < n:
                if KEY_RE.match(lines[j]):
                    break
                if lines[j] == "" or lines[j][:1] in (" ", "\t", "-"):
                    block.append(lines[j])
                    j += 1
                    continue
                break
        if key not in SKIP_BLOCKS:
            if len(block) == 1:
                out[key] = lines[i].split(":", 1)[1].strip()      # scalar value
            else:
                out[key] = "\n".join(block)                       # full block
        i = j
    return out


def build_index(root: str) -> dict:
    index = {}
    for dirpath, _d, files in os.walk(root):
        for fn in files:
            if not fn.endswith(".yaml"):
                continue
            fp = os.path.join(dirpath, fn)
            attrs = parse_yaml(fp)
            uuid = attrs.get("UUID")
            if not uuid:
                continue
            index[uuid] = {
                "file": fp,
                "rel": os.path.relpath(fp, root),
                "name": attrs.get("Name") or os.path.splitext(fn)[0],
                "type": attrs.get("InternalClassType", ""),
                "origin": attrs.get("Origin"),
                "attrs": attrs,
            }
    return index


def resolve(uuid: str, key: str, index: dict):
    """Walk Origin chain until `key` is defined. Return (value/block, source_rel, hops)."""
    seen = set()
    hops = 0
    cur = uuid
    while cur and cur in index and cur not in seen:
        seen.add(cur)
        rec = index[cur]
        if key in rec["attrs"]:
            return rec["attrs"][key], rec["rel"], hops
        cur = rec["origin"]
        hops += 1
    return None, None, hops


def parse_nested_block(block: str | None) -> dict[str, str]:
    """Parse one-space child keys from a captured top-level block.

    Plant's `3D:` mapping is inherited property by property: a live object can store
    only `VisibleGraphicGroups` while inheriting `Poses`, `$Objects`, or
    `MUAnimations` from its class. Treating the complete `3D:` text as one scalar
    loses those inherited children. Returned block values omit the child key line.
    """
    if not block or "\n" not in str(block):
        return {}
    lines = str(block).splitlines()[1:]
    out: dict[str, str] = {}
    i = 0
    while i < len(lines):
        match = NESTED_KEY_RE.match(lines[i])
        if not match:
            i += 1
            continue
        key = match.group(1)
        scalar_value = match.group(2).strip()
        j = i + 1
        continuation: list[str] = []
        while j < len(lines) and not NESTED_KEY_RE.match(lines[j]):
            continuation.append(lines[j])
            j += 1
        if scalar_value:
            out[key] = scalar_value
        else:
            out[key] = "\n".join(continuation).rstrip()
        i = j
    return out


def resolve_nested(uuid: str, block_key: str, child_key: str, index: dict):
    """Resolve a child mapping value independently through the Origin chain."""
    seen = set()
    hops = 0
    cur = uuid
    while cur and cur in index and cur not in seen:
        seen.add(cur)
        rec = index[cur]
        children = parse_nested_block(rec["attrs"].get(block_key))
        if child_key in children:
            return children[child_key], rec["rel"], hops
        cur = rec["origin"]
        hops += 1
    return None, None, hops


def nested_keys(uuid: str, block_key: str, index: dict) -> set[str]:
    """Return every child key visible across an inherited mapping block."""
    keys: set[str] = set()
    for rec in chain(uuid, index):
        keys.update(parse_nested_block(rec["attrs"].get(block_key)))
    return keys


def chain(uuid: str, index: dict):
    out, seen, cur = [], set(), uuid
    while cur and cur in index and cur not in seen:
        seen.add(cur)
        out.append(index[cur])
        cur = index[cur]["origin"]
    return out


def frame_objects(index, frame, mf_only=False):
    picks = []
    for uuid, rec in index.items():
        rel = rec["rel"]
        if os.path.basename(rel) == "$.yaml":
            continue
        parts = rel.split(os.sep)
        parent = os.path.basename(os.path.dirname(rel))
        if frame:
            if parent != frame:
                continue
        elif "Models" not in parts:
            continue
        if mf_only and rec["type"] not in MF_TYPES:
            continue
        picks.append((uuid, rec))
    picks.sort(key=lambda kv: kv[1]["name"].lower())
    return picks


def _src(hops, rel):
    return "self" if hops == 0 else f"inherited <-{hops}: {rel}"


def print_block(value):
    for ln in value.splitlines():
        print("  " + ln)


def cmd_object(target_rec, target_uuid, index, attr):
    rec = target_rec
    print(f"\n{rec['name']}  ({rec['type']})  UUID={target_uuid}")
    print("Origin chain (child -> ancestor):")
    for depth, c in enumerate(chain(target_uuid, index)):
        keys = [k for k in ("Coordinate3D", "Length", "ObjectAngle", "$CurveSegments",
                            "Program", "$Data", "ProcTime") if k in c["attrs"]]
        tag = ("  defines: " + ", ".join(keys)) if keys else ""
        print(f"  {'  ' * depth}{'^-- ' if depth else ''}{c['rel']}{tag}")

    if attr:
        if "." in attr:
            block_key, child_key = attr.split(".", 1)
            v, src, hops = resolve_nested(target_uuid, block_key, child_key, index)
        else:
            v, src, hops = resolve(target_uuid, attr, index)
        print(f"\n{attr}:  [{_src(hops, src) if v is not None else 'NOT DEFINED anywhere in chain'}]")
        if v is not None:
            print_block(v) if "\n" in v else print("  " + v)
        return

    print("\nResolved geometry:")
    for k in ("Coordinate3D", "Length", "ObjectAngle"):
        v, src, hops = resolve(target_uuid, k, index)
        if v is not None:
            print(f"  {k}: {v}   [{_src(hops, src)}]")
    cv, src, hops = resolve(target_uuid, "$CurveSegments", index)
    if cv is not None:
        print(f"  [$CurveSegments {_src(hops, src)}]")
        print_block(cv)
    # method body / table data follow the same inheritance rule
    if rec["type"] == "Method":
        v, src, hops = resolve(target_uuid, "Program", index)
        print(f"\nProgram:  [{_src(hops, src) if v is not None else 'none'}]")
        if v is not None:
            print_block(v)
    if rec["type"] in ("DataTable", "Table"):
        v, src, hops = resolve(target_uuid, "$Data", index)
        print(f"\n$Data:  [{_src(hops, src) if v is not None else 'none'}]")
        if v is not None:
            lines = v.splitlines()
            print_block("\n".join(lines[:12]) + ("\n  ...(+%d lines)" % (len(lines) - 12) if len(lines) > 12 else ""))


def main():
    ap = argparse.ArgumentParser(description="Resolve effective attributes via the Origin chain.")
    ap.add_argument("model", help="path to the .psfm folder (or its $.spp)")
    ap.add_argument("--frame", help="restrict to objects directly in this frame folder")
    ap.add_argument("--object", help="resolve ONE object by Name or UUID (chain + geometry + Program/$Data)")
    ap.add_argument("--attr", help="resolve this specific attribute (e.g. Program, $Data, ProcTime)")
    ap.add_argument("--inherited", metavar="ATTR",
                    help="list every object whose ATTR is defined but INHERITED (not stored locally)")
    ap.add_argument("--mf", action="store_true", help="restrict to material-flow object types")
    ap.add_argument("--emit", action="store_true", help="paste-ready Coordinate3D/Length/ObjectAngle/$CurveSegments")
    args = ap.parse_args()

    root = find_model_root(args.model)
    index = build_index(root)
    if not index:
        raise SystemExit("no objects with a UUID found under " + root)
    import sys
    print(f"# indexed {len(index)} objects from {os.path.basename(root)}", file=sys.stderr)

    # audit mode: who inherits ATTR
    if args.inherited:
        key = args.inherited
        rows = []
        for uuid, rec in index.items():
            if key in rec["attrs"]:
                continue                                   # stored locally -> not inherited
            v, src, hops = resolve(uuid, key, index)
            if v is not None:
                rows.append((rec["name"], rec["type"], hops, src))
        rows.sort(key=lambda r: (r[1], r[0].lower()))
        print(f"{'name':<22}{'type':<18}{'hops':>5}  defined-at")
        print("-" * 90)
        for nm, ty, hops, src in rows:
            print(f"{nm:<22}{ty:<18}{hops:>5}  {src}")
        print(f"\n# {len(rows)} objects inherit '{key}' from an ancestor (it is absent in their own YAML)")
        return

    if args.object:
        target = args.object if args.object in index else None
        if not target:
            for uuid, rec in index.items():
                if rec["name"].lower() == args.object.lower():
                    target = uuid
                    break
        if not target:
            raise SystemExit(f"object not found: {args.object}")
        cmd_object(index[target], target, index, args.attr)
        return

    picks = frame_objects(index, args.frame, mf_only=args.mf)
    if not picks:
        raise SystemExit("no frame objects matched (try --frame <FolderName>)")

    # --attr table over a frame: where is it defined for each object?
    if args.attr and not args.emit:
        print(f"{'name':<18}{'type':<18}{'attr-source':<10}  defined-at")
        print("-" * 96)
        for uuid, rec in picks:
            v, src, hops = resolve(uuid, args.attr, index)
            where = "-" if v is None else ("self" if hops == 0 else "inherited")
            print(f"{rec['name']:<18}{rec['type']:<18}{where:<10}  {('-' if v is None else (src if hops else 'self'))}")
        return

    if args.emit:
        for uuid, rec in picks:
            coord, _, _ = resolve(uuid, "Coordinate3D", index)
            print(f"# {rec['name']}  ({rec['type']})")
            print(f"Coordinate3D: {coord if coord else '[0,0,0]'}")
            for k in ("Length", "ObjectAngle"):
                v, _, _ = resolve(uuid, k, index)
                if v is not None:
                    print(f"{k}: {v}")
            cv, _, _ = resolve(uuid, "$CurveSegments", index)
            if cv is not None:
                print(cv)
            print()
        return

    print(f"{'name':<16}{'type':<18}{'Coordinate3D':<18}{'len':>7} {'ang':>4}  curve  coord-source")
    print("-" * 96)
    for uuid, rec in picks:
        coord, csrc, chops = resolve(uuid, "Coordinate3D", index)
        length, _, _ = resolve(uuid, "Length", index)
        angle, _, _ = resolve(uuid, "ObjectAngle", index)
        curve, _, _ = resolve(uuid, "$CurveSegments", index)
        try:
            length_disp = f"{float(length):.2f}" if length is not None else "-"
        except ValueError:
            length_disp = length
        src = "self" if (coord is not None and chops == 0) else (csrc or "-")
        print(f"{rec['name']:<16}{rec['type']:<18}{(coord or '-'):<18}"
              f"{length_disp:>7} {(angle or '-'):>4}  {'yes' if curve else ' - '}   {src}")


if __name__ == "__main__":
    main()
