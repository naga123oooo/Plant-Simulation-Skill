# RemoteControl 接口清单与证据

## 查证范围

- Siemens 《Plant Simulation Help》，Add-Ins Reference Help → COM，印刷页 `15-209–15-236`，PDF 文件第 `11075–11102` 页。Python 示例使用 25.4。此处用自己的话整理操作语义，以目标版本的类型库核对调用签名。
- 本机 `Tecnomatix.PlantSimulation.RemoteControl.24.4` 已注册。通过注册项定位 `PlantSimCore.dll`，用 Windows `LoadTypeLibEx(..., REGKIND_NONE)` 读取 `IRemoteControl` 和 `_IRemoteControlEvents`。不启动引擎，也不注册组件。下表列出 **31 个产品方法和 4 个事件**，不计 COM 基础接口成员。
- **历史实测**指仓库记录或现有 COM 回归。**Help + 类型库**表明文档有语义且本机接口有签名。**类型库**只能确认存在与参数位。2026-11-28 在 24.4 build 12 完成了 [Python 双实例检查](session.md)和 [实时建模与调参](feedback.md)。其余条目的证据仍以表中标注为准。历史证据见仓库 [COM 验证日志](../../../references/com-validation-log.md)和 [COM 测试参考](../com-testing.md)。

## Help 与 24.4 类型库共有的 20 个方法

| 操作 | 24.4 调用形状 | Help 页 | 证据及操作入口 |
|---|---|---|---|
| 关闭当前模型 | `CloseModel()` | 15-211 | 历史脚本用无参。Help 的 JScript 示例带路径，按 24.4 签名调用。 [模型文件](model-files.md) |
| 执行 SimTalk | `ExecuteSimTalk(code[, arg1[, arg2[, arg3]]])` | 15-212 | 带类型的单参数位代码调用已有实测。可选参数位有类型库证据，具体 Python 参数组合待实测。 [SimTalk](simtalk.md) |
| 读取路径的值 | `GetValue(path)` | 15-213 | Help + 类型库。核对 Python 返回类型及对象路径。 [属性与数据](values.md) |
| 查询运行状态 | `IsSimulationRunning()` | 15-214 | 历史实测。返回假也可能是提前停止。 [仿真](simulation.md) |
| 加载模型 | `LoadModel(path[, password])` | 15-215 | 单参数加载历史实测。加密模型参数待实测，密码不进入日志。 [模型文件](model-files.md) |
| 新建空模型 | `NewModel()` | 15-216 | 24.4 类型库和双实例脚本使用无参。Help 条目列路径，总表仍列无参。保存路径交给 `SaveModel`。 [模型文件](model-files.md) |
| 输出控制台日志 | `OpenConsoleLogFile(path)` | 15-217 | Help + 类型库。空路径结束输出。 [日志](diagnostics.md) |
| 退出实例 | `Quit()` | 15-218 | 历史脚本的会话清理路径。 [会话](session.md) |
| 延时退出 | `QuitAfterTime(milliseconds)` | 15-219 | Help + 类型库。独立临时会话待实测。 [会话](session.md) |
| 复位指定控制器 | `ResetSimulation(ec_path)` | 15-220 | 历史实测。随后重新确认运行参数。 [仿真](simulation.md) |
| 保存活动模型 | `SaveModel(path)` | 15-221 | 仓库记录为打包文件。保存后要在新实例重开及读回。 [模型文件](model-files.md) |
| 指定许可证类型 | `SetLicenseType(name)` | 15-222 | Help + 类型库。按现场已有授权配置；不会解决缺少许可证。 [会话](session.md) |
| 调整消息框策略 | `SetNoMessageBox(flag)` | 15-223 | Help 的文字与方法名和仓库用法对布尔极性描述不同。仓库脚本传 True；具体消息需要单独观察。 [会话](session.md) |
| 指定相对路径起点 | `SetPathContext(path)` | 15-224 | Help + 类型库。仅应用于 GetValue / SetValue。 [属性与数据](values.md) |
| 抑制启动 3D | `SetSuppressStartOf3D(flag)` | 15-225 | 历史用例已覆盖无界面与主动 3D 两种场景。 [会话](session.md) |
| 设置模型信任 | `SetTrustModels(flag)` | 15-226 | 布尔值可覆盖模型/库的访问设置。仅用于已审查模型。 [会话](session.md) |
| 设置值 | `SetValue(path, value)` | 15-227 | 仓库通过该方法写 Method.Program 后执行。属性与单元格的 Python 转换需读回。 [属性与数据](values.md) |
| 显示或隐藏窗口 | `SetVisible(flag)` | 15-228 | 历史脚本已使用。 [会话](session.md) |
| 启动指定控制器 | `StartSimulation(ec_path[, without_animation])` | 15-229 | 历史探针用控制器绝对路径。可选开关有类型库证据。 [仿真](simulation.md) |
| 停止运行 | `StopSimulation()` | 15-230、15-236 | Help + 类型库。用有界超时的长运行检查停止。 [仿真](simulation.md) |

## 24.4 类型库里的 11 个附加方法

以下签名中的 `path` 或 `flag` 以参数类型解释其形状。该 COM Help 章节未逐项说明下列方法。除已见仓库记录的两项外，先在独立夹具验证参数含义、返回值和副作用。

| 成员 | 类型库参数 | 用途或探针方向 |
|---|---|---|
| `GetCurrentProcessId` | 无 | 历史双实例回归验证不同 PID。 [会话](session.md) |
| `SetSuppressOpenGL` | 32 位整数 | 历史脚本传布尔值。主动 3D 用例按相应设置启动。 [会话](session.md) |
| `LoadModelWithoutState` | 字符串 | 用已保存运行状态的夹具对比普通加载后的时间及在制品。 [模型文件](model-files.md) |
| `StepSimulation` | 字符串 | 对比单步前后的事件及仿真时间，确定参数和边界。 [仿真](simulation.md) |
| `SetStopSimulationOnError` | 32 位整数 | 受控故障与正常夹具对照，检查是否停机。 [诊断](diagnostics.md) |
| `HasSimulationError` | 无 | 用正常和故障用例对照返回状态。 [诊断](diagnostics.md) |
| `SetCrashStackFile` | 字符串 | 先确认文件格式、触发条件和输出得失。 [诊断](diagnostics.md) |
| `SetTable` | 字符串 | Python COM 24.4 实测两张 DataTable 之间切换。 [属性与数据](values.md) |
| `GetTableCell` | 两个无符号整数，`col, row` | Python COM 24.4 实测整数、字符串、启用的行列标题及空值。 [属性与数据](values.md) |
| `GetJTExport` | 字符串 | 先确认参数、返回形状、许可证与 3D 依赖。 [诊断](diagnostics.md) |
| `TransferModel` | VARIANT | 类型库未说明契约。优先使用已知的保存、重开流程。 [模型文件](model-files.md) |

## 事件

| 24.4 事件 | 参数 | 证据 |
|---|---|---|
| `SimulationFinished` | 无 | Help 15-233 和类型库 |
| `SimTalkMessage` | 字符串 | Help 15-232 描述模型发出 `fireSimTalkMessage(...)`，类型库列的是 Python 应监听的事件名 |
| `MessageBox` | 字符串 | 仅类型库，触发时机与抑制设置的关系待实测 |
| `SimulationStepFinished` | 双精度数 | 仅类型库，数值语义及触发时机待实测 |

事件订阅不是同步方法。通过 [事件流程](diagnostics.md)在目标 Python 环境验证类型库包装、事件名称和消息泵。
