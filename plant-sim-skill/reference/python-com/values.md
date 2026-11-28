# 读取与写入对象属性和表格

**适用任务**：读取参数、改变实验因素、读回属性或表格单元格。

1. 先用静态分析或 `existsObject` 确定绝对对象路径、属性类型、可写性和单位。`GetValue(path)` 返回 COM VARIANT，Python 中应检查实际类型。时间、枚举、对象引用和空值按目标版本的实测映射处理。
2. 用 `SetValue(path, value)` 写入可写属性，并立即用 `GetValue` 或带明确类型的 SimTalk 读回。修改只参考已认可的参数范围。需要持久化时走 [保存和重开](model-files.md)。
3. 绝对路径优先。`SetPathContext(".Models.Model")` 使随后的 `GetValue("Station.ProcTime")` 和 `SetValue(...)` 使用该起点。该设置的适用范围在 Help 15-224 限于这两个方法。

```python
from psim import PlantSim

with PlantSim(trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedLine.psfm\$.spp")
    path = ".Models.Model.Buffer.Capacity"  # 换成已确认的整数属性路径
    before = ps.rc.GetValue(path)
    ps.rc.SetValue(path, 5)
    after = ps.rc.GetValue(path)
    if after != 5:
        raise RuntimeError(f"Capacity readback failed: {after!r}")
    print({"path": path, "before": before, "after": after, "unit": "parts"})
```

## DataTable 和其它列表

- **少量单元格**：直接用 `ps.rc.GetValue(f"{table}[2,1]")` 和 `ps.rc.SetValue(f"{table}[2,1]", 13)`。顺序为列、行，内容从 1 开始。先查列类型并传入对应 Python 类型，写后用类型明确的 SimTalk 探针读回。
- **遍历指定 DataTable**：通过 `ps.rc.SetTable(table)` 选择后用 `GetTableCell(col, row)` 逐项读。选择状态随 COM 会话变化。切表或开始读取前明确选择目标表，避免交错读取。已启用行索引时第 0 列是行标题。已启用列索引时第 0 行是列标题。实测空单元格返回 `None`，不能按数值零处理。
- **大量数据**：用一次或分块 `ExecuteSimTalk` 在模型内读取 `XDim`、`YDim`、列类型和所需范围，再一次返回一批结果，减少跨进程调用。需要循环、多步操作或结构化反馈时，可走 [临时 Method 流程](simtalk.md#用临时-method-执行一批操作并读回)。示例中的制表符和换行仅适合值不含分隔符的受控数据。通用数据应使用可转义的结构化格式，保留空值与字段类型，并校验行数、列数和需要写入的范围。批量写入前读取原值，逐批校验写入结果。
- **其它列表对象**：先确认具体类。DataList、DataQueue、DataStack 的用途和操作可能不同。本次运行验证只覆盖 DataTable，不把 DataTable 的二维读写协议直接套给其它类。

## 本体属性、自定义属性和控制

| 目标 | 操作 | 验证 |
|---|---|---|
| 查询内置属性 | `putAttributeNamesIntoTable(t, true, false)` 取得名称与类型 | 读取所需字段，例如 `ProcTime:time`。这个接口给出候选属性，不代表所有值都可直接写。 |
| 查询自定义属性 | 用 `NumAttr`、`getAttrName(i)`、`getAttrType(i)` 枚举。普通值可用 `getAttribute(name)` 或经过核对的 COM 路径读取。 | 类型、当前值及单位符合预期。 |
| 写普通属性 | `SetValue(path, value)` 或 SimTalk `setAttribute`。新增自定义属性用 `createAttr(name, type)`。 | 在同一进程读回并比较。写入调用返回 `None` 是正常现象。 |
| 读取源码或调用自定义 Method | 用 `obj.&Name.Program` 读写源码，用 `obj.Name(args)` 执行。方法类型的自定义属性用枚举确认类型。 | 读回 `Program` 并断言有类型的返回值。 |
| 将 Method 挂到控制点 | 按控制点契约设 `EntranceCtrl` 或 `ExitCtrl`，回调需要事件上下文时让事件触发。 | 读回绑定，再运行模型确认时钟、回调命中和业务效果。 |

## 24.4 build 12 实测

运行 [live_data_example.py](../../python/live_data_example.py)。在专用临时 COM 会话里验证了直接 COM 单元格读写、两表切换、表头与空值、批量读回两行、`ProcTime` 与 `BatchLimit` 写回、自定义方法 `Adjust(37)` 返回 42，以及 `ExitCtrl := "self.OnLeave"` 实际运行。两分钟仿真内，回调命中 7 次，Drain 收到 7 件。回调源码使用绝对工位路径和离开工位的 `@`，以验证实际业务副作用。没有保存模型。
