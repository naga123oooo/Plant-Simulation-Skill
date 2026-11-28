# 从 Python 调用 SimTalk 和编辑模型

**适用任务**：执行带业务断言的运行探针、调用 Method、在内存里创建和连接对象。

1. 读 [SimTalk 风格](../simtalk-house-style.md)和 [常见错误](../gotchas.md)。先确认模型与对象路径。外部代码优先使用绝对路径，避免依赖 `current`。
2. 值探针格式为 `->类型; return 表达式`。版本、拓扑、状态和 KPI 各自定义预期值。调用无返回值的方法时，在同一个探针里验证业务副作用，或用更明确的统计计数检查控制是否执行。
3. `PlantSim.st(code)` 封装单代码参数。Help 15-212 和 24.4 类型库列出最多三个可选位置参数。需传参时可用 `ps.rc.ExecuteSimTalk("param n:integer -> integer; return n*n", 7)` 在隔离环境做一次 `49` 的断言。该 Python 参数编组待实测。
4. 创建类实例走 SimTalk `derive`，连接走 `.MaterialFlow.Connector.connect`。更新 Method 源码可用 `SetValue` 写 `".Models.Model.&MyMethod.Program"`，仓库的 `test_control_flow_syntax.ps1` 采用此方式。写入后直接执行方法验证期望值，需保存时再另存并重开。

```python
from psim import PlantSim

with PlantSim(trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedLine.psfm\$.spp")
    # 已审查的工作副本和确定不存在的名称
    found = ps.st('->boolean; return existsObject(".Models.Model.ProbeStation")')
    if str(found).casefold() != "false":
        raise RuntimeError("Expected a valid false object existence result")
    ps.st('.MaterialFlow.Station.derive(.Models.Model, "ProbeStation")')
    actual = ps.st('->string; return .Models.Model.ProbeStation.Name')
    if actual != "ProbeStation":
        raise RuntimeError(f"Station creation not proven: {actual!r}")
```

对连接改动再查 `NumSucc` 及 `succ(i)` 的目标。有多条出路时验证每条控制分支与产量守恒。需要持久化为可编辑的 `.psfm` 时，从已知种子构建 YAML 并用上述探针验证。Python 指令收到空值时，先判断方法是否按契约应返回值。加载成功不证明方法有效。

## 在 Python 启动的窗口里添加 Method

以下流程已在 24.4 build 12 实测。给 `PlantSim` 传 `visible=True` 启动可见的专用会话。换成自己的模型路径前先审查模型代码并确认目标 Frame 和名称。

```python
from psim import PlantSim, simtalk_bool

with PlantSim(visible=True, trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedModel.psfm\$.spp")
    path = ".Models.Model.PythonMethodProbe"
    exists = f'->boolean; return existsObject("{path}")'
    if simtalk_bool(ps.st(exists)):
        raise RuntimeError("Method name already exists")
    ps.st('.InformationFlow.&Method.derive(.Models.Model, "PythonMethodProbe")')
    if not simtalk_bool(ps.st(exists)):
        raise RuntimeError("Method was not created")
    program = "->integer; return 42"
    ps.rc.SetValue(".Models.Model.&PythonMethodProbe.Program", program)
    actual_source = ps.st("->string; return .Models.Model.&PythonMethodProbe.Program")
    if actual_source != program or ps.int(path) != 42:
        raise RuntimeError("Method source or behavior verification failed")
```

`&PythonMethodProbe` 引用 Method 对象，适用于写入和读回 `Program`。不带 `&` 的路径用于执行 Method。此次验证只修改了临时会话的内存模型。需要保留时按 [模型文件流程](model-files.md)另存并重开。用户已自行打开的窗口使用 [桌面窗口流程](existing-window.md)。本机未获得这些窗口的 COM 句柄，桌面新建和编辑 Method 也尚未实测。

## 用临时 Method 执行一批操作并读回

在已确认的 COM 会话中，调用 `ps.run_temporary_method(frame, body, return_type=...)`。先根据用户目标确定要读写的对象、字段和验收条件，再生成一段经过检查的 SimTalk 方法体。由 Python 添加返回签名，创建唯一临时 Method，写入并读回源码，执行后获取反馈，最后删除 Method 并验证清理。方法中的 `current` 可用于引用所在 Frame；用绝对路径可明确跨 Frame 的目标。

```python
# ps 已连接并加载目标模型，且仿真处于停止状态。
count = ps.run_temporary_method(
    ".Models.Model",
    """var dataTab:object := current.ProbeData
var changedRows:integer := 0
for var rowNo := 1 to dataTab.YDim
    dataTab[2,rowNo] := dataTab[2,rowNo] + 2
    changedRows += 1
next
return changedRows""",
    return_type="integer",
)
if count != 2 or ps.int(".Models.Model.ProbeData[2,1]") != 15:
    raise RuntimeError("Batch verification failed")
```

- 支持字符串、整数和布尔反馈。优先返回可解析的结果，包含实际读取值、修改数量或执行到的检查点。即使没有数据也返回明确的标记或行数。
- 24.4 中，外层整数或布尔调用可能把失败的内部方法转换成 `0` 或 `false`。该助手先通过字符串探针检验原方法反馈，再转换类型。合法的 `0`、`false` 可以保留，空反馈视为失败。
- 写入没有事务回滚。失败时可能已有部分业务数据生效。清理临时 Method 后，先读回相关数据再决定如何修正或重试。仍需在同一模型用独立探针核对关键值和业务影响。仿真回调或持久化逻辑使用正式 Method。
- 此流程需要已取得的 COM 句柄。用户已打开且无法附着的窗口仍走桌面流程。

可复跑的演示见 [live_data_example.py](../../python/live_data_example.py)，覆盖批量读、批量写、合法零值与布尔值，以及出错后的 Method 清理。
