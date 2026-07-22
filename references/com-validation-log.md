# COM Validation Log

This file records Plant Simulation model-open validation runs executed through COM after model changes.

## 2026-06-04 12:15:44

- Summary: Baseline after enabling COM validation workflow
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/$.yaml
- Plant log excerpt:

```text
﻿.ModelAssistants.ModelSyncCopy: Icon data missing
```

## 2026-06-04 13:14:32

- Summary: Refactor ModelSyncCopy toward clipboard-based cross-model copy prototype
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SyncSelected.yaml
- Plant log excerpt:

```text
﻿.ModelAssistants.ModelSyncCopy: Icon data missing
```

## 2026-06-04 13:16:32

- Summary: Retry ModelSyncCopy clipboard prototype validation via snapshot
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-4mdmouex\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SyncSelected.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:17:44

- Summary: Probe validation after reducing SyncSelected to no-op
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-r8v89_ue\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SyncSelected.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:28:49

- Summary: Revert clipboard prototype to restore openable ModelSyncCopy
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-4zl53hdj\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SyncSelected.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:32:47

- Summary: Remove ModelSyncCopy module to restore model openability
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-ufnsijj7\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/$.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ScanCandidates.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SyncSelected.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabCandidate.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:44:49

- Summary: Add safe JSON-based ModelSyncCopy exploration module
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-kwfke510\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/$.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/OpenTool.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/JsonBuffer.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/JsonText.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildFrameSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:46:07

- Summary: Retest ModelSyncCopy without dialog object
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-q2wuozjg\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/$.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/OpenTool.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/JsonBuffer.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/JsonText.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildFrameSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:54:52

- Summary: Fix ModelSyncCopy method indentation and retry conservative dialog
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-v3f3gkqx\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildFrameSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/OpenTool.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 13:59:40

- Summary: Convert ModelSyncCopy root from Folder to Frame assistant
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-l73vbb0n\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/$.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 14:13:05

- Summary: Fix BuildFrameSnapshot syntax using COM hasSyntaxError validation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-i3qf035k\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildFrameSnapshot.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 14:30:35

- Summary: Add socket-based JSON transport skeleton to ModelSyncCopy
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-2u0y_rdr\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConfigureSockets.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ServerHost.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ServerPort.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ClientHost.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ClientPort.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LastSocketMessage.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketServer.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketClient.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 14:32:10

- Summary: Fix ConfigureSockets syntax after adding socket skeleton
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-49lq2z27\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConfigureSockets.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:37:50

- Summary: Add LoadSnapshotFromJson and wire receive/import path
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-mg7rn4vo\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:38:51

- Summary: Simplify LoadSnapshotFromJson after load failure
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-nzfe7kxh\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:39:52

- Summary: Fix indentation in JSON loader wiring
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-m_ginnzm\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:40:47

- Summary: Stub LoadSnapshotFromJson to isolate load failure
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-2gpdd78c\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:41:38

- Summary: Remove LoadSnapshotFromJson call sites to isolate load failure
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-a99oq71_\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:42:45

- Summary: Restore dialog-side loader calls with explicit args
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-kkjp9p41\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:43:38

- Summary: Fix dialog indentation for explicit loader calls
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-h1byymn0\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:44:53

- Summary: Use method-object execute syntax for dialog loader calls
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-1p1q61gy\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:45:45

- Summary: Use loader only from ReceiveSocketMessage
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-zncctn2q\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:47:08

- Summary: Restore LoadSnapshotFromJson implementation with receive-side wiring
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-2u3plcxh\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 16:53:50

- Summary: Expand TabSnapshot to 8 columns
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-pn06tdfl\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 17:02:50

- Summary: Fix TabSnapshot dimensions and ApplyFrameSnapshot lookup
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-bwhxaxkt\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; CopilotWorkspace/validate_method_syntax.py
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 17:05:06

- Summary: Finalize receive-side snapshot parsing and import fixes
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-l0jnf1f4\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml; CopilotWorkspace/validate_method_syntax.py
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 17:09:50

- Summary: Finalize ApplyFrameSnapshot syntax and receive/import path
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-qp2u376y\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; CopilotWorkspace/validate_method_syntax.py
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 17:24:45

- Summary: Finalize ApplyFrameSnapshot syntax and baseline import without coordinate restore
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-md_t0y3l\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyFrameSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/TabSnapshot.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/LoadSnapshotFromJson.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; CopilotWorkspace/validate_method_syntax.py
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 22:50:28

- Summary: Add duplicate-based exact object copy path for Namer-class tests
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-ijwbt_i0\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 22:51:46

- Summary: Fix DialogModelSyncCopy element YAML after exact-copy edits
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-r9z2m85g\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147417851, 'The server threw an exception.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 22:53:30

- Summary: Revert ModelSyncCopy dialog to stable version while keeping exact-copy methods
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-q3_ms161\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 22:56:34

- Summary: Fix exact-copy method block indentation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-gionx08c\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:01:42

- Summary: Stabilize exact-copy methods and receive path
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-ift0o46w\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ReceiveSocketMessage.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/DialogModelSyncCopy.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:17:19

