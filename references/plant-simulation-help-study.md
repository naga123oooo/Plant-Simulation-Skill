# Plant Simulation Help Study

## Source

- Reference file: `CopilotWorkspace/02_references/Plant Simulation Help.pdf`
- Version observed in document: Plant Simulation 2504 help, copyright 2025 Siemens
- Scale: 11,621 pages
- Nature of the source: not a short tutorial, but the full product help set covering user interface, object reference, SimTalk reference, 3D, add-ins, and library-specific help

## What this help actually is

This PDF is the complete Plant Simulation help system exported into one file. It is not meant to be read linearly from page 1 to page 11,621.

The productive way to use it is:

1. Use the top-level chapter map to decide which subsystem you are working in.
2. Jump to the object or API reference chapter for exact behavior.
3. Use the step-by-step chapter when the question is process-oriented rather than API-oriented.
4. Use the add-ins and SimTalk reference chapters when automating Plant instead of clicking through the UI.

## High-level chapter map

### 1. Product and release context

- `What's New` starts around page 19.
- This is useful when a behavior changed across Plant versions and we need to know whether a method, object property, or UI command was introduced or changed.

### 2. Installation, startup, licenses, and trust

- `Installing and Starting` starts around page 65.
- `Additional Installation Information` starts around page 101.
- These chapters matter when COM startup, license behavior, Trust-ID, local help installation, or environment-specific problems appear.
- Relevant to our automation work: `Trust-ID to Permit Models Access to the Computer` appears around page 121.

### 3. Using the help itself

- `Using Online Help` starts around page 135.
- Important entry: `Open the Online Help with F1 in a Method` around page 154.
- This confirms that Plant has method-context-sensitive help, which is useful when we need authoritative syntax while editing SimTalk.

### 4. Product basics and migration

- `Introducing Plant Simulation` starts around page 165.
- `Updating Arbitrary Old Models` starts around page 201.
- These chapters explain simulation properties, 3D properties, migration to newer versions, converting methods to SimTalk 2.0, replacing outdated functions, and updating graphics.
- This is directly relevant when a `.psfm` library survives over several Plant releases.

### 5. Main UI, class library, folders, and frames

- `Plant Simulation Program Window` starts around page 243.
- This is much more important than the title suggests. It includes:
  - File menu commands
  - Save as folder model
  - compact format
  - Git support
  - class library
  - UserObjects
  - folders and frames
  - toolbox access
  - display panel operations
- For our repository work, this chapter is one of the most useful practical references.

### 6. Guided modeling workflows

- `Step-by-Step Help` starts around page 10-1.
- This chapter is scenario-driven rather than object-driven.
- It is useful when we need to understand the official Siemens modeling workflow for building models, importing data, toggling states with UI objects, statistics handling, and advanced modeling patterns.

### 7. Object reference

- `Objects Reference Help` starts around page 11-1.
- This is the core reference when we need exact semantics for built-in objects.
- It includes material flow, information flow, UI objects, mobile objects, tools, and more.
- For our work this is the authoritative place to check exact object behavior before editing serialized YAML or writing SimTalk against an object.

### 8. SimTalk reference

- `SimTalk Reference Help` continues into chapter 12.
- Key sections visible in the table of contents:
  - `Data Types` around page 12-118
  - `Operators and Expressions` around page 12-203
  - `Control Flow Statements` around page 12-224
  - `Predefined Functions` around page 12-261
- This is the authoritative language reference, complementary to the separate `SimTalk1.0` and `SimTalk2.0` references already in our references folder.

### 9. 3D reference

- `3D Reference Help` starts around page 13-1.
- `SimTalk Access to 3D` starts around page 13-744.
- Useful when a Model Assistant touches 3D properties, animation, cameras, graphics, or object appearance.

### 10. Add-ins and interfaces

- `Add-Ins Reference Help` starts around page 15-1.
- It includes:
  - database interfaces
  - Teamcenter
  - C
  - COM around page 15-209
  - OPC UA
- This is the key section for external automation and system integration.

## Topics most relevant to our current PSFM and ModelAssistants work

### Folder model persistence and version control

The help explicitly documents the Plant-side concepts that explain our `.psfm` repository layout:

- `What is a Folder Model?` around page 274
- `Save As > Folder Model` around page 279
- `Compact format` around page 282
- `Git support` around page 283

This confirms that the `.psfm` structure we are editing is a first-class Plant feature, not an unofficial storage side effect.

This part is especially important for:

- understanding what Plant chooses to serialize into separate `.yaml` files
- understanding when compact format changes file granularity
- understanding how Plant expects a Git-backed folder model to behave

### Class library, UserObjects, folder and frame operations

