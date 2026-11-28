# Python COM 控制运行中的 Plant Simulation 模型

外部 Python 通过 `pywin32` 向运行中的 Plant Simulation 进程发送 RemoteControl COM 调用。读取对象、改参数、执行 SimTalk 和控制仿真都作用于该进程当前加载的模型。内存中的改动在显式保存时才写入选择的目标文件。

| 路径 | 操作对象 | 适用任务 |
|---|---|---|
| 文件建模 | 磁盘上的 `.psfm` YAML 与资源文件 | 从零建模、审查文件差异、分析继承、交付可编辑文件夹模型 |
| 实时 COM | 目标进程、该进程中的模型与仿真状态 | 读取当前状态、调整参数、调用方法、推进仿真、订阅事件 |

此处的“实时”指直接操作模型进程。仿真时钟是否按墙钟推进，由 `EventController.RealTime` 单独决定。PowerShell 验证脚本也使用 COM，但通常从磁盘加载新的模型会话来验证。实时流程要在同一个会话内执行与读回。

使用仓库的 [psim.py](../../python/psim.py) 管理由脚本创建并负责清理的会话。需要操作用户已打开的 GUI 实例时，先按 [会话流程](session.md#目标会话)确认是否有可用的连接方式和实例身份。在 PowerShell 中先将 `plant-sim-skill/python` 加入模块搜索路径，或把示例脚本保存到同目录。运行环境需要 Windows、已注册的 COM、可用许可证和安装了 `pywin32` 的 Python。示例采用仓库的 24.4 默认 ProgID。

```powershell
$env:PYTHONPATH = (Resolve-Path '.\plant-sim-skill\python').Path
py -m pip install pywin32
py .\plant-sim-skill\python\psim.py version
```

| 要做的事 | 直接 COM 或 SimTalk | 对应操作流程 |
|---|---|---|
| 启动、检查版本、配置可视状态、关闭 | Dispatch、SetVisible、SetNoMessageBox、SetTrustModels、Quit | [会话与进程](session.md) |
| 操作用户已打开的窗口并核对改动 | 窗口句柄、PID、GUI 控件和读回 | [已打开的窗口](existing-window.md) |
| 新建、加载、另存、重开模型 | NewModel、LoadModel、SaveModel、CloseModel | [模型文件](model-files.md) |
| 读取与写回对象属性、表格单元格 | GetValue、SetValue、SetPathContext | [属性与数据](values.md) |
| 调用方法、创建和连接对象、验证方法修改 | ExecuteSimTalk、SimTalk 对象 API | [SimTalk 与模型编辑](simtalk.md) |
| 在同一个模型内建立、检查、修正并重测 | PID 与模型标记、结构读回、COM 断言 | [建模反馈与调整](feedback.md) |
| 在打包模型或已连接会话中组织临时计算 | 临时 Frame、Method、DataTable 及清理读回 | [临时工作区](scratch-frame.md) |
| 复位、启动、停止、读状态及结果、跑多个方案 | ResetSimulation、StartSimulation、IsSimulationRunning、StopSimulation | [运行仿真和实验](simulation.md) |
| 收集控制台、接收完成事件或模型消息 | OpenConsoleLogFile、SimulationFinished、SimTalkMessage | [日志与事件](diagnostics.md) |
| 查一个成员是否在 24.4 接口里 | 本机类型库及 Help 调研 | [接口清单与证据](api-inventory.md) |

静态结构分析优先用 [analyze_model.py](../../python/analyze_model.py)。对用 COM 加载和运行的任务，审查模型中的执行代码，记录版本、输入和断言。历史 COM 记录和本机类型库能证明的内容见接口清单。带有 **待实测** 的步骤是验证方案。
