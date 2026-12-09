# DaySpark 接续入口

从这里按任务读取下列入口；AI 工作原则见 [AGENTS](../AGENTS.md)。

| 问题 | 权威来源 |
| --- | --- |
| 产品定位、业务规则 | [SPEC](../SPEC.md)，详细行为见其链接的 R9.1 规格 |
| 数据、同步、MCP、备份和 Widget 契约 | [DATA_CONTRACTS](DATA_CONTRACTS.md) |
| 视觉、交互、运行中的设计 | [DESIGN](../DESIGN.md) |
| 技术架构与代码位置 | [ARCHITECTURE](ARCHITECTURE.md) |
| 工程和安全约束 | [CLAUDE](../CLAUDE.md)、[CONSTRAINTS](CONSTRAINTS.md) |
| 当前状态、缺陷与下一步 | [ROADMAP](ROADMAP.md) |
| 决策背景 | [DECISIONS](../DECISIONS.md)，历史决策不自动覆盖现行规范 |

## 唯一接续任务：Phase 3 正式 Flutter 表现层完整迁移

先完成 Today、Composer 等代表界面及视觉组件体系的质量收口，在真实产品上对照运行中的 R9.1；再迁移全产品并修复已知缺陷。代表界面尚未通过最终视觉验收，其他页面尚未完成表现层迁移。不要再做中间原型，也不要把现有截图或自动化通过当作最终验收。详细状态、缺陷及验收条件见 [ROADMAP](ROADMAP.md)。

开发前核对当前分支、工作区和源码。历史材料存于 `docs/archive/`、旧设计目录、历史计划和 Git 历史，仅在追溯时查阅；它们不构成现行指令。不要假设仓库里的历史完成报告仍反映现在。