- Summary: Add Namer state transfer to exact-copy payload
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-8oky6c6v\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:19:18

- Summary: Fix ApplyExactObjectPayload copiedObj indentation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-xechaf5i\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:45:20

- Summary: Fix ModelSyncCopy Socket On/config/callback methods
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-vlwm1l73\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: FAIL
- Detail: com_error(-2147023170, 'The remote procedure call failed.', None, None)
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConfigureSockets.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketServer.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketClient.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/StartSocketServer.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConnectSocketClient.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SendSocketPayload.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:47:27

- Summary: Fix ConfigureSockets socket method indentation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-axetbrpn\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConfigureSockets.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketServer.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketClient.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-04 23:51:38

- Summary: Final validation after socket Namer proof
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-lhk9h3zp\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConfigureSockets.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketServer.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SocketClient.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/StartSocketServer.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ConnectSocketClient.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/SendSocketPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildExactObjectPayload.yaml; Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyExactObjectPayload.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-05 10:10:12

- Summary: Manual validation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-w62ljk3n\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- (not provided)
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-05 10:20:49

- Summary: Manual validation
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-pkeowmg4\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- (not provided)
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-05 13:29:10

- Summary: Add Namer MVP string serialize/apply methods
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-ol8jyusg\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildNamerMvpString.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyNamerMvpString.yaml
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-05 14:03:09

- Summary: Validate Namer MVP string serialize/apply methods
- Model: C:\Users\z004dt7a\Siemens AG\Zhu Yi Profile - General\07 Simulation\05 ModelAssistant\Model Assistants Workspace\Model Assistants Development.psfm\$.spp
- Validation target: C:\Users\z004dt7a\AppData\Local\Temp\plant-com-validate-_43e0o9a\Model Assistants Development.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.25.4
- Result: PASS
- Detail: LoadModel completed without COM exception.
- Changed files:
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/BuildNamerMvpString.yaml
- Model Assistants Development.psfm/ModelAssistants/ModelSyncCopy/ApplyNamerMvpString.yaml
- CopilotWorkspace/test_namer_mvp_string.py
- Plant log excerpt:

```text
(Plant log file not found)
```

## 2026-06-07 (ModelSyncCopy new build, Plant Sim 2404)

- Summary: Built ModelSyncCopy assistant from scratch (cross-instance object copy via Socket) and validated via COM
- Model: D:\Simulation Software\ModelAssistantDevelopment_2404_20250625.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4
- Results:
  - LoadModel: PASS
  - Local Copy -> Paste round trip (2 stations + scalar user attribute + connector): PASS
    (objects, names, Coordinate3D, attribute value, and connector wiring all reconstructed)
  - Socket loopback (server+client on 127.0.0.1, client.write -> server callback -> rebuild): PASS
- Harness: scripts\com_validate.ps1, scripts\test_modelsynccopy.ps1, scripts\test_socket_loopback.ps1
  (PowerShell COM; ExecuteSimTalk needs "->type; return ..." for return values; SetNoMessageBox/SetTrustModels/SetVisible(false))
- Key SimTalk facts learned this session:
  - str_to_obj() THROWS on an invalid path; guard with existsObject(path) which returns boolean
  - Frame contents iterate via Frame.NumNodes + Frame.node(i)  (NumChildren/childNo = class instances, NOT frame contents)
  - A Station's InternalClassName is "Place"; a Connector's is "NwArc"
  - SimTalk vars are method-scoped: declaring the same var name twice (e.g. in two loops) silently breaks the method
  - Coordinate3D uses NEGATIVE Y downward; [x, +y, 0] raises "Object would be located outside of the Frame"
  - Socket: set .On := true to activate, .write(channelNo, msg) to send, callback gets (channelNo:integer, message:string)
  - YAML: a derived object's `Origin` must be the BASE CLASS UUID (Variable=a64956c8..., Method=8559a71e..., Socket=667ea5b8...), not the parent frame's
  - executeSilent("<simtalk>") runs a SimTalk string and swallows errors (used to make coordinate-set non-fatal)

## 2026-06-07 (ModelSyncCopy Dialog added, Plant Sim 2404)

- Summary: Added DialogModelSyncCopy (GUI for ModelSyncCopy) following the AutoSave/FrameReplacer dialog pattern; validated via COM
- Model: D:\Simulation Software\ModelAssistantDevelopment_2404_20250625.psfm\$.spp
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4
- Results:
  - LoadModel with dialog: PASS
  - Dialog-driven local Copy->Paste (Open, setCaption fields, callback("Copy"/"Paste")): PASS (attribute transferred)
  - Dialog-driven socket loopback (callback StartServer/StartClient/Send): PASS ("Received + pasted 2 objects", connector rebuilt)
  - Full regression (load + local + socket): PASS
- Dialog facts: Origin must be Dialog base UUID a608f77a-b84b-4671-b9de-7b93b3914798; callback is a $CustomAttributes method with "$DataType: method"; ShowStandardButtons: true; in callback self.~ = the Dialog (setCaption/getValue/getCheckBox/setTable), current = the containing frame (its Variables + methods); $Elements use Type/Name/Rect[col,row,w,h]/CallbackArgument; EditText DataType 1=string, 4=integer; buttons fire callback(CallbackArgument).
- Manual: docs/ModelSyncCopy_操作说明书.md (EN+中文)

