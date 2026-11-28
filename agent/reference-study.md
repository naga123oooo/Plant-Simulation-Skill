# 参考库调研

研究对象为 CrazyCarlG 的 Plant Simulation Skills 2.0。查阅了 README、Agent 定义、路由表中的 11 个技能说明、COM 启动器、RAG 包装器、代表性的 TCP 执行和结构读取脚本，以及配置和依赖说明。Agent 定义在提交 `260bcb2cd9aa0cf1414dce89ec7fb1339cacd98a` 下核对。 [仓库](https://github.com/CrazyCarlG/skills_of_plant_simulation) · [固定版本的 Agent 定义](https://github.com/CrazyCarlG/skills_of_plant_simulation/blob/260bcb2cd9aa0cf1414dce89ec7fb1339cacd98a/agent/plant-simulation.agent.md)

| 参考库的做法 | 我们的实现 |
|---|---|
| 一个 Agent 按用户意图选择技能。启动、连通性、语法、执行、写入和读取分别处理。 | 同样保留单一入口。按工程任务路由，用户可以从资料、已有模型、实验结果或纯知识问题进入。模型读写和执行仍由现有 Skill 和脚本负责。 |
| Copilot-Full 提供可选的独立知识服务。包装器检查就绪状态并收敛流式输出。 | 从本地已验证参考开始，缺项走 Help 路由。资料注明来源和版本。无需知识查询的任务直接走本地流程。 |
| 用 COM 打开 2606 模型并注入桥接库，通过 ping 确认连接，再运行 TCP 操作。 | 保留 24.4 的 PowerShell RemoteControl。每个探针有加载目标、版本、返回值和退出状态。将来确需持续连接已有 GUI 模型时，再验证该集成方式。 |
| 语法检查、实际执行、写 Method、读取对象树和读取日志各有成功判据。 | 结构分析离线解析继承和物流图。修改后的方法需要带返回类型的调用，相关场景还要运行仿真并断言 KPI。成功判据写入验证计划。 |
| 最终答复区分文档知识、实测和推论。 | 加入资料来源、转换、工程假设、实验运行条件和失败证据。报告能沿着输入记录、契约、模型、检查 ID 和场景结果回溯。 |

参考库的核心验证链路是文档查询、连接引擎、执行或读取 SimTalk。当前项目的目标还包括把业务输入编成工程契约、构建生产机制、设计实验并总结工程结论。首版将流程规则写在 Agent 内，把现有 Skill 作为 24.4 适配器。跨引擎约定先聚焦实体、路线、资源、日历、指标和验收语义，Plant 专用字段仍由原契约和工具验证。

输入数据与工作结果默认保留在任务目录。参考库的 `rag_ask.py` 会主动收集运行模型的上下文后发送给知识服务，接入类似服务前需要单独决定可发送的字段。参考库各项说明用于架构对照，其代码、桥接库和部署配置均由各自项目维护。 [知识包装器](https://github.com/CrazyCarlG/skills_of_plant_simulation/blob/main/skills/local-get-rag-knowledge/scripts/rag_ask.py) · [启动器](https://github.com/CrazyCarlG/skills_of_plant_simulation/blob/main/skills/local-window-com-start-plant-simulation/scripts/start_plant_simulation.py) · [执行技能](https://github.com/CrazyCarlG/skills_of_plant_simulation/blob/main/skills/local-simtalk-runsimtalk/SKILL.md)
