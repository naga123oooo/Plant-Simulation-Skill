# 运行仿真、停止和比较方案

**适用任务**：复位、运行和观察模型，执行有完整测量窗口的参数实验。

1. 固定控制器绝对路径、计划终点、预热、指标单位和场景参数。准备可独立重置的试验会话。
2. 用 `ResetSimulation(ec_path)` 复位，随后确认 `RealTime = false` 和 `End`，避免复位将设置恢复。再调用 `StartSimulation(ec_path)`。有动画需求时另行验证 Help 的可选参数和实际 3D 状态。
3. 轮询 `IsSimulationRunning()` 必须有超时。到期可对本会话调用 `StopSimulation()`，并记录此次失败。返回假后仍需独立核对时钟和指标。
4. 每个场景从干净基线加载。读回参数。若 ResetCtrl 或 InitCtrl 会覆盖因素，在其生效点再次核对。每次观测保存场景标识、版本、测量窗、随机种子或确定性前提、结果和状态。失败或提前停止的运行不能进入统计比较。

```python
from psim import PlantSim

with PlantSim(trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedLine.psfm\$.spp")
    if not ps.simulate(".Models.Model", "24:00:00", max_wait_s=120):
        raise RuntimeError("The required simulation horizon was not reached")
    finished = ps.int(".Models.Model.Drain.StatNumIn")
    if finished <= 0:
        raise RuntimeError(f"Expected positive throughput, got {finished}")
    print({"finished_units": finished, "end": "24:00:00"})
```

`simulate()` 用于脚本持有的会话，复位后核对 `RealTime` 和 `End`，超时会请求停止，并在运行结束后核对仿真时钟。若目标是观察 GUI 当前运行，用 `IsSimulationRunning()` 和时钟探针读取状态。COM 调用自身若被模态界面等问题阻塞，轮询超时可能无法触发。单独运行批次进程时为整条命令也设置上限。

`StepSimulation` 当前只有类型库签名。先用已知首个事件的小模型，记录调用前后时钟与对象状态，并验证每次推进量。实验设计与 KPI 口径见 [统计与实验](../statistics-experiments-and-data.md)。
