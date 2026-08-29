# Model Assistant Tools: Capabilities, Boundaries, and Verification

Use this reference when inspecting, invoking, migrating, or extending a Plant
Simulation Model Assistants library. Treat assistants as optional runtime tools,
not as a substitute for direct `.psfm` analysis and COM validation.

## Contents

1. [Operating policy](#operating-policy)
2. [Capability map](#capability-map)
3. [Verified invocation patterns](#verified-invocation-patterns)
4. [Tool-specific boundaries](#tool-specific-boundaries)
5. [Validation matrix](#validation-matrix)

## Operating policy

Classify an assistant before calling it:

| Class | Meaning | Default action |
|---|---|---|
| Read-only | Inspects objects or builds a candidate list | Call after path/type checks |
| Runtime mutation | Creates, renames, replaces, or edits objects in the loaded model | Use a disposable load, assert the side effect, then close without saving |
| Persistent/destructive | Saves files, deletes/rebuilds folders, encrypts code, or overwrites targets | Require explicit user authorization, backup/version control, and a rollback plan |
| External/interactive | Uses network, Python DLLs, dialogs, sockets, or active 3D | Verify dependencies and do not assume headless compatibility |

For every runtime mutation:

1. Analyze the target frame and inheritance before changing it.
2. Confirm every target path and class over COM.
3. Prefer candidate discovery or a dry run before applying changes.
4. Functionally assert object count, names/types, coordinates, references, and
   controls affected by the operation.
5. Close the diagnostic model without saving unless persistence was explicitly
   requested.

Never auto-run `AutoSave`, `FrameEncrypt`, `ClassAssistant.AutoSorter`, AIBot
network calls, or global user-menu injection.

## Capability map

The verified 2404 fixture contains ten user-facing assistants plus a launcher.

| Tool | Purpose | Automation value | Default status |
|---|---|---:|---|
| `Namer` | Order selected objects and assign collision-safe sequential names | High | Approved with assertions |
| `QuickArrayTool` | Derive an XYZ grid of class instances using configurable loop order | High | Approved with assertions |
| `ClassAssistant` | Scaffold model/library folder structures and selected base objects | High | Scaffold only; sorter restricted |
| `FrameReplacer` | Find instances by class/type and replace selected candidates | High | Preview + explicit apply |
| `ClassAttrDepulicator` | Copy user attributes, values, table/list content, and method programs | Medium-high | Whitelist and diff first |
| `ModelSyncCopy` | Copy recursive Frame contents or one supported information-flow object locally or through TCP sockets | High | Approved with `missing=0` assertion |
| `Calculator3D` | Convert Euler rotations to axis-angle and apply/undo 3D rotations | Medium | GUI/active-3D only |
| `FrameEncrypt` | Encrypt/decrypt methods or a frame's open-control method | Low | Manual release operation only |
| `AutoSave` | Periodically call `saveModel`, optionally with a new name | Low | Never auto-run |
| `AIBot` | Route natural-language intent through an external Azure OpenAI Python call | Low | Prototype; do not embed in agent flow |
| `Assistants` | Open tools and inject a Model Assistants user menu/icons into frames | Medium UI value | Optional interactive setup |

Supporting areas are not user-facing assistants:

- `BasicObjects` supplies Method, Variable, DataTable, Socket, PythonModule,
  Frame, and UI prototypes. Prefer this skill's portable YAML templates for
  `.psfm` authoring; harvest assistant prototypes only when a runtime library
  object is required.
- `Internal` contains auto-execution, close cleanup, socket, and icon-export
  helpers. Its prompts and automatic dialog/menu behavior are unsuitable for
  unattended COM runs.

## Verified invocation patterns

These patterns describe the runtime APIs. Adapt object paths to the loaded
library. Always wrap calls in a typed COM probe and assert the resulting state.

### Batch naming

Populate `Namer.Objects` with absolute object paths, transform the list, then
assign names:

```simtalk
var n:object := .ModelAssistants.Namer
n.Objects.deleteContents
n.Objects[1,1] := ".Models.Model.A"
n.Objects[1,2] := ".Models.Model.B"
n.transformObjects
n.AssignName("Machine", "_", 1)
```

Assert that `Machine_1` and `Machine_2` exist and the old paths do not. Sorting
can use selected keys such as `Name`, `Label`, `XPos`, `YPos`, and 3D
coordinates. The tool resolves name collisions by incrementing the sequence.

### XYZ array generation

`ArrayObjects` accepts a target frame, a library class, start/distance/count
arrays, and an XYZ sequence list. The dialog owns a ready-made sequence list:

```simtalk
var q:object := .ModelAssistants.QuickArrayTool
q.ArrayObjects(
  .Models.Model,
  .MaterialFlow.Station,
  [1,2,0],
  [1,2,0],
  [2,2,0],
  q.DialogArraryTool.lstSeq,
  false
)
```

Plant Simulation 2404 created four objects for the `2 x 2 x 0` probe and the
repaired success path returned `true`. Still assert the created count and exact
coordinates; a boolean alone does not prove the grid geometry.

### Model/library scaffolding

`ClassAssistant.AddNewModel(parent, name, workshop, layer, line)` creates a
standard model tree plus `BasicObjects`, `ImprovedObjects.Common`, and `Tools`.
`AddNewLibrary` creates a library skeleton and optional internal lifecycle
methods.

Do not invoke `AutoSorter` automatically. It moves nodes to a temporary folder,
deletes the original folder, and renames the replacement. That can invalidate
references or lose unhandled state.

### Frame replacement

Use the two-stage API:

1. `findCandidate(frame, replacementClass, targetClass, recursive, true)`
2. Review `TabCandidate` and its selection column.
3. `replaceCandidate(...)` only after approval.

Set `ReplacementMode` to `merge` or `exchange` deliberately. After replacement,
assert count, resolved type/class, coordinates, successors, controls, and custom
attributes. Replacement is not proven safe by object existence alone.

### Attribute replication

`M_copyAttributes(source, destination, changeType, changeValue)` can create
attributes, change existing types, copy scalar values, copy table/list formats
and contents, and copy method programs. `M_DuplicateObjectAttributes` applies
the operation to every row in `TabCandidate`.

Treat this as source-code and data transfer. Diff the attribute names/types,
select a whitelist, and scan method/string values for secrets and machine paths
before applying it to shared models.

### Frame and information-flow object synchronization

`ModelSyncCopy` serializes one Method, DataTable, Variable, or PythonModule into
an escaped `MSCO` payload. A Frame uses `MSCF v2`: nested Frames and class-derived
objects are created first, attributes and references are applied after all nodes
exist, and internal Connectors are rebuilt last. Frame contents are reconstructed
directly inside `TargetPath`; the source Frame is not added as a wrapper. Local flow:

```simtalk
var m:object := .ModelAssistants.ModelSyncCopy
m.SourcePath := ".Models.Model.SourceFrame.MyMethod"
m.TargetPath := ".Models.Model.TargetParent"
m.M_Copy
m.M_Paste
```

Socket flow uses `M_StartServer`, `M_StartClient`, `M_Send`, and `M_Stop` with
`ServerHost`, `ServerPort`, and length-prefixed stream reassembly. Every payload,
including a small one, is framed as `MSCL + length + MSCO`.

Verified Frame coverage includes recursive hierarchy, coordinates, scalar model
parameters, user attributes and method attributes, Frame controls, rebased internal
references, internal Connectors, and contained information-flow objects. Verified
single-object coverage includes Method source/execution; complete DataTable format and
typed cells; Variable type and scalar/object/json value; and PythonModule source and
execution. Object-valued data requires the referenced absolute path to exist in the
receiver. Configure Python through a test parameter or environment variable rather
than persisting a machine path in the model. Dialog elements, live MU state,
animation/icon state, and complete 3D state remain outside the verified protocol.
Require `missing=0` in `LastSummary` before accepting a Frame reconstruction.

Copying code also copies embedded secrets and hardcoded paths. Externalize them
before serialization or transport.

## Tool-specific boundaries

### Calculator3D

The converter supports all six Euler orders and stores prior rotations for
undo. Its implementation uses `_3D.concatenateRotations` and object
`_3D.Rotation`. Headless COM probes with 3D suppressed—and even an invisible
COM instance without an active 3D scene—return `3D is inactive`. Route this tool
to interactive Plant Simulation/GUI work or replace the math with a separately
verified headless implementation.

### FrameEncrypt

`EncryptMethod(method, password, true/false)` completed an encrypt/decrypt
round trip in 2404. Frame-level handling has a larger control-path surface and
is not equivalently proven. Encryption prevents source review and maintenance;
use it only for an explicitly requested release-protection step, never while a
model is under agent development.

### AutoSave

The assistant loops with `sleep`, then calls `saveModel`. Options can stop
method execution or save under another name. It writes persistent model state,
can race with agent edits, and can overwrite the working artifact. Prefer Git
and explicit save checkpoints. Do not functionally test it against the user's
only model copy.

### AIBot

The prototype calls Azure OpenAI through a Plant `PythonModule` and depends on a
configured Python DLL, `requests`, and `pydantic`. Configuration is externalized
through environment variables or a JSON file; keep it that way. Current limits:

- the embedded prompt text is encoding-corrupted;
- the response schema names more tools than the SimTalk response handler acts on;
- the navigator dialog has controls but no callback implementation;
- network timeout/status/error handling is incomplete.

Do not add this extra LLM hop when Codex already performs intent routing. Reuse
only the external-secret pattern and structured-action idea after independent
verification.

### Assistants launcher and Internal lifecycle methods

The launcher can open tools, copy a Method header template, and inject a user
menu/icons into every Frame. `autoexecLoadObj` prompts during library load;
`autoexec` opens AutoSave. Disable or avoid these behaviors in headless tests.
Global menu injection is a UI customization, not a modeling prerequisite.

## Validation matrix

Evidence observed on Plant Simulation `24004012` (24.4 build 12):

| Capability | Functional evidence | Status |
|---|---|---|
| All ten assistants | Object exists, icon index valid, `OpenCtrl=self.OnOpen`, control method exists | PASS |
| Assistants command router | `M_CallInternalMethod("ClassAssistant")` returned `true` | PASS |
| Namer | Export/import to a new instance; three objects renamed sequentially | PASS |
| QuickArrayTool | `2 x 2 x 0` probe returned true and created four Stations at the expected coordinates | PASS |
| ClassAssistant | Standard model scaffold and expected folders created | PASS |
| FrameReplacer | Two Station instances replaced with Buffer instances | PASS |
| ClassAttrDepulicator | Custom string attribute and value copied | PASS |
| ModelSyncCopy | Recursive Frame contents plus Method, complete DataTable, typed Variable, and executable PythonModule copied locally and across two processes | FRAME/OBJECT PASS |
| FrameEncrypt | Existing Method encrypted and decrypted with program restored | METHOD PASS |
| Calculator3D | Requires active 3D; unavailable in current headless COM probe | NOT HEADLESS-VERIFIED |
| AutoSave | Persistent write intentionally not executed | NOT TESTED |
| AIBot | External network call intentionally not executed | NOT TESTED |

Do not rely on a test merely because it once printed PASS. Use a declared return
type for every multi-statement value probe, propagate COM exceptions, return a
nonzero process exit code on failure, and assert the final model state.
