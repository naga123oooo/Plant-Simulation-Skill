# 建模辅助 Agent

从业务需求、工艺数据或已有模型出发，交付工程契约、Plant Simulation 模型、仿真分析或报告。首版在 Windows 的 Codex 上运行，使用仓库的 Plant Simulation 2404 Skill。

## 使用

在本仓库的 Codex 桌面聊天中输入“按 agent/plant-modeling.md 执行以下任务”，然后描述目标与资料。可以在同一聊天补充资料或回答工程问题。

| 输入方式 | 如何使用 |
|---|---|
| 提供 YAML 模型目录 | 例如“分析 `E:\Plant Simulation Skill\models\ExampleModel.psfm` 的主物流”。Agent 从目录读取 YAML、继承关系和连接，需要运行验证时通过 COM 从该目录加载模型。 |
| 选择已打开的模型窗口 | 例如“列出已打开的 Plant Simulation 窗口，我选一个读当前状态”。Agent 列出窗口标题、进程与 PID、当前模型。收到选择后，在同一窗口操作和读回。窗口可以打开 `.psfm` 或独立 `.spp`。 |

如果同一请求附带目录和窗口，说明谁是操作目标、谁是参考。例如“用这个目录了解模型结构，在已选窗口读取当前产量”。

也可在支持本地命令执行的 Codex CLI 环境中，从仓库根目录运行以下命令。终端需已登录。

```powershell
.\agent\start.ps1 -Task '静态分析 models/ExampleModel.psfm 的主流程和分流逻辑，交付 Markdown 报告到 output/example-analysis。'
.\agent\start.ps1 -TaskFile .\agent\examples\line-task.md
```

终端入口每次启动一项任务。若 CLI 出现 Windows `registered Core process has no package identity` 错误，可从已打开本仓库的 Codex 桌面聊天进入。对需要用户回答才能确定的工程决策，可在交互对话中继续，或者补齐任务文件后指向同一任务目录再次执行。 [Codex 非交互命令](https://developers.openai.com/codex/noninteractive)

| 环节 | 交付物 |
|---|---|
| 意图识别 | `task.md` 中的问题、范围、计划交付物和未决工程问题 |
| 资料转化 | `input-register.csv` 与 `model-contract.json` |
| 建模 | 目标 `.psfm` 与 `verification.json` |
| 仿真与实验 | `experiment-plan.md`，执行时保存场景、每次观测和证据 |
| 现有模型分析 | `structure.json` 与结构摘要 |
| 总结 | `report.md` 中的结论、依据和适用条件 |

一次任务按需生成产物。纯知识问答可直接回复。已有二进制 `.spp` 如需静态结构分析，需先提供 `.psfm` 导出。其它引擎目前可进行概念设计与实验规划。针对 Plant Simulation 的加载、功能调用和仿真断言需要本机有可用的 24.4 COM 与许可证。

## 复现模型验证

```powershell
.\agent\verify.ps1 -Plan .\agent\examples\verify-example-model.json -Report .\output\example-verification.json -ReviewedModel
```

验证计划的模型相对路径以计划文件为基准。报告路径必须在模型外且尚未存在。对模型和探针完成审查后使用 `-ReviewedModel`。脚本串行记录静态校验、COM 加载与版本、带类型的功能探针和仿真断言。退出码 `0` 表示所声明的检查通过，`1` 表示失败，`2` 表示缺少运行前提。JSON 保留每步输出，含未执行步骤的原因。实验设计可独立交付，执行范围取决于本机引擎和已验证的接口。

Agent 的入口规则见 [plant-modeling.md](plant-modeling.md)，六项工作流程和交接字段见 [workflows.md](workflows.md)。对 CrazyCarlG 的方案、采用的做法和本仓库的实现差异见 [参考库调研](reference-study.md)。

需要直接读写正在运行的模型、调用 SimTalk 或控制仿真时，使用 [实时 Python COM 操作索引](../plant-sim-skill/reference/python-com/README.md)。若任务针对用户已打开的 GUI 实例，先确认有可用的连接方式及目标身份。

在桌面同时打开多个模型时，Agent 会列出窗口标题、进程名与 PID、当前打开的模型，等你选择。后续任务沿用本次对话选定的窗口，直到窗口关闭或你要求切换。见 [已打开窗口的操作流程](../plant-sim-skill/reference/python-com/existing-window.md)。
