# Plant Simulation 2606 中文内容包

依据：`docs/PlantSimulation2606_ReleaseNotes_ENU.pdf`（19 页）。以下内容按“对用户影响”重新归纳，并非逐条翻译。

## 一句话结论

Plant Simulation 2606 的主线非常清晰：产品正式转向纯 3D 工作流，同时补强本地 AI 编程、物流对象、3D 建模、Python/工业通信和 SimTalk 开发能力；升级收益明显，但旧模型必须重点排查 2D 专用逻辑和若干行为变化。

## 五类重点

### 1. 全面进入 3D 时代（发布说明第 2、10-12、14-15 页）

- 2606 终止对 2D 可视化的支持，只使用 3D 可视化。
- 打开 `2D Only` 或 `2D and 3D` 模型时，系统会自动转换为 3D，并尽量保留原有视觉效果。
- 仅适用于 2D 的 SimTalk 方法、属性和只读属性会触发 Method Debugger，需要人工改造。
- Display Panel、部分图标编辑和 2D 动画相关入口被移除。
- 3D 侧新增物料流方向显示、连接编号、图形组能力、标准 6 轴机器人、自动桥接长度型对象、`Init` Pose 自动应用和 VR 体验改进。

### 2. 新增本地 Copilot（第 3-4 页）

- Copilot (local) 面向 SimTalk 源代码编写提供辅助。
- 需要从 Siemens Software Center 单独下载、安装并配置。
- 配置后会替代内置 Copilot，窗口标题显示为 `Copilot (local)`。

### 3. 物流与资源对象更贴近真实行为（第 5-7 页）

- PickAndPlace 新增 `Use Kinematics for Times`，可用运动学计算时间。
- 物料流对象新增 `LastEntryTime`；Source、Turntable、Converter、Transporter 等增加新的状态或控制接口。
- Container 作为 Workpiece Carrier 时可承载任意数量的工件；AssemblyStation 会依次处理所载工件。
- AssemblyStation 的 `New MU` 和 Entrance Control 行为有变化；PlaceBuffer 的 `outIn` 检查更严格。
- Workplace 的 Load Control 在工人已位于 Workplace 时也会被调用。

### 4. Python、数据访问和工业连接更规范（第 8-9 页）

- 文件夹模型中的 PythonModule 代码改为单独保存到 `.py` 文件，`__file__` 指向该文件路径。
- DataTable 的 Python 切片返回规则统一：只要索引中包含切片就按行返回列表；行列都为范围时返回嵌套列表。
- Socket Interface 新增 IPSec 选项与 `UseIPSec` 属性。
- OPC UA 对象新增 `setImportLevel`。
- HtmlReport 新增拼写检查和 `refresh`；Dialog 新增 `deleteItem`；SankeyDiagram 可显示 AGV 流。

### 5. SimTalk 开发效率与容错能力提升（第 13 页）

- 新增 `strReplace`、`getExecuteSilentError` 和 EventController 的 `IsFinished`。
- Array 新增 `copyFromList`、`copyToList`。
- SimTalk 2.0 的 `forLoop` 头部赋值可使用 `=`，不再只限 `:=`。
- `~=` 可比较对象和对象上的存储位置。
- `str_to_obj` 遇到无效对象路径时不再报错，而是返回 `void`。
- HTTP 请求默认连接超时从 60 秒降至 10 秒，发送和接收超时从 30 秒降至 5 秒。

## 升级前必须检查

1. 搜索并替换全部 2D 专用 SimTalk、动画属性、Display Panel 依赖和图标逻辑。
2. 回归测试 AssemblyStation、PlaceBuffer、Workpiece Carrier、Workplace Load Control 等行为变化。
3. 检查 PythonModule 的路径、打包、版本控制和 `__file__` 使用方式。
4. 检查依赖 DataTable 切片形状的 Python 代码。
5. 检查 `str_to_obj` 的错误处理，以及 HTTP 调用是否依赖旧的长超时。
6. 浮动许可证环境需使用 Siemens License Server 5.0.0 或更高版本。
7. 统计口径已变化：用户自定义属性和 Variable 的值只有持续时间大于 0 才计入统计。
8. 帧率由系统自动确定，`setAnimationRefreshRate` 不再受支持，调用不会产生效果。

## 可直接发布的 Post 文案

Plant Simulation 2606 来了。这次更新不只是功能叠加，更像是一次工作方式的切换：产品正式进入纯 3D 时代，旧的 2D/混合模型在打开时会自动转换，但所有 2D 专用 SimTalk、动画和显示面板逻辑都需要重新检查。

与此同时，2606 新增了可独立部署的 Copilot (local)，让 SimTalk 编写拥有本地智能助手；物流与 3D 建模也更贴近真实场景，包括机器人运动学驱动时间、工件载具支持多个工件、长度型对象自动连接、标准 6 轴机器人与更顺畅的 VR 体验。

开发侧同样值得关注：PythonModule 代码改为独立 `.py` 文件，DataTable 切片规则更统一，Socket Interface 支持 IPSec，OPC UA 增加导入级别控制；SimTalk 则新增 `strReplace`、静默执行错误读取、数组复制能力和更灵活的循环语法。

如果你准备升级，建议不要只做“模型能打开”的检查。2D 迁移、AssemblyStation/PlaceBuffer 行为、Python 文件路径、DataTable 返回结构、HTTP 超时和许可证服务器版本，都应该进入完整回归测试清单。

#PlantSimulation #DigitalTwin #Simulation #SimTalk #IndustrialAI #3DModeling #Manufacturing

## 海报配文建议

- 海报 1：最大的变化不是新增功能，而是 2606 正式告别 2D 可视化。自动转换只是起点，旧模型的 2D 专用逻辑仍需逐项验证。
- 海报 2：Copilot (local) 将 SimTalk 编程辅助带到本地部署场景，但需要单独下载安装和配置。
- 海报 3：从机器人运动学到多工件载具，再到自动连接和 VR，2606 让物流与 3D 建模更高效、更贴近现场。
- 海报 4：独立 `.py` 文件、统一的 DataTable 切片、IPSec 与 OPC UA 控制，让 Python 和工业连接链路更清晰。
- 海报 5：`strReplace`、静默错误读取、数组/循环增强和更短的 HTTP 超时，都是开发者需要立即了解的变化。

