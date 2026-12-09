# DaySpark 技术架构

正式客户端是 Flutter 应用：`lib/` 包含 UI、领域写入、数据及平台集成；本地 Drift 数据库支持离线操作。`server/` 是 Dart 自托管同步与 MCP 服务；`packages/dayspark_contracts/` 保存共享协议，`packages/dayspark_recurrence/` 保存共享重复规则能力。`tool/dayspark_cli/` 与 `tool/mcp_stdio_wrapper/` 是客户端工具，原生工程位于各平台目录。具体接口与依赖以当前源码及各包配置为准。

客户端、服务器、同步和派生态有各自边界。界面应复用真实领域写入和数据路径；提醒和小组件需要随实际数据变化保持一致。数据库迁移、时区、跨设备身份、同步安全、签名、本地化与平台差异参见 [CONSTRAINTS](CONSTRAINTS.md)。同步部署见 [DEPLOY](DEPLOY.md)，MCP 见 [mcp-setup](mcp-setup.md)。

旧表现层不是架构约束。可重写视觉组件；真实业务能力和持久化语义须保留，后端确有缺陷或规则冲突时可以修复。
