# 收集控制台日志与订阅事件

**适用任务**：捕获控制台输出、收到仿真完成通知或模型消息。

## 控制台日志

Help 15-217 说明 `OpenConsoleLogFile(path)` 把 Console 输出送往文件，传空字符串结束。选新的日志路径，执行已审查的短探针，停止输出后检查文件中的标记。在 24.4 Python 路径上待实测。

```python
from pathlib import Path
from psim import PlantSim

log = Path("plant-console-probe.txt").resolve()
if log.exists():
    raise FileExistsError(log)
with PlantSim(trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedLine.psfm\$.spp")
    ps.rc.OpenConsoleLogFile(str(log))
    try:
        ps.st('print("PY_COM_CONSOLE_PROBE")')
    finally:
        ps.rc.OpenConsoleLogFile("")
if b"PY_COM_CONSOLE_PROBE" not in log.read_bytes().replace(b"\x00", b""):
    raise RuntimeError("Console marker missing")
```

## 事件探针

Help 15-232–15-235 介绍完成事件和从 SimTalk 发出的消息。24.4 类型库确认事件名为 `SimulationFinished` 和 `SimTalkMessage`。以下 Python 事件订阅待实测。使用脚本创建的专用会话。在启动或发消息之前订阅，保存订阅对象并泵送 Windows 消息，检查接收的内容。

```python
import time
import pythoncom
from win32com.client import WithEvents
from psim import PlantSim


class PlantEvents:
    def OnSimTalkMessage(self, text):
        self.received.append(text)

    def OnSimulationFinished(self):
        self.finished = True


with PlantSim(trust_model=True) as ps:
    ps.load(r"D:\work\ReviewedLine.psfm\$.spp")
    listener = WithEvents(ps.rc, PlantEvents)
    listener.received = []
    listener.finished = False
    try:
        ps.st('fireSimTalkMessage("PY_COM_EVENT_PROBE")')
        until = time.monotonic() + 5
        while "PY_COM_EVENT_PROBE" not in listener.received and time.monotonic() < until:
            pythoncom.PumpWaitingMessages()
            time.sleep(0.05)
        if "PY_COM_EVENT_PROBE" not in listener.received:
            raise RuntimeError("Did not receive the expected Plant Simulation event")
    finally:
        listener.close()
```

验证完成事件时复用短确定性模型，检查回调、规定终点和指标。只有回调不足以证明指标正确。类型库附加的 `MessageBox`、`SimulationStepFinished`、`SetStopSimulationOnError`、`HasSimulationError`、`SetCrashStackFile` 和 `GetJTExport` 见 [接口清单](api-inventory.md)。先用专用夹具确认事件、错误标记、文件输出以及版本差异。
