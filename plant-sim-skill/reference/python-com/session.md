# 管理 COM 会话与进程

**适用任务**：确定目标进程、启动专用会话、检查版本和 PID、配置 3D 和窗口、关闭自己的实例。

## 目标会话

- **脚本启动的会话**：`PlantSim()` 用 `DispatchEx` 请求创建 COM 对象。校验返回的 PID 是本次激活后出现的进程，再设置窗口和加载模型。同一个 Python 进程同时操作多份模型时，为每份模型保留独立句柄，核对 PID 不同，并用别名和模型标记登记。任务通过登记的句柄访问目标。退出上下文会清理脚本拥有的模型和进程。
- **用户已打开的会话**：`PlantSim.attach_active(pid, marker)` 尝试获取 COM 已注册的活动对象，只在 PID 及已知的唯一对象路径均匹配时返回。这里的标记必须能区分不同模型，例如事先在某个模型里设置的专用 Frame 路径。多个模型可能都有 `.Models.Model`，该路径无法作为身份。附着后，`st()` 每次调用都复核标记。退出只释放 Python 代理。接口没有按 PID 查找任意 GUI 实例的参数。

Windows 的 [GetActiveObject](https://learn.microsoft.com/en-us/windows/win32/api/oleauto/nf-oleauto-getactiveobject) 按 COM 类获取已注册对象。若取不到对象或 PID 不匹配，当前入口会停止。

2026-11-28 在 24.4 build 12 实测。Python 同时创建两个专用进程并加载 `ExampleModel.psfm` 与 `ShiftTest.psfm`，两份模型的 PID 与各自标记均匹配。只将前者的 `MS1.ProcTime` 从 12 秒改为 321 秒，后者读回仍为 60 秒。随后通过桌面进程打开同两份模型，窗口标题确认两份都已加载。在这一环境中，Python 的 `GetActiveObject` 返回 `0x800401E3 (Operation unavailable)`，ROT（运行对象表）枚举也未发现匹配的 Plant 条目。两个 Python 创建的 RemoteControl 会话同样无法通过这个入口重新获取。因此应保留创建时的句柄。要连接已打开的 GUI 模型，可另行验证模型端桥接，每个实例使用独立端点，握手核对 PID 和模型标识。

进程和 Python 线程分别管理。每个 COM 句柄在创建它的 Python 线程上使用。并行时，在各工作线程内初始化 COM（`CoInitialize`、`CoUninitialize`），并在同一线程释放句柄。对同一个模型串行执行读改写，避免 GUI 同时切换模型。使用 `ps.rc` 直接调用 COM 时，由调用方在执行前 `verify_target(pid, marker)`。

用户已打开的 GUI 模型可以走 [桌面窗口流程](existing-window.md)。24.4 双窗口实测证实，可用窗口标题和 HWND 确定目标，以 PID 和 GUI 线程 ID 核对归属，再在目标对话框调整并读回。

```python
from psim import PlantSim

# PID 来自所选实例，标记是用户已经确认的模型专用 Frame。
with PlantSim.attach_active(18472, ".Models.LineA_2026") as ps:
    print(ps.st("->string; return to_str(.Models.LineA_2026.EventController.SimTime)"))
```

## 启动专用会话

1. 指定目标 ProgID。24.4 使用 `Tecnomatix.PlantSimulation.RemoteControl.24.4`。在独立测试会话中运行，避免影响正在编辑的模型。
2. 常规静默运行使用 [PlantSim](../../python/psim.py)。它应用仓库的无界面配置，包括传 `True` 给 `SetNoMessageBox` 和抑制 3D。Help 15-223 对消息框开关的文字与仓库用法有歧义。遇到模态弹窗时，单独做有界的可见诊断。
3. 主动 3D 使用专门的夹具。需要在加载前控制窗口、3D 和 OpenGL 时，按 [3D 验证参考](../3d-transport-and-libraries.md)及对应专项脚本配置。仅设置 `visible=True` 的 `PlantSim` 仍抑制 3D。
4. 加载前按需要配置现场已有的许可证类型与模型信任。`SetLicenseType(name)` 使用实际获准的类型，`SetTrustModels(True)` 仅用于已审查模型。许可证错误和 COM 创建错误分别记录。

```python
from psim import PlantSim

with PlantSim() as ps:
    build = ps.int("version")
    pid = ps.rc.GetCurrentProcessId()
    if build // 10000 != 2400 or pid <= 0:
        raise RuntimeError(f"Unexpected Plant Simulation identity: {build}, {pid}")
    print({"build": build, "pid": pid})
```

**完成判据**：COM 返回目标版本和有效 PID，会话结束后按 `CloseModel()`、`Quit()` 顺序清理。验证两个会话隔离时先确认两个 PID 不同。需要专门验证 `QuitAfterTime(milliseconds)` 时，只在独立空实例上设定短定时，并用 PID 检查退出。其 Python 运行效果待实测。
