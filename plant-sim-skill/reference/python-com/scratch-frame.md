# 用临时 Frame 组织实时模型任务

临时 Frame 是运行中模型的工作区。它把任务临时创建的 Method、DataTable 和中间对象集中在一个可删除的位置。SimTalk 仍可以通过绝对路径访问模型其它位置。删除工作区会清理其中的对象，已经应用到工作区之外的调整需要单独恢复。需要隔离对业务模型的影响时，在独立 COM 实例中加载副本。

| 模型入口 | 工作方式 |
|---|---|
| 磁盘上的 `.psfm` 文件夹 | 可直接解析或编辑逐对象 YAML。要验证运行行为，再通过 COM 加载目录里的 `$.spp`。 |
| 独立 `.spp`，或通过 COM 加载的 `.psfm` | Python 持有 COM 句柄后，可在当前内存模型中创建并清理临时 Frame。 |
| 已打开的窗口 | 同一 COM 控制程序仍持有原会话句柄时，可在该实例里使用临时 Frame。本机 24.4 的手动打开窗口无法通过 `GetActiveObject` 附着，需走已验证的桌面操作。桌面创建并执行临时 Frame 和 Method 流程仍待验证。 |

## 运行顺序

1. 确认会话及父 Frame，并确保仿真已停止。由 `ps.temporary_frame(parent)` 创建唯一的 `AgentScratch_…` 子 Frame。
2. 在其中用 `ps.run_temporary_method(frame, body)` 执行读取、转换或计算。方法里的 `current` 指向临时 Frame。从业务模型读取时使用明确的对象路径。需要多步传递数据时，把结果放入工作区的 DataTable。
3. 在退出上下文前取回 Python 需要的反馈。将候选调整与验收条件比较。若用户要求应用改动，写入指定的业务对象，然后独立读回核对。
4. 正常或异常退出时，助手删除临时 Frame，并验证路径已不存在。业务修改需要持久化时，在临时 Frame 清理确认后保存。清理无法确认时会报告 Frame 路径。

```python
with ps.temporary_frame(".Models.Model") as scratch:
    count = ps.run_temporary_method(
        scratch,
        """var tab:object := .InformationFlow.DataTable.derive(current, "WorkData")
tab.setDataType(1,"real")
tab[1,1] := .Models.Model.MS1.ProcTime
tab[1,2] := tab[1,1] + 5
return tab.YDim""",
        return_type="integer",
    )
    if count != 2:
        raise RuntimeError("Expected the source and proposed values")
    proposed = ps.real(f"{scratch}.WorkData[1,2]")
```

24.4 build 12 独立打包 `.spp` 实测通过。读取原工位加工时间 25 秒，在临时表内计算候选值 30 秒并读回。分别用正常执行和故障 Method 验证了临时 Frame 被删除、父 Frame 对象数恢复，原工位值及源文件哈希一致。

可用 [scratch_frame_example.py](../../python/scratch_frame_example.py) 对已审查的打包 ExampleModel 复跑，例如 `python plant-sim-skill/python/scratch_frame_example.py <path-to-ExampleModel.spp> --visible`。
