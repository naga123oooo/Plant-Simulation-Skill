# ModelSyncCopy

Clone a whole Plant Simulation **frame** (and everything inside it) within one model or
**across two `.spp` instances** over a TCP **socket**. Part of the Model Assistant library.

Author: ModelSyncCopy (Plant Simulation 2404). Verified via COM (`scripts/*.ps1`).

## What it does

Recursively serializes a *source frame* into a single string (header **`MSCF`**) and rebuilds it
under a *target parent* — locally (Copy → Paste) or over a socket (Send → receive). The clone
appears as `<TargetParent>.<SourceName>`. **Pure string serialization** for everything except
dialogs (no `loadObject`, no shared files).

### What gets copied

| Record | Node | Carried |
|--------|------|---------|
| `O` / `P` | material-flow objects | class path, name, `Coordinate3D`, **all scalar attributes** (incl. `ObjectAngle` rotation) |
| `W` | object reference attrs | **control methods** (`EntranceCtrl`/`ExitCtrl`/`FailCtrl`/…) and **object references** (observers/sensors/links), **rebased** to the cloned target when it lives inside the copied tree |
| `C` | connectors | rebuilt from successor links among copied siblings |
| `M` | methods | coordinates + full `.Program` source |
| `V` | variables | coordinates + DataType + value (value read safely — json/object vars don't abort) |
| `T`/`D`/`K` | data tables | structure (DataType, index activation, MaxXDim, per-column types) + cells |
| `Q` | PythonModule | class path + coordinates + `PythonCode` source |
| `Y` | dialogs | source library path; receiver clones via `duplicate` (callback + all elements) |
| `F` | sub-frames | recursion |
| `G`/`A` | frame itself | control-method strings (`OpenCtrl`…) + custom-attr methods (`OnOpen`/`OnCreate`) |

Comments and connectors are skipped in the per-node attribute pass (they have no `NumSucc`).

## Objects in this module

| Object | Type | Purpose |
|--------|------|---------|
| `SourcePath` / `TargetPath` | Variable(string) | source frame / **target parent** |
| `ServerHost` / `ServerPort` | Variable | socket host (default `127.0.0.1`) / port (default `30010`) |
| `OnCollision` | Variable(string) | `overwrite` (default) / `rename` / `skip` when the target name exists |
| `ChunkSize` | Variable(integer) | max chars per socket write (default 100000); larger payloads stream |
| `RxBuffer` | Variable(string) | reassembly buffer for chunked (`MSCL`) payloads |
| `LastError` / `LastSummary` | Variable(string) | status + `[obj meth var tab dlg conn missing]` counts |
| `LastPayload` / `TmpStr` | Variable(string) | last payload / scratch for safe applies |
| `SocketServer` / `SocketClient` | Socket | server (receiver) / client (sender); server callback → `M_OnReceive` |
| `M_BuildFrame` → `M_BuildNodes` (+`M_FrameMeta`) | Method→string | serialize a frame (`MSCF`) |
| `M_ApplyFrame(payload, destParent)` | Method→object | rebuild a frame; honors `OnCollision`, tallies `LastSummary` |
| `M_ReadAttr(objPath, name)` | Method→string | safe attribute read (never aborts the build) |
| `M_SetParam` / `M_FindByName` / `M_Split` / `M_SkipNode` / `M_SkipAttr` | Method | apply/serialize helpers |
| `M_Copy` / `M_Paste` | Method | local clone using SourcePath / TargetPath |
| `M_Send` / `M_StartServer` / `M_StartClient` / `M_Stop` | Method | socket lifecycle + send |
| `M_OnReceive(channelNo, message)` | Method | socket receive handler (reassembles + applies) |

## Usage

**Local (one model):**
```
.ModelAssistants.ModelSyncCopy.SourcePath := ".ModelAssistants.Namer"
.ModelAssistants.ModelSyncCopy.TargetPath := ".Models.Model"      -- PARENT
.ModelAssistants.ModelSyncCopy.M_Copy
.ModelAssistants.ModelSyncCopy.M_Paste                            -- -> .Models.Model.Namer
```

**Across two instances** — receiver:
```
.ModelAssistants.ModelSyncCopy.TargetPath := ".Models.Model"
.ModelAssistants.ModelSyncCopy.ServerPort := 30010
.ModelAssistants.ModelSyncCopy.M_StartServer
```
sender:
```
.ModelAssistants.ModelSyncCopy.SourcePath := ".ModelAssistants.Namer"
.ModelAssistants.ModelSyncCopy.ServerHost := "127.0.0.1"   -- or the receiver's IP
.ModelAssistants.ModelSyncCopy.ServerPort := 30010
.ModelAssistants.ModelSyncCopy.M_StartClient
.ModelAssistants.ModelSyncCopy.M_Send
```
The receiver's `SocketServer` callback fires `M_OnReceive`, which reassembles any chunks and
rebuilds the frame under `TargetPath`. Read `LastError` / `LastSummary` on the receiver.

Double-clicking `ModelSyncCopy` in the class library opens its dialog (`OpenCtrl: self.OnOpen`).

## Reliability

- **Collision policy** (`OnCollision`): `overwrite` (default) / `rename` (→ `<name>_1`) / `skip`.
- **Missing class on receiver:** an object whose class path doesn't resolve is skipped + counted
  (`missing=` in `LastSummary`), not fatal — the rest of the frame still builds.
- **Resilient build:** any single throwing node/attribute (e.g. a json-valued variable, a
  PythonModule with no `NumSucc`) is skipped rather than discarding the whole payload.
- **Chunked socket transfer:** payloads over `ChunkSize` are sent as a **length-prefixed stream**
  (`MSCL|len|payload`); the receiver accumulates in `RxBuffer` until complete — robust to TCP
  coalescing/splitting.

## Cross-version copy (different Plant Simulation versions)

ModelSyncCopy is designed to copy between **different Plant Simulation versions**. The string
serialization is inherently version-tolerant: objects are rebuilt by class derivation and each
attribute is set inside `executeSilent`, so an attribute (or class) that doesn't exist in the
**target** version is **skipped harmlessly** rather than failing. The `MSCF` header carries the
**source `version`** (e.g. `24004012` = 24.4); the receiver compares it to its own `version`.

**Dialogs are version-gated.** A dialog is reconstructed (via `duplicate`) only when
**target version ≥ source version**; when the target is **older** than the source it is **skipped
and reported** (`dialog-skipped(vSRC>vTGT)`), because a lower Plant cannot safely accept a
higher-version dialog object. See `scripts/test_version_gate.ps1`.

**Why dialogs can't be byte-transferred:** `writeObject` only saves whole **top-level class-library
objects** (assistant frames); a model frame, a model line, or an individual dialog **cannot** be
`writeObject`'d ("Only objects contained in the class library can be saved"). So `loadObject`-based
transfer does **not** apply to model frames/lines or to lone dialogs — the string-serialization
clone (plus the dialog version-gate) is the mechanism. For a whole **assistant** (a class-library
object) full-fidelity transfer incl. dialog, `writeObject`→`loadObjectAs` works but restores the
object to its **library path** (not a chosen parent).

## Scope / limitations

- Both instances must have the **same object libraries loaded** so class paths
  (`.MaterialFlow.Station`, `.…InformationFlow.PythonModule`) and **dialog source paths** resolve
  on the receiver. If the receiver lacks the source library, dialogs are skipped (rest rebuilds).
- Names must be unique under the target parent (`overwrite`/`rename`/`skip` handle the root).
- **Not yet copied:** connector routing bend-points (`CornerPointsArray`, cosmetic), object
  3D icons, MUs, and nested table/list/object-valued attribute *values*.
- **Security:** copying an assistant copies its source faithfully — including any secrets embedded
  in method/Python source (e.g. AIBot's `PythonCode` holds a hardcoded API key). Externalize
  secrets at the source before sharing copies.

## Dialog

`DialogModelSyncCopy` exposes Source/Target paths, Server Host/Port, **On collision**, the
**Copy/Paste** + **Start Server/Client/Send/Stop** buttons, and a Status line. Open with
`.ModelAssistants.ModelSyncCopy.DialogModelSyncCopy.Open`. Full EN/中文 usage:
`docs/ModelSyncCopy_操作说明书.md`.

## Tested (COM `Tecnomatix.PlantSimulation.RemoteControl.24.4`)

Full suite (`scripts/*.ps1`), all PASS:
`com_validate`, `test_modelsynccopy`, `test_socket_loopback`, `test_two_instance_socket`
(objects + method + table + rotation), `test_classassistant_copy`, `test_dialog_transfer`,
`test_collisions`, `test_missing_class`, `test_large_payload` (chunked), `test_object_coverage`
(AIBot incl. PythonModule), `test_two_instance_assistant` (Namer + dialog over socket),
`test_all_assistants`. Phase-0 spikes: `scripts/spike_*.ps1`.