## 2026-06-07 (Two-instance Namer copy test, Plant Sim 2404)

- Summary: Copy the Namer assistant from the Model Assistant model into a BRAND-NEW model (two separate Plant Simulation processes) and verify it works identically.
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4 (two separate RemoteControl objects = two processes, distinct GetCurrentProcessId)
- Mechanism: Plant native object transfer - instance A `.ModelAssistants.Namer.writeObject("<tmp>.psobj")`; instance B `loadObjectAs("<tmp>.psobj")`.
  (NOT the ModelSyncCopy socket/attribute engine: that v1 only serializes material-flow objects and cannot reconstruct a Network of Methods/Dialog/Tables like an assistant.)
- Results:
  - Instance A (user .psfm): writeObject Namer -> .psobj (40 KB): PASS
  - Instance B (NewModel, no Namer initially): loadObjectAs -> `.ModelAssistants.Namer` present with AssignName + DialogNamer: PASS
  - Functional test in B: created 3 stations, fed Namer.Objects (string paths), transformObjects -> 3 candidates, AssignName("Machine","_",1) -> renamed to Machine_1/2/3, old names gone: PASS
  - Overall: PASS - "Namer copied to new instance and works identically"
- Harness: scripts\test_two_instance_namer.ps1
- Facts learned:
  - writeObject(fileName[,SaveAsLibrary,Password]) -> boolean saves an object subtree (.psobj); preserves the object's library path, so loadObjectAs recreates it at `.ModelAssistants.Namer` even in a fresh model.
  - loadObjectAs("file") loads it; it returns a non-boolean (assigning to ->boolean errors) so call it as a bare statement.
  - Namer.Objects column 1 is STRING-typed (object paths), not object; feed it path strings, then call transformObjects.

## 2026-06-07 (ModelSyncCopy v2: socket string-serialization, all parameters, two processes)

- Summary: Upgraded ModelSyncCopy serializer to v2 (class + name + ALL parameters via putAttributeNamesIntoTable) and proved real two-PROCESS socket copy (no loadObject, no shared file).
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4
- Engine v2:
  - M_BuildPayload enumerates every settable scalar attribute with obj.putAttributeNamesIntoTable(t, true, false) -> name+type; serializes record P|owner|name|type|isUser|value (isUser via obj.hasAttribute). User-defined and standard attrs both covered. Connectors via succ -> C records. Coordinate3D via O record.
  - M_ApplyPayload: O -> class.derive + Coordinate3D (executeSilent); P -> M_SetParam; C -> Connector.connect.
  - M_SetParam: if isUser creates the attr; sets value type-aware via executeSilent with str_to_time/length/speed/weight/num/date/dateTime; strings routed through .ModelAssistants.ModelSyncCopy.TmpStr to avoid quote escaping; each set wrapped in executeSilent so non-settable attrs (e.g. Capacity) are skipped harmlessly.
  - M_SkipAttr: skips non-scalar types (method/array/path/any/table/...) and volatile/identity names (Name/Selected/XPos/YPos/Failed/Stopped/CurrIcon*/Coordinate3D/Label/...).
- Results (all PASS):
  - LoadModel: PASS
  - Local Copy->Paste (user attr + ProcTime + SetupTime + connector): PASS
  - Socket loopback (one process): PASS
  - Two-PROCESS socket copy (A pid != B pid; A serializes->TCP->B parses/rebuilds): PASS - user attr "PressShop", ProcTime 1:20, SetupTime 15, coords, connector all transferred
  - Two-instance Namer via object-file (writeObject/loadObjectAs) still PASS (kept for comparison)
- Harness: scripts\test_two_instance_socket.ps1 (new), test_modelsynccopy.ps1, test_socket_loopback.ps1, com_validate.ps1
- Facts:
  - putAttributeNamesIntoTable(t, includeUserDefined, includeMethods) -> 2-col table name|datatype of all settable attrs (read-only excluded).
  - setAttribute requires a correctly TYPED value (no string coercion); parse with str_to_time/length/speed/weight/num/date/dateTime.
  - executeSilent runs in a NEUTRAL context: current/self/rootfolder/? are NOT defined inside it - use absolute paths (.ModelAssistants...).
  - This socket-string mechanism copies material-flow OBJECTS with all params. It does NOT copy a whole assistant Network (methods/dialogs) - that needs writeObject/loadObjectAs.

## 2026-06-07 (Assistant serialization over socket - methods+vars+tables)

- Summary: Extended ModelSyncCopy to serialize a whole assistant Network (Methods incl. SOURCE, Variables, DataTables/cells) to a string and rebuild it in another process over socket. New: M_BuildAssistant, M_ApplyAssistant, M_SendAssistant; M_OnReceive dispatches on header (MSCA=assistant, MSC1=objects).
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4 (two processes)
- Header MSCA<FS>v1<FS><name>; records: M(name,program) / V(name,dataType,value) / T(name,xdim,ydim) + K(name,col,row,cell) ; dialogs (NwDialog) and nested Networks skipped.
- Reconstruction primitives: .InformationFlow.&Method.derive + set .Program ; .InformationFlow.&Variable.derive + DataType + typed value ; .InformationFlow.DataTable.derive + cells. (Method/Variable need the & reference operator; DataTable does not.)
- Results:
  - LoadModel: PASS
  - Mini-assistant over socket (frame{Variable Factor=10; Method Calc->Factor*5}) A->B: PASS - copied Calc() executed in B returned 50; Factor=10. Proves method SOURCE + variable transfer + execution across processes via socket string.
  - Namer assistant over socket A->B: PASS for transfer - .Models.Model.Namer rebuilt with methods (AssignName/transformObjects, source verified) + tables (Objects/TabCandidate). 
  - Full regression (all 7 suites): PASS
- LIMITATIONS (important):
  - InternalClassName map: Method="Method", Variable="NwData", DataTable/List="NwList2D", Dialog="NwDialog", Frame="Network", Station="Place", Connector="NwArc".
  - Dialogs are NOT serializable over socket: there is NO API to READ an existing dialog's elements (you can BUILD a dialog via Dialog.createButton/createEditTextBox/createListView/setCaption/setCallbackArgument..., but not enumerate one). So GUI does not transfer.
  - Table CELLS transfer but table STRUCTURAL CONFIG (index columns, dimensions, column datatypes) does not. Structure-dependent methods (e.g. Namer.transformObjects using TabCandidate[0,i]) therefore error on the socket-copied assistant ("Illegal index access").
  - Net: socket string-serialization copies an assistant's LOGIC (method source) + simple data; it is an APPROXIMATION. For a faithful, fully-functional assistant clone use writeObject/loadObjectAs (test_two_instance_namer.ps1).
- Harness: scripts\test_two_instance_miniassistant.ps1 (clean proof), test_two_instance_assistant.ps1 (Namer transfer + limits), plus prior suites.

## 2026-06-07 (Assistant socket copy v2: table STRUCTURE -> Namer fully functional over socket)

- Summary: Added table structural-config serialization to the assistant copier. Namer copied over socket now RENAMES correctly in the receiving instance (no loadObject, no file).
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4 (two processes)
- Fix: a DataTable's index addressing (t[0,i] row-index, t[i,0] column-index, YDimIndex) only works when the index is ACTIVATED. Activation is via boolean attributes RowIndex / ColumnIndex (default false on a fresh table; true on Namer's tables). Serialize+restore: DataType, DataTypeColumnIndex, RowIndex, ColumnIndex, MaxXDim, per-column getDataType(col), then cells.
- T record: T<FS>name<FS>DataType<FS>DataTypeColumnIndex<FS>RowIndex<FS>ColumnIndex<FS>MaxXDim<FS>xdim<FS>ydim ; D<FS>name<FS>col<FS>type (per-column) ; K cells.
- Apply order: pass1 create table + set RowIndex/ColumnIndex/DataType/MaxXDim + per-column setDataType; pass2 fill cells (indexes already active).
- Results (all 7 suites PASS):
  - test_two_instance_assistant.ps1: .Models.Model.Namer rebuilt over socket; copied transformObjects -> 3 candidates; copied AssignName("Cell","_",1) renamed AAA/BBB/CCC -> Cell_1/2/3. PASS.
- Facts:
  - DataTable index addressing requires RowIndex:=true / ColumnIndex:=true (booleans). getDataType(col) reads a column type; setDataType(col,type) sets it. Row-index column 0 is "string" for Namer (holds object PATH strings, coerced to object on read into an object var).
  - Namer tables' Class is .ModelAssistants.BasicObjects.InformationFlow.DataTable (a custom library base), but the active-index format is INSTANCE-level, so it must be re-applied explicitly.
- REMAINING LIMIT: GUI dialogs still not transferable over socket (no API to read an existing dialog's elements). Logic (method source) + data + table structure all transfer; only the dialog UI needs writeObject/loadObjectAs (or manual rebuild via Dialog.create* API).

## 2026-06-07 (Assistant copy fixes: NumSucc guard, method coords, table format)

- Summary: Fixed 3 user-reported bugs in the assistant socket copy.
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4
- Bugs & fixes:
  1) NumSucc crash: Method/DataTable/Variable objects have NO NumSucc attribute, so M_BuildPayload pass-2 (succ iteration) errored on assistant frames. FIX: added M_SkipNode(InternalClassName) — skips NwArc/Method/NwData/NwList2D/NwDialog/NwComment in BOTH M_BuildPayload passes (object copy now only touches material-flow nodes).
  2) Method had no code + wrong coordinates: M_BuildAssistant now serializes each child's Coordinate3D and (for methods) the full .Program; M_ApplyAssistant restores coords via the & path (.frame.&Name.Coordinate3D) and Program via TmpStr. (Root cause of the earlier empty-return: an invalid `var p:array` type silently broke M_BuildAssistant; replaced with inferred `var p := c.Coordinate3D`.)
  3) DataTable format: T record now carries DataType, DataTypeColumnIndex, RowIndex, ColumnIndex, MaxXDim, row-index type getDataType(0), per-column types (D records), and coords; applied before cells.
- Verified (all 7 suites PASS):
  - Local build+apply Namer: 17 records; AssignName has code (TabCandidate found); AssignName coord [4,-11,0]; TabCandidate coord [14,-11,0].
  - test_two_instance_assistant.ps1: over socket, coords match src=copy (AssignName [4,-11,0], TabCandidate [14,-11,0]); copied Namer renames AAA/BBB/CCC -> Cell_1/2/3.
- Facts: Methods have Coordinate3D but NOT NumSucc (Unknown identifier). Set a method/variable's Coordinate3D via the & path. `var x:array` is NOT a valid type — use inferred `var x := obj.Coordinate3D`.

## 2026-06-08 (Unified frame-clone: copy ANY frame incl. assistants via normal Copy/Send)

- Summary: Root-caused "copy Namer gives empty Frame" and unified the copy into one recursive frame-clone.
- Root cause of the empty frame: the Dialog/M_Copy used the OBJECT-only path (M_BuildPayload), which (after the NumSucc guard) skips methods/tables -> Namer (no material-flow objects) serialized to nothing.
- Fix: new recursive serializer M_BuildFrame + M_BuildNodes (header MSCF), and M_ApplyFrame. Handles, recursively (relPath-tagged records), per child: material-flow objects (O/P/C), Methods (M: coords+full .Program), Variables (V: coords+type+value), DataTables (T: coords+full structure / D per-column / K cells), and sub-frames (F, recursion). Dialogs (NwDialog) skipped (no read API). M_Copy/M_Paste/M_Send/M_OnReceive now route through frame-clone; TargetPath = PARENT folder/frame (a new sub-frame named like the source is created). M_OnReceive dispatches MSCF->M_ApplyFrame, MSCA->M_ApplyAssistant (legacy), else MSC1->M_ApplyPayload (legacy).
- CRITICAL SIMTALK BUG FOUND: `root` is a RESERVED identifier (the model root). Declaring `var root:object := ...` silently turns the whole method into a no-op that returns void (LoadModel does NOT report it). Renamed to `rootObj`. Also note: LoadModel does NOT catch method-body syntax errors — a broken method just returns void at call time.
- Results (all 7 suites PASS):
  - Local M_Copy/M_Paste of Namer: .Models.Model.Namer with 9 nodes (11 minus 2 dialogs), AssignName has code, coords match, transformObjects->3, AssignName renames Cell_1/2/3.
  - test_two_instance_assistant (M_Send, two processes): Namer cloned over socket, coords src=copy, renames correctly.
  - Object copy tests updated to frame-clone semantics (clone appears as <TargetParent>.<SourceName>): all PASS.

## 2026-06-08 (UI wiring + Method/DataTable copy + spacing)

- Summary: Fixed 4 reported issues — (1) missing icon, (2) crowded object layout,
  (3) verify all assistants, (4) empty OpenCtrl + missing OnOpen control method.
  Also fixed a real copy bug: typed DataTable cells (integer/real/...) were written
  as strings and silently became 0/empty.
- COM ProgID: Tecnomatix.PlantSimulation.RemoteControl.24.4
- Changes:
  - ModelSyncCopy/$.yaml: OpenCtrl="self.OnOpen"; added $CustomAttributes OnOpen
    (method -> current.DialogModelSyncCopy.Open); added $IconAttributes/$IconArray
    (Default icon, reused from Namer) so Plant no longer warns about missing icon.
  - Repositioned all 32 internal objects into a spaced 5-column grid (X 4/18/32/46/60,
    Y step -4) so names are readable; previously some overlapped (M_SetAttr/M_SetParam
    were both at [9,-9,0]) and Y-spacing of 2 was too tight.
  - M_ApplyFrame K-record (table cell) apply is now type-aware: reads getDataType(col)
    and parses integer/real/boolean/time/length with str_to_* before writing (string
    columns unchanged). Fixes integer/real cells arriving as 0.
- Results (all PASS):
  - test_all_assistants.ps1: PASS — 10/10 assistants have icon + OpenCtrl + control
    method; ModelSyncCopy.OnOpen opens DialogModelSyncCopy without error.
  - test_two_instance_socket.ps1: PASS — objects + Method(source, runs=42) +
    DataTable(structure + integer cells 11/22) copied across two processes via socket.
  - test_two_instance_assistant.ps1: PASS — Namer renames Cell_1/2/3 in receiver.
  - test_modelsynccopy.ps1: PASS — local clone.
- Notes: dialogs expose no readable open-state property; there is no icon-count API
  (CurrIconNo is the only runtime icon handle).

## 2026-06-08 (Comment skip + frame control-method copy)

- Summary: Two more reported bugs fixed.
  (1) Copying ClassAssistant errored — a Comment node has InternalClassName "Comment"
      (NOT "NwComment") and HAS a .Class, so the connector pass reached c.NumSucc and threw.
  (2) Pasted assistant frame had no OpenCtrl — the frame-clone never copied the frame's own
      control methods or custom-attr methods.
