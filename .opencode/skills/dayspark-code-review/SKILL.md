---
name: dayspark-code-review
description: 按变更风险审查 DaySpark 的业务、数据、同步、安全、跨平台与本地化。
compatibility: opencode
---

# DaySpark 审查

先读 `docs/START_HERE.md`，按变更读取现行规格、设计、源码和 `docs/CONSTRAINTS.md`；以实际证据判断，不把历史规则或旧实现当作视觉权威。优先检查用户行为和数据完整性：数据库迁移与恢复、同步身份及冲突、重复实例、提醒与小组件派生状态、签名与密钥、平台差异、本地化、失败与重试。界面变更须对照真实 Flutter 产品与 R9.1 原型，保留正式业务能力。根据风险选择验证强度，报告具体发现、证据和未验证范围；测试数量或 CI 状态不代表产品验收。