The help contains the official description of class-library operations that are close to what our assistants automate:

- `Class Library` around page 629
- `UserObjects` around page 633
- `New [Folder, Frame, Toolbar]` around page 638
- `Save Folder As` around page 686
- `Update Class Library` around page 691
- `SimTalk Access to the Folder in the Class Library` around page 715
- `createFolder [SimTalk]` around page 718
- `node [SimTalk] - folder` around page 728
- `numNodes [SimTalk] - folder` around page 729

These are directly relevant to `ModelAssistants`, because many assistant modules traverse folders, create objects, duplicate objects, or manipulate library content.

### Working with frames

The help has a large frame-oriented section in the main UI chapter:

- `Working with the Frame` around page 960
- `Select Options in the Frame in 2D` around page 961
- `Insert Objects into the Frame` around page 964
- `Connect Objects in the Frame` around page 966
- `Create Your Own Ribbon Tab/Context Menu in the Frame` around page 972

This is relevant for any tool that opens dialogs from frames, adds user menus, manipulates frame contents, or depends on frame-local UI behavior.

### Dialogs and UI objects

For the current `ModelSyncCopy` tool, this is a high-priority area:

- `Dialog Boxes` around page 873
- `Dialog` object around page 11-5247
- `Checkbox` around page 11-5380
- `Button` around page 11-5396
- `DropDownList` around page 11-5417
- `Setting Parameters for Objects in Your Own Dialog` around page 10-1458
- `Toggling States with the Checkbox` around page 10-2194
- `Executing Actions by Clicking a Button` around page 10-2196

This is the most relevant official reference for avoiding schema mistakes like unsupported properties in dialog YAML.

### Information flow objects and table-driven tooling

For tools that scan, compare, or store model data, these entries are key:

- `Variable` around page 11-3987
- `Properties of Lists and Tables` around page 11-4046
- `DataTable` around page 11-4326
- `DataList` around page 11-4442
- `DataStack` around page 11-4457
- `DataQueue` nearby in the same chapter

This is directly relevant to our use of table-like objects in assistant dialogs and intermediate data handling.

### SimTalk language reference

When we need exact syntax or object API behavior, the help’s SimTalk chapters should be the default authority.

This matters for:

- correct data types
- argument passing
- predefined function behavior
- migration from outdated syntax
- object method semantics exposed through SimTalk

### COM automation and external control

The help contains a dedicated COM section in the add-ins chapter around page 15-209.

This is strategically important for our current workflow because we already validated that Plant can be opened through:

- `Tecnomatix.PlantSimulation.RemoteControl.25.4`

The COM chapter should be treated as the authoritative source for what can and cannot be automated from Python or other external clients.

## How this help should be used in our future work

### When editing `.psfm` object files

Use the object reference first, not general tutorials.

Typical path:

1. Find the object class in `Objects Reference Help`.
2. Check which attributes, methods, and UI behaviors are officially supported.
3. Only then compare with the serialized YAML.

### When writing or debugging SimTalk

Use the SimTalk reference first, then the object reference.

Typical path:

1. Check language syntax and data types in chapter 12.
2. Check the target object’s specific API in chapter 11.
3. If the behavior is version-sensitive, inspect `What's New`.

### When automating Plant externally

Use the add-ins COM reference, plus installation/licensing/trust sections.

Typical path:

1. COM chapter for available automation surface.
2. Trust/licensing sections if startup or access rights behave unexpectedly.
3. Object reference when the external client calls into model objects.

### When dealing with folder model storage behavior

Use the folder model and Git support topics before changing repository conventions.

This is important because Plant itself defines how folder models, compact format, and Git integration are expected to behave.

## Immediate takeaways for ModelAssistants

1. `Plant Simulation Help.pdf` is now the main authoritative reference for built-in object behavior and official product workflows.
2. For our current tasks, the highest-value sections are folder model handling, class library and folders, frame operations, dialogs, information flow objects, SimTalk reference, and COM.
3. When we hit a Plant-side inconsistency, the correct next step is usually not guesswork from YAML alone, but cross-checking the relevant chapter in this help.
4. This help should be consulted together with the local specialized references in `SimTALK1.0.pdf`, `Plant Simulation编程语言SimTalk2.0官方说明_公众号@仿真社区Plant Simulation.pdf`, and the Model Assistant PPT notes.

## Recommended follow-up study order

1. Folder model, compact format, and Git support.
2. Class library, folders, and frames.
3. Dialog, Checkbox, Button, and object parameter dialogs.
4. Variable, DataTable, DataList, and related information-flow objects.
5. SimTalk reference chapter.
6. COM chapter in add-ins reference.

That order best matches the current repository and the kind of Plant tooling we are building.