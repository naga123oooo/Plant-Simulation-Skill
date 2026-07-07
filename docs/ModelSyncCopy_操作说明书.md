# ModelSyncCopy 操作说明书

**版本**：v1（2026-06-07） **适用**：Siemens Tecnomatix Plant Simulation 2404
**所属**：Model Assistant 工具库 → `ModelAssistants/ModelSyncCopy`
**作者**：RC-CN DI DE — Model Assistant

---

## 1. 功能简介

ModelSyncCopy（模型同步复制助手）用于把**一个 Frame（含其全部内容）通过 TCP Socket 复制到另一个 `.spp` 实例**，
也支持**本地复制/粘贴**（同一模型内，无需 Socket）。采用「**整框克隆**」：序列化源 Frame 内的
**物流对象 + 方法(含源码) + 变量 + 数据表(含结构) + 子 Frame**，递归发送，接收端在
**目标父级**下重建为 `<目标父级>.<源名>`。因此既能复制产线，也能复制像 **Namer 这样的整个助手**
（方法、表、坐标、**对话框** 全部还原并可运行）。

**能复制的内容（整框克隆）**
- 物流对象（Station/Source/Drain/Buffer/Conveyor 等，凡有库类与坐标者）
- 对象名称、`Coordinate3D` 坐标
- 标量自定义属性：integer / real / string / boolean / time / length 等（按类型还原）
- 对象之间的连接（由后继关系 `succ` 重建为 Connector）
- **方法**（含完整源码 `.Program`）、**变量**、**数据表**（含结构 + 按列类型还原的单元格）、**子 Frame**（递归）
- **框架级控制方法**：`OpenCtrl`/`ConstructorCtrl` 等控制方法字符串，以及 **自定义方法属性**
  （如 `OnOpen`/`OnCreate`，含源码）。因此粘贴后的助手**保留 `OpenCtrl`，双击即弹出其对话框**
- **对话框（Dialog）**：通过 `Y` 记录传输 —— 序列化时记录源对话框的**类库路径**，接收端
  `str_to_obj(源路径).duplicate(目标Frame, 名称)` 完整克隆（回调代码 + 全部控件元素都保留，
  副本可直接 `.Open`）。Plant 没有读取对话框元素的 API，`duplicate` 是唯一不丢失信息的复制原语。
  **前提**：接收端实例须加载了**同一助手库**（源路径在接收端可解析）；若接收端没有该库，
  对话框会被跳过（其余内容照常重建）
- **注释（Comment）节点会被自动跳过**（注释无库类/`NumSucc`，不参与复制，不会再报错）

**暂不支持**
- 连接器的精确走线几何、对象 3D 姿态/图标（计划中）
- 嵌套表/列表/对象引用类型的属性值、MU（计划中）
- 目标 Frame 中重名对象（按名称重建，需名称唯一；冲突策略计划中）
- 两端模型须加载相同的对象库，使类路径（如 `.MaterialFlow.Station`）在接收端可解析；
  对话框跨实例传输同样要求接收端加载同一助手库

---

## 2. 界面说明（Dialog）

打开方式：在类库中**双击 `ModelAssistants.ModelSyncCopy` 图标**即可自动弹出对话框
（已配置 `OpenCtrl: "self.OnOpen"`，`OnOpen` 控制方法执行 `current.DialogModelSyncCopy.Open`）；
也可双击内部的 **DialogModelSyncCopy**，或在 SimTalk 控制台执行：
```
.ModelAssistants.ModelSyncCopy.OnOpen                       -- 等同双击助手图标
.ModelAssistants.ModelSyncCopy.DialogModelSyncCopy.Open     -- 直接打开对话框
```

| 控件 | 说明 |
|------|------|
| **Source Frame** | 源 Frame 的路径，例如 `.Models.Model.Line1` 或 `.ModelAssistants.Namer`（复制来源，整个 Frame） |
| **Target Parent** | 目标**父级**文件夹/Frame，例如 `.Models.Model`；会在其下创建一个与源同名的副本 `<父级>.<源名>` |
| **Server Host** | Socket 服务器 IP（同机用 `127.0.0.1`，跨机填接收端 IP） |
| **Port** | TCP 端口（默认 30010，两端必须一致） |
| **Copy** | 本地：把 Source Frame 序列化到内部缓存（LastPayload） |
| **Paste** | 本地：把缓存内容重建到 Target Frame |
| **Start Server** | 在本机按 Host/Port 启动**服务器**（接收端按此键） |
| **Start Client** | 连接到 Host/Port 的**客户端**（发送端按此键） |
| **Send** | 发送端：序列化 Source Frame 并通过 Socket 发出（超过 `ChunkSize` 自动分片传输并在接收端重组） |
| **Stop Sockets** | 关闭服务器与客户端 Socket |
| **On collision** | 目标已存在同名 Frame 时的策略：`overwrite`（覆盖，默认）/ `rename`（重命名为 `<名>_1`）/ `skip`（跳过不动） |
| **Status** | 显示最近一次操作结果 + 结构化统计 `[obj= meth= var= tab= dlg= conn= missing=]`（缺失的类路径会列出） |
| 标准按钮 Apply | 仅把输入框内容写入参数变量（不执行复制） |

> 说明：界面输入框的值在每次点击按钮时会自动同步到内部变量
> （SourcePath/TargetPath/ServerHost/ServerPort/OnCollision）。
> 内部变量 `ChunkSize`（默认 100000 字符）控制 socket 单次发送上限，超过则按「长度前缀流」(`MSCL`) 分片，
> 接收端 `RxBuffer` 累积重组——无论 TCP 如何合并/拆分都能正确还原。
> 接收端缺少源对象库时：相应的类/对话框会被跳过并计入 `missing=`，其余内容照常重建（不再整体失败）。

---

## 3. 操作流程

### 3.1 本地复制/粘贴（同一模型内）
1. 打开 Dialog。
2. **Source Frame** 填源 Frame 路径（如 `.Models.Model.Line1` 或 `.ModelAssistants.Namer`）。
3. **Target Parent** 填目标父级（如 `.Models.Model`）。
4. 点击 **Copy** → Status 显示 "Copied frame to LastPayload"。
5. 点击 **Paste** → Status 显示 "Pasted frame: `<父级>.<源名>`"。
6. 到 `<父级>.<源名>` 检查整框内容（对象/方法/表/子 Frame 等）。

### 3.2 跨实例复制（两个 Plant Simulation 进程）

**接收端实例**（要被复制进去的模型）：
1. 打开 Dialog。
2. **Target Parent** 填目标父级（如 `.Models.Model`）；**Port** 填端口（如 30010）。
3. 点击 **Start Server**（Status 显示 "Server listening on ..."）。

**发送端实例**（被复制的模型）：
1. 打开 Dialog。
2. **Source Frame** 填源 Frame；**Server Host** 填接收端 IP（同机用 `127.0.0.1`）；**Port** 与接收端一致。
3. 点击 **Start Client**（Status 显示 "Client connected to ..."）。
4. 点击 **Send**。

**结果**：接收端 Status 自动变为 "Received frame: `<父级>.<源名>`"，整个 Frame（含方法/表/子 Frame）
出现在接收端。完成后两端各点 **Stop Sockets**。

> 防火墙：跨机使用时请放行所选 TCP 端口；同机回环（127.0.0.1）无需额外设置。

---

## 4. SimTalk 调用（无界面 / 供 AIBot 调用）

```simtalk
-- 本地整框克隆（把 Namer 复制到 .Models.Model 下，得到 .Models.Model.Namer）
.ModelAssistants.ModelSyncCopy.SourcePath := ".ModelAssistants.Namer"
.ModelAssistants.ModelSyncCopy.TargetPath := ".Models.Model"     -- 父级
.ModelAssistants.ModelSyncCopy.M_Copy
.ModelAssistants.ModelSyncCopy.M_Paste

-- 接收端
.ModelAssistants.ModelSyncCopy.TargetPath := ".Models.Model"     -- 父级
.ModelAssistants.ModelSyncCopy.ServerPort := 30010
.ModelAssistants.ModelSyncCopy.M_StartServer

-- 发送端
.ModelAssistants.ModelSyncCopy.SourcePath := ".ModelAssistants.Namer"
.ModelAssistants.ModelSyncCopy.ServerHost := "127.0.0.1"
.ModelAssistants.ModelSyncCopy.ServerPort := 30010
.ModelAssistants.ModelSyncCopy.M_StartClient
.ModelAssistants.ModelSyncCopy.M_Send
```

执行后读取结果：`.ModelAssistants.ModelSyncCopy.LastError`、`.ModelAssistants.ModelSyncCopy.LastSummary`
（结构化统计 `[obj meth var tab dlg conn missing]`）。

---

## 5. 数据格式（MSCF，参考）

负载为一段字符串:头部 `MSCF<FS>v1<FS>根名`,记录之间以 `chr(2)`(RS) 分隔,字段之间以 `chr(1)`(FS) 分隔。
每条记录第二个字段是相对路径(`""`=根框架,否则子框架相对路径):
- `O` / `P` —— 物流对象 + 其全部可设置标量属性（含 `ObjectAngle` 旋转）
- `W` —— **引用类属性**：控制方法（`EntranceCtrl`/`ExitCtrl`/`FailCtrl`/…）与对象引用（observer/sensor/链接）；
  若引用目标在被复制的框架树内，则**重定位**到副本中的对应对象，否则保留原绝对引用
- `C` —— 连接（由后继关系 `succ` 重建）
- `M` —— 方法（坐标 + 完整 `.Program` 源码）
- `V` —— 变量（坐标 + DataType + 值；值用 `M_ReadAttr` 安全读取，json/object 不会中断序列化）
- `T`/`D`/`K` —— 数据表（结构 + 列类型 + 单元格，按列类型 `str_to_*` 还原）
- `Q` —— PythonModule（类路径 + 坐标 + `PythonCode` 源码）
- `Y` —— 对话框（源类库路径；接收端 `duplicate` 克隆，回调+控件完整）
- `F` —— 子框架（递归）
- `G`/`A` —— 框架自身的控制方法字符串 + 自定义方法属性（`OnOpen`/`OnCreate`）

> 机制说明:**纯字符串序列化**(对话框除外)——`derive` 重建对象、`setAttribute`/`.Program`/`duplicate`
> 还原内容。**不使用 loadObject、不共享文件**。每次属性设置都用 `executeSilent` 包裹,上下文锁定属性
> (如 Capacity)会被安全跳过;任何单个会抛错的节点/属性都被跳过而不会丢弃整个负载。
> 超过 `ChunkSize` 的负载以长度前缀流 `MSCL<FS>总长<FS>负载` 分片,接收端 `RxBuffer` 累积重组。

### 跨版本复制（不同 Plant Simulation 版本之间）
ModelSyncCopy 面向**不同版本之间**的复制。字符串序列化天然兼容版本差异:对象按类 `derive` 重建,
每个属性都用 `executeSilent` 设置,因此**目标版本不存在的属性/类会被安全跳过**,不会失败。
`MSCF` 头部第 4 字段携带**源版本** `version`(如 `24004012`=24.4),接收端与本机 `version` 比较。
- **对话框按版本门控**:仅当 **目标版本 ≥ 源版本** 时才用 `duplicate` 重建;目标版本**更低**时
  **跳过并记录** `dialog-skipped(vSRC>vTGT)`(低版本无法安全接受高版本对话框对象)。
- **为何对话框不能字节级传输**:`writeObject` 只能保存**类库顶层对象**(整个助手框架);模型框架、
  产线、单个对话框都**无法** `writeObject`(“Only objects contained in the class library can be saved”)。
  因此 `loadObject` 方式**不适用于模型框架/产线或单独对话框**——模型框架/产线用字符串克隆 + 对话框版本门控。
  整个**助手**(类库对象)如需含对话框的完全保真传输,`writeObject`→`loadObjectAs` 可行,但会还原到
  其**类库路径**(而非所选父级)。

---

## 6. 常见问题排查

| Status / 现象 | 原因 | 处理 |
|---------------|------|------|
| `Source frame not found: ...` | Source Frame 路径不存在 | 检查路径拼写、是否以 `.` 开头的绝对路径 |
| `Target frame not found: ...` | Target Frame 不存在 | 先在目标模型中建好目标 Frame |
| `Pasted 0 objects` | 源 Frame 为空，或仅含连接器 | 确认源 Frame 内有可复制对象 |
| `Object would be located outside of the Frame` | 坐标越界 | v1 已用 executeSilent 容错，对象会落在默认位置；可手动调整 |
| 接收端无反应 | Server 未开 / 端口或 IP 不一致 / 被防火墙拦截 | 接收端先 Start Server；核对 Host 与 Port；放行端口 |
| 接收端少对象或类报错 | 两端库不一致 | 确保两端加载相同对象库（类路径需可解析） |

---

## 7. 注意事项 / 后续计划
- 复制采用“按类重建”,因此目标实例须拥有相同的库类,且**两端都需加载 ModelSyncCopy**(接收端要用它解析重建)。
  对话框跨实例克隆同样要求接收端加载**同一助手库**(源类库路径可解析);否则对话框跳过、其余照常重建。
- 名称冲突由 `On collision` 处理:`overwrite`(默认)/ `rename`(`<名>_1`)/ `skip`。
- **统一「整框克隆」**:无论物流产线还是整个助手(方法/变量/表/对话框/PythonModule/子框架),都用同一条
  路径 —— 本地 `M_Copy/M_Paste`,跨实例 `M_StartServer/Client + M_Send`(`TargetPath`=**父级**,如 `.Models.Model`)。
  接收端 `M_OnReceive` 自动重组分片并应用。已验证(见 `scripts/`):
  - Namer 经 socket 复制后在新实例真正改名(`AssignName` 把 AAA/BBB/CCC → Cell_1/2/3),含其对话框;
  - ClassAssistant(含注释节点)、AIBot(含 PythonModule + PythonCode)完整克隆。
- **安全提示**:复制助手会**忠实复制其源码**,包括嵌入在方法/Python 源码中的密钥(如 AIBot 的 `PythonCode`
  含硬编码 API key)。分享副本前请先在源头外置密钥。
- 后续可扩展:连接器走线几何 / 3D 图标、MU、嵌套/对象引用类型属性值、Ribbon 注册。

---

## 8. 验证记录(COM,Plant Simulation 2404)
- 模型加载:通过
- 本地 Copy→Paste(2 个 Station + 用户属性 + 标准参数 ProcTime/SetupTime + 连接):通过
- Socket 回环(单进程,服务器+客户端,发送→回调→重建):通过
- **双进程 socket 对象复制**(实例 A 序列化「类别+名称+所有参数」→ TCP → 实例 B 解析重建):**通过**
  —— 用户属性 `Line=PressShop`、标准参数 `ProcTime=1:20`/`SetupTime=15`、坐标、连接全部还原
- **双进程 socket 助手复制(mini-assistant)**:**通过** —— 变量 + 方法源码经 socket 重建,
  复制后的方法在新实例运行返回正确值(50)
- **双进程 socket 助手复制(Namer)**:**通过** —— 框架+方法(含源码)+表格(含结构)经 socket 重建,
  在新实例中 `transformObjects`/`AssignName` 真正改名(AAA/BBB/CCC → Cell_1/2/3);仅 GUI 对话框未传输
- 通过 Dialog 驱动 Copy/Paste 与 Socket 流程:通过
- (对照)整个 Namer 助手经 `writeObject`/`loadObjectAs` 复制到新建实例并功能完全正常:通过

测试脚本:`scripts/com_validate.ps1`、`test_modelsynccopy.ps1`、`test_socket_loopback.ps1`、
`test_two_instance_socket.ps1`(双进程 socket)、`test_two_instance_namer.ps1`(整助手对照)。
