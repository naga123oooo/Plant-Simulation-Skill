# 建模 Agent 工作手册

## 资料到工程契约

1. 从原文、工艺表、布局、生产记录和已有模型提取与本次决策相关的事实。按工具能力读取 PDF、表格或图片。记录未能读取或定位的资料。
2. 用 `input-register.csv` 的列 `id,source,locator,raw_value,raw_unit,value,unit,transform,status,contract_field` 记录关键输入。定位可为文件与页码、工作表和单元格、消息或模型路径。状态用 `confirmed`、`assumed`、`open`。特别区分件/批/载具、秒/分钟、工艺周期/班次时间。归一化值可以追溯到原值与转换。冲突保留两方来源，样本不足时把分布视为待确定或显式假设。
3. 复用 [契约示例](../plant-sim-skill/templates/model-contract.example.json)和 [契约参考](../plant-sim-skill/reference/model-contract.md)。先描述概念层的实体、资源、活动、转移、路线、日历、KPI 和验收条件。Plant 专用对象路径、设置与验收脚本登记在对应字段中。当前 JSON 验证器面向 Plant；其它引擎保留概念层记录，等有适配器后再定义和核对专用字段。
4. 每个验收项给出 ID、预期结果和可执行检查。将关键判断从文字变成可检查的条件，例如有/无载具对照、班外产量为零、两路产量之和等于处理计数。明确哪些是基础可运行性检查，哪些验证工程需求。

## 磁盘模型、运行中的模型与结构分析

先按 Agent 入口确认本轮操作的是用户给出的 `.psfm` YAML 目录，还是已打开的桌面窗口。文件目录适合分析或修改持久化结构。窗口适合读取与调整当前运行状态。两种输入可在同一任务配合使用。记录每项结果来自哪一个目标，同名模型的文件状态和窗口状态分别取证。

- 当前适配器由 Skill 的 `scaffold_model.ps1`、YAML 参考和 COM 工具组成。读取 [SimTalk 风格](../plant-sim-skill/reference/simtalk-house-style.md)、[YAML 格式](../plant-sim-skill/reference/psfm-yaml-format.md)与[从零建模](../plant-sim-skill/reference/building-models-from-scratch.md)。结构由目标模型的类 UUID、实例、连接器和坐标定义，运行机制由控制与事件定义。
- 分析已有 `.psfm` 时按 [结构分析](../plant-sim-skill/reference/model-analysis.md)运行 `validate_psfm.ps1` 和 `python/analyze_model.py --format json --output <path>`。大型模型使用 `--frame` 与 `--business-only`。解析 `Origin` 后总结实体角色、连接器和显式转移、资源绑定、方法、几何以及待运行确认的问题。二进制 `.spp` 的离线结构提取不属当前能力，静态审查需要已导出的 `.psfm`。
- 使用 [COM 参考](../plant-sim-skill/reference/com-testing.md)。测试计划可参考 [验证示例](examples/verify-example-model.json)。`verify.ps1` 记录静态、加载及版本、功能和仿真各阶段结果。无变化的方法无需重复执行，方法探针必须验证业务值或回调效果。依任务选择专项脚本检查 3D、班次、工人、AGV 或载具等行为。报告中的统计值须来自实际读取，并检查仿真确实达到契约要求的测量终点。
- 需要在同一 Plant Simulation 进程中读写变量、调用方法、控制仿真或订阅事件时，按 [Python COM 操作索引](../plant-sim-skill/reference/python-com/README.md)选流程。记录进程 PID、模型特征、运行状态、实际返回和验收断言。只读检查可以复用经确认的会话状态。重置、停止和保存各自按任务需求决定。

## 实验设计和结果

`experiment-plan.md` 应写明决策问题、已验证基线或基线现状、因素和水平（单位及对象绑定）、约束、场景组合、预热和测量窗口、重复次数、随机数流及种子策略、输出公式和比较规则。确定性方案对比可为单次可重复的运行。随机研究要用合适的重复和不确定性区间。

用户要求执行且条件齐全时，可为不同因素组合制作独立模型副本，用 COM 运行并记录 `scenario,replicate,seed,measurement_start,measurement_end,metric,value,unit,status,evidence`。若要修改因素或设置种子，先核对目标版本实际支持的属性并读回。遇到失败或未执行的重复，在原始记录中标记状态，不纳入统计量。按 [统计与数据参考](../plant-sim-skill/reference/statistics-experiments-and-data.md)验证版本能力和测量口径。

## 报告

从业务问题与结论开始，说明模型边界和运行机制、主要输入来源、假设、验证范围、KPI 或实验结果及适用条件。每个重要结论给出数据文件、检查 ID 或命令输出。模型缺少实测时，可交付结构报告或实验计划，标记没有实测的指标。将“什么被验证了”和“工程决策还缺什么证据”写清楚。
