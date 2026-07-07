# Plant Simulation Help — Page Index (do NOT embed the full PDF)

**Source:** `references/Plant Simulation Help.pdf` — Plant Simulation 2504 help, © 2025 Siemens.
**Size:** ~120 MB, **11,621 pages.** This is the complete product help exported to one file.
Never load it whole. Use this index to jump to the right page range, then read only that
slice with the `Read` tool's `pages` parameter (max 20 pages/request).

> Page numbers below are approximate (from the PDF's own ToC). Chapter-relative numbers
> like `12-118` mean "chapter 12, internal page 118" — search nearby if the absolute
> offset differs.

## Top-level chapter map

| Chapter / Topic | Start page | When to consult |
|-----------------|-----------|-----------------|
| What's New | 19 | Behavior changed across versions; was a method/property/command introduced or changed |
| Installing and Starting | 65 | COM startup, licenses, environment issues |
| Additional Installation Info | 101 | Local help install, env-specific problems |
| Trust-ID (model access to computer) | 121 | Model can't access files/COM due to trust |
| Using Online Help | 135 | — |
| Open Online Help with F1 in a Method | 154 | Confirms context-sensitive SimTalk help |
| Introducing Plant Simulation | 165 | Simulation & 3D properties basics |
| Updating Arbitrary Old Models | 201 | Migration, **convert methods to SimTalk 2.0**, replace outdated functions |
| Plant Simulation Program Window | 243 | Main UI, File menu, class library, folders, frames, toolbox |
| Step-by-Step Help | 10-1 | Scenario-driven official modeling workflows |
| **Objects Reference Help** | **11-1** | Exact semantics of built-in objects (authoritative) |
| **SimTalk Reference Help** | **ch. 12** | Authoritative language reference |
| 3D Reference Help | 13-1 | 3D properties, animation, cameras |
| SimTalk Access to 3D | 13-744 | Drive 3D from SimTalk |
| Add-Ins Reference Help | 15-1 | Database, Teamcenter, C, COM, OPC UA |

## SimTalk Reference (chapter 12) — key sections

| Section | Page |
|---------|------|
| Data Types | 12-118 |
| Operators and Expressions | 12-203 |
| Control Flow Statements | 12-224 |
| Predefined Functions | 12-261 |

## Folder model / version control (relevant to `.psfm` work)

| Topic | Page |
|-------|------|
| What is a Folder Model? | 274 |
| Save As > Folder Model | 279 |
| Compact format | 282 |
| Git support | 283 |

## Class library, folders, frames (relevant to Model Assistants)

| Topic | Page |
|-------|------|
| Class Library | 629 |
| UserObjects | 633 |
| New [Folder, Frame, Toolbar] | 638 |
| Save Folder As | 686 |
| Update Class Library | 691 |
| SimTalk Access to the Folder in the Class Library | 715 |
| createFolder [SimTalk] | 718 |
| node [SimTalk] - folder | 728 |
| numNodes [SimTalk] - folder | 729 |
| Working with the Frame | 960 |
| Insert Objects into the Frame | 964 |
| Connect Objects in the Frame | 966 |
| Create Own Ribbon Tab / Context Menu in Frame | 972 |

## Dialogs & UI objects (relevant to dialog YAML schema)

| Topic | Page |
|-------|------|
| Dialog Boxes | 873 |
| Dialog (object) | 11-5247 |
| Checkbox | 11-5380 |
| Button | 11-5396 |
| DropDownList | 11-5417 |
| Setting Parameters for Objects in Own Dialog | 10-1458 |
| Toggling States with the Checkbox | 10-2194 |
| Executing Actions by Clicking a Button | 10-2196 |

## Information-flow / table objects

| Topic | Page |
|-------|------|
| Variable | 11-3987 |
| Properties of Lists and Tables | 11-4046 |
| DataTable | 11-4326 |
| DataList | 11-4442 |
| DataStack | 11-4457 |

## COM / external automation

| Topic | Page |
|-------|------|
| COM (in Add-Ins) | 15-209 |

Validated COM ProgID in this environment: `Tecnomatix.PlantSimulation.RemoteControl.25.4`
(see `references/com-validation-log.md`).

## Lookup workflow

1. **Editing a `.psfm` object** → Objects Reference (ch. 11) first, then compare YAML.
2. **Writing/debugging SimTalk** → SimTalk Reference (ch. 12) for syntax/types, then the
   target object's API in ch. 11; if version-sensitive, check *What's New* (p. 19).
3. **Automating Plant externally** → COM (15-209), plus Trust/licensing if startup fails.
4. **Folder-model storage behavior** → folder model + Git topics (274–283).
