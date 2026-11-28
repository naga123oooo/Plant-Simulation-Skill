# 新建、加载、保存与重开模型

**适用任务**：生成新的打包模型、审查后打开已有模型、另存分析副本、验证持久化。

1. 新建用 `ps.rc.NewModel()`。24.4 类型库和仓库脚本均为无参签名。读到 Help 带文件名的条目时，文件名应由后续 `SaveModel(path)` 提供。
2. `ps.load(str(path))` 可用于已有 `.spp` 或 `.psfm` 中的 `$.spp`。加密模型的可选密码用 `ps.rc.LoadModel(str(path), password)`，密码从已有安全来源读入。该 Python 调用组合待实测。
3. 修改后用明确的全新 `.spp` 路径保存。仓库记录中 COM 保存的是打包文件。需要交付 `.psfm` 文件夹时，沿用 [YAML 建模流程](../building-models-from-scratch.md)。
4. 关闭并在新实例加载保存结果，检查被修改的属性和方法行为。文件存在用于确认保存产物，模型正确性通过读回与 COM 探针确认。

```python
from pathlib import Path
from psim import PlantSim

source = Path(r"D:\work\ReviewedModel.psfm\$.spp").resolve(strict=True)
output = Path(r"D:\work\ReviewedModel-copy.spp").resolve()
if output.exists():
    raise FileExistsError(output)
with PlantSim(trust_model=True) as ps:
    ps.load(str(source))
    original_name = ps.st("->string; return .Models.Model.Drain.Name")
    if original_name != "Drain":
        raise RuntimeError(f"Unexpected source signature: {original_name!r}")
    ps.rc.SaveModel(str(output))
if not output.is_file() or output.stat().st_size == 0:
    raise RuntimeError(f"Missing saved model: {output}")
with PlantSim(trust_model=True) as ps:
    ps.load(str(output))
    if ps.st("->string; return .Models.Model.Drain.Name") != original_name:
        raise RuntimeError("Saved model signature differs")
```

对于 `LoadModelWithoutState`，用一个已保存运行状态的专用夹具，在两套会话比较普通加载与候选加载后的仿真时间、在制品和参数。对于 `TransferModel`，当前仅知一个 VARIANT 参数，待取得参数契约和实例验证。

## 独立 SPP 实测

Plant Simulation 2404 build 12 通过 Python COM 从 `ExampleModel.psfm` 另存了一个 319,488 字节的独立 `.spp` 副本。保存前将 `MS1.ProcTime` 改为 25 秒，随后用新的 COM 会话直接打开该 `.spp`，核对 `Assembly` 存在、加工时间仍为 25 秒、仿真到达一小时，并读到 `Drain.StatNumIn = 52`。原模型文件未保存改动。

独立 `.spp` 可用 Python COM 或通用的 COM 探针和仿真脚本实时读取和运行。静态 YAML 校验、继承分析以及目前的 `agent/verify.ps1` 需要 `.psfm` 目录。要用这些静态工具分析打包模型，先从 Plant Simulation 另存为文件夹模型。