- Fixes:
  - M_SkipNode + M_BuildNodes now skip "Comment" (and "NwComment") explicitly.
  - New M_FrameMeta(frame, relPath) serializes G records (control-method strings: OpenCtrl,
    ConstructorCtrl, ...) and A records (frame custom attributes incl. method-type OnOpen/OnCreate,
    program read via executeSilent->TmpStr since &name needs a literal). Called from M_BuildFrame
    (root, relPath="") and M_BuildNodes (each sub-frame). M_ApplyFrame pass 5 recreates them:
    createAttr(name,"method") + set .&name.Program for A; set the ctrl string for G.
- Results (all PASS):
  - test_classassistant_copy.ps1: PASS — ClassAssistant clones (17 nodes = 20 - 2 dialogs - 1
    comment; AddNewLibrary has source, TabCandidate + sub-frame present); copy has
    OpenCtrl="self.OnOpen", ConstructorCtrl="self.OnCreate", OnOpen prog=current.DialogClassAssistant.Open.
  - test_two_instance_assistant.ps1: PASS — over socket, copied Namer has OpenCtrl="self.OnOpen"
    and OnOpen prog=current.DialogNamer.Open; still renames Cell_1/2/3.
  - test_all_assistants / test_two_instance_socket / test_modelsynccopy / test_socket_loopback: PASS.
- Note: the dialog the OnOpen points to is still NOT copied (no API to read dialog elements), so
  on a pasted clone double-click fires OnOpen -> its DialogXxx.Open which only resolves if that
  dialog is separately present. The OpenCtrl + OnOpen source are faithfully carried regardless.

## 2026-06-09 (Phase 0 spikes + Phase 1 dialog transfer)

- Summary: Executed the approved test & development plan, Phases 0-1.
- Phase 0 spikes (scripts/spike_dialog_read.ps1, spike_dialog_writeobj.ps1,
  spike_dialog_roundtrip.ps1, spike_loadobjectas.ps1, spike_payload_size.ps1):
  - NO runtime API to enumerate dialog elements (NumElements/getElement/getCaption/
    getElementType etc. all unknown identifiers; only the callback custom-attr visible).
  - obj.duplicate(destFrame, name) works for ANY node INCLUDING dialogs - duplicated
    DialogNamer has callback program intact and .Open()s without error. No move/moveObject/
    copyObjects exist; duplicate is the only copy primitive.
  - writeObject only saves CLASS-LIBRARY objects; a class-lib wrapper holding a duplicated
    dialog writes fine (36 KB) and base64 round-trips hash-identical, BUT loadObjectAs is
    unreliable from headless COM in the loaded .psfm (literal paths -> "syntax errors",
    variable form hung). Bytes-over-socket route rejected for now.
  - Payload sizes: Namer 5.6K, ClassAssistant 28K chars - single socket write OK;
    chunking deferred to Phase 2 robustness.
- Phase 1 implementation: dialogs now transfer via Y record.
  - M_BuildNodes: NwDialog case emits "Y|relPath|name|sourceLibraryPath" (instead of skip).
  - M_ApplyFrame pass 5: case "Y" -> if existsObject(srcPath) then duplicate into the
    rebuilt container frame (executeSilent). Receiver without the library: dialog skipped,
    rest rebuilds.
- Results: FULL SUITE 8/8 PASS - com_validate, test_modelsynccopy, test_socket_loopback,
  test_two_instance_socket, test_classassistant_copy, test_dialog_transfer (NEW: Namer dialog
  + ClassAssistant's 2 dialogs exist, callback present, .Open clean), test_two_instance_assistant
  (NEW assertion: DialogNamer transferred over two-process socket, Open-error=''; renames
  Cell_1/2/3 still work), test_all_assistants.

## 2026-06-10 (Phase 2 reliability hardening)

- Summary: collision policy, missing-class accounting, chunked socket transfer, structured status.
- New variables: OnCollision (overwrite|rename|skip), ChunkSize (default 100000), RxBuffer
  (reassembly), LastSummary (structured counts). Removed RxSeq (stream protocol is length-prefixed,
  needs no per-chunk sequence state).
- M_ApplyFrame: honors OnCollision at the root (skip returns void+summary; rename appends _N;
  overwrite deletes then derives). Counts obj/meth/var/tab/dlg/conn + missing (with class/dialog
  paths) into LastSummary; missing class on an O record is skipped, not fatal.
- M_Send: payload > ChunkSize is sent as a LENGTH-PREFIXED STREAM (MSCL|len|payload in ChunkSize
  slices). M_OnReceive accumulates into RxBuffer until strLen >= len, then applies. This is robust
  to TCP coalescing/splitting (a per-chunk seq/total scheme FAILED because adjacent chunks arrive
  merged in one callback). M_StartServer/M_Stop clear RxBuffer.
- M_Paste / M_OnReceive surface LastSummary in the status string.
- Dialog: added "On collision" EditText (CollEdit) synced to OnCollision in Open/Sync.
- Results: FULL SUITE 11/11 PASS - com_validate, test_modelsynccopy, test_socket_loopback,
  test_two_instance_socket, test_classassistant_copy, test_dialog_transfer, test_collisions (NEW),
  test_missing_class (NEW), test_large_payload (NEW: chunked stream + dialog), test_two_instance_assistant,
  test_all_assistants.
- Gotcha logged: in single-process loopback the async receive overwrites LastError set by send, so
  tests must assert on rebuilt content, not the send-side status string.

## 2026-06-10 (Phase 3 geometry/3D - scoped)

- Finding: guessed geometry names (Position3D/Orientation3D/Angle/NumPoints/Vertices) are all
  unknown identifiers. Real attrs (via putAttributeNamesIntoTable):
  - Object 2D rotation = ObjectAngle (real) - a SCALAR, so it ALREADY transfers via the P-record
    path (no code change). Verified: src 90 -> copy 90 locally AND over two-process socket.
  - Object 3D position = Coordinate3D (already copied). Icon = CurrIconNo (runtime state, skipped).
  - Connector routing = CornerPointsArray typed integer[2,*] (2-col x,y matrix; empty for straight
    connectors). Cannot declare var:integer[2,*] (parse error) and [[x,y],..] literal rejected ->
    writing it back is awkward; bend-point geometry is cosmetic -> DEFERRED.
- Change: added s1.ObjectAngle:=90 to test_two_instance_socket.ps1 source + an assertion that the
  copy's ObjectAngle==90, to guard rotation fidelity. RESULT: PASS.
- Net: Phase 3's substance (3D position + rotation) is already covered; only cosmetic connector
  bend-points are out, documented in simtalk_house_style.md.

## 2026-06-10 (Phase 4 broader object coverage)

- Problem: AIBot serialized to only 145 chars (whole frame lost). Root cause = the connector pass
  in M_BuildNodes calls c.NumSucc on EVERY non-skipped node; a PythonModule has a .Class but NO
  NumSucc, so it threw -> the method aborted -> the entire locally-accumulated payload was discarded
  (same bug class as the earlier Comment/NumSucc abort). Also getAttribute("Value"/"DataType")
  throws on AIBot's json-valued NwData variables.
- Fixes:
  - M_SkipNode: skip "PythonModule" (so the connector pass never touches its NumSucc).
  - New M_BuildNodes case "PythonModule" -> Q record (classPath + coords + PythonCode), read via
    executeSilent so a quirky attr can't abort.
  - New helper M_ReadAttr(objPath, attrName): safe attribute read (executeSilent + sentinel, since
    executeSilent returns void and can't be captured as boolean). M_BuildNodes V case and the
    generic-else P loop now read Value/DataType/params through it, so no single attribute can abort
    the build.
  - M_ApplyFrame: case "Q" derives the PythonModule class, sets coords + PythonCode.
- Verified (test_object_coverage.ps1): AIBot payload 145 -> 7575; full clone of 9 nodes
  (obj=1 meth=3 var=3 dlg=2), PythonCode len src=copy=4823. RESULT: PASS.
- FULL SUITE 12/12 PASS (added test_object_coverage.ps1; test_two_instance_socket now also asserts
  ObjectAngle rotation round-trips).
- SECURITY: AIBot's PythonCode embeds a hardcoded Azure OpenAI key; ModelSyncCopy now copies it
  faithfully, which PROPAGATES the secret to every copy. The key still needs rotating/externalizing
  at the source (pre-existing follow-up). Not redacted on copy (a copy tool should copy faithfully).

## 2026-06-10 (Phase 5 cleanup)

- Removed 7 legacy/orphaned files: M_BuildPayload, M_ApplyPayload (MSC1 object-only path),
  M_BuildAssistant, M_ApplyAssistant, M_SendAssistant (MSCA path), M_SetAttr, and the now-unused
  LastCount variable. Module is now 32 files, single mechanism (MSCF frame-clone).
- Simplified M_OnReceive: MSCF-only (+ MSCL chunk reassembly); unknown headers report an error
  instead of dispatching to deleted methods. Fixed stale `Called: M_ApplyPayload` header comments
  in M_Split/M_FindByName/M_SetParam.
- Rewrote docs/ModelSyncCopy.md and refreshed docs/ModelSyncCopy_操作说明书.md to the unified
  MSCF record set (O/P/C/M/V/T/D/K/Q/Y/F/G/A) and drop MSC1/MSCA references.
- CRITICAL CHECK: model still LOADS after deleting files (com_validate PASS — the .psfm loads by
  scanning the folder, no manifest to update). FULL SUITE 12/12 PASS unchanged.

## 2026-06-11 (object control methods + object references — the key gap)

- User refocus: socket copy can ignore dialog restoration; the KEY is whether OTHER object
  attributes copy COMPLETELY — especially CONTROL methods (EntranceCtrl/ExitCtrl/FailCtrl/...) and
  OBSERVER/object-reference settings. Method code + DataTable format must be solid.
- Root gap: M_SkipAttr skipped EVERY non-scalar type, so object control methods (24 method-typed
  attrs on a Station: EntranceCtrl/ExitCtrl/SetupCtrl/PullCtrl/FailCtrl/InitCtrl/...) and object
  references were DROPPED. Control flags (ExitCtrlRear etc., boolean) already copied; the control
  CODE/reference did not.
- How controls store: getAttribute("EntranceCtrl") returns the PATH of the referenced Method
  (e.g. .Models.Model.CF.M_Entry). Unset control = void (so .&Ctrl.Program errors on empty).
- Fix: new W record. M_BuildNodes adds rootPath param; in the object attr loop, method- AND
  object-typed attrs emit W|relPath|owner|attr|type|kind(R/A)|isUser|target. If the referenced
  target lives inside the copied tree (strLPos(rootPath,ref)=1) it's stored RELATIVE (R) and
  REBASED to the clone on apply; else absolute (A). M_ApplyFrame pass-5 W case: M_FindByName owner,
  rebase, createAttr if user-defined, then owner.<attr> := str_to_obj(target). Covers control
  methods AND object references (observers/sensors/links).
- CRITICAL SIMTALK GOTCHA: `ref` is a RESERVED identifier (like `root`). `var ref:string` silently
  broke M_BuildNodes at COMPILE -> Namer payload dropped 5694 -> 80 (returns ~nothing for ALL
  frames). Renamed to ctrlRef. (Added to simtalk_house_style.md reserved-words.)
- Verified:
  - test_object_controls.ps1 (local): St1.EntranceCtrl & ExitCtrl rebase to the COPY's M_Entry
    (not the source); a user object-ref St1.Watch rebases to the COPY's St2; method code + table
    format intact. PASS.
  - test_two_instance_socket.ps1 (two-process socket): M1.EntranceCtrl rebases to
    .Models.Model.RX.TX.Calc (the copied method in instance B). PASS.
  - FULL SUITE 13/13 PASS.
- Note: a base Station has NO observer/sensor/object-typed attribute (no Observer class / Sensor
  class in this lib) -> "observer settings", if present in the user's custom objects, are covered
  by the object-reference (W) path when stored as object references.

## 2026-06-11 (cross-version awareness — dialog version gate)

- User insight: ModelSyncCopy targets copy/paste between DIFFERENT Plant Simulation VERSIONS, so
  the dialog-via-duplicate approach is buggy cross-version (it needs the source library present on
  the target). Proposal: skip dialog when target < source; use loadObject when target >= source.
- Version detection: SimTalk global `version` = 24004012 (= 24.4 build 12). Integer compare works.
  (getVersion/ProductVersion/etc. are unknown identifiers.)
- writeObject/loadObjectAs API clarified + RE-VERIFIED working two-instance (test_two_instance_namer
  PASS: Namer incl. DialogNamer transfers, renames work): <obj>.writeObject("C:\path") is a METHOD
  (single-backslash path, returns boolean); loadObjectAs("C:\path") is a GLOBAL function (call bare;
  .frame.loadObjectAs -> "Unknown identifier") that RESTORES the object to its SAVED library path
  (cannot redirect into an arbitrary frame).
- Implemented: MSCF header field 4 = source `version`. M_ApplyFrame computes
  dlgVerOK = (local version >= srcVer); the Y(dialog) case duplicates only when dlgVerOK, else SKIPS
  and reports "dialog-skipped(vSRC>vTGT)". LastSummary now shows srcVer/tgtVer.
- Verified (test_version_gate.ps1): header carries 24004012; crafted LOW-src payload -> dialog
  copied (dlg=1); crafted HIGH-src payload -> dialog skipped + reported (missing=1). PASS.
- FULL SUITE 14/14 PASS.
- OPEN: the "use loadObject when target>=source" half — loadObjectAs restores to the LIBRARY PATH,
  so it can't place a dialog into the copied frame at an arbitrary parent. A true full-fidelity
  cross-version transfer would be a separate whole-assistant writeObject/loadObjectAs mode (lands at
  library path). Flagged to the user for the placement decision before building.

## 2026-07-22 (Factory51 focused 3D, repair, and HBW contracts)

- Fixture: `models/Factory51.psfm`; COM ProgID
  `Tecnomatix.PlantSimulation.RemoteControl.24.4`; source model never saved.
- `scripts/test_factory51_fork_3d.ps1`: 3D kernel active, OpenGL suppressed. Forklift
  prismatic joint reported velocity `0.3`; `moveFork` produced `1.33333333333333 s`,
  `3.66666666666667 s`, and `4.83333333333333 s` for targets `0.4`, `1.5`, and `0.05`.
  `JointCurrentValue` reached every target. RESULT: PASS.
- `scripts/test_factory51_pickandplace_repair.ps1`: disabled only P1
  PickAndPlaceAGV's stochastic profile in memory, called `startFailure(60)`, ran to
  30 s, observed aggregate Service `StatServicesRepairingCount=2`, called
  `endFailure`, and observed `Failed=false` plus `ServiceTeam.NumMU=6`. RESULT: PASS.
- `scripts/test_factory51_hbw_contract.ps1`: `getStock` produced an empty but correctly
  headed `Product`/`Available` snapshot. An isolated PalletSmall call to
  `placeIntoStock(...,"SkillProbe",7)` returned true, changed WMS free/occupied from
  `500/0` to `499/1`, and assigned
  `.Models.Factory51.Warehouse.RackLane5.RackLeft[1,1]` plus product/quantity metadata.
  RESULT: PASS.
- Important boundaries: `Position` is a graphic's base coordinate; joint state is
  `JointCurrentValue`. `placeIntoStock` reserves a box but does not post Content or
  Inventory; `TransportFinished` is the later inventory-posting boundary. Full Marker
  route milestones, physical RSU transport, and crane remove/store cycles remain open.
