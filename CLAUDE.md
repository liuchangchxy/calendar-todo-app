# DaySpark 工程规则

跨工具入口是 [AGENTS.md](AGENTS.md)，项目接续从 [docs/START_HERE.md](docs/START_HERE.md) 开始。不要将本文件当作另一份产品或设计规范。

- Flutter 客户端以 Riverpod、Drift 和 go_router 为基础；服务器、共享契约和 recurrence 包分别位于 `server/`、`packages/dayspark_contracts/` 和 `packages/dayspark_recurrence/`。真实依赖和运行方式以源码、`pubspec.yaml` 及各包为准。
- 业务修改先更新 [SPEC.md](SPEC.md) 指向的相应规范，再改测试和实现；设计以 [DESIGN.md](DESIGN.md) 为准。变更时保留既有有效业务能力和数据语义。
- 数据库 schema 变化必须有保留用户数据的迁移及迁移测试；同步修改需验证跨设备身份、冲突与离线行为。签名和用户配置属于受保护资产。时区、本地化、通知和小组件的相关约束见 [CONSTRAINTS](docs/CONSTRAINTS.md) 和 [l10n 出口](docs/l10n-outlets.md)。
- 首次克隆后可运行 `scripts/setup-hooks.sh` 安装仓库钩子。代码变更的最低检查为 `dart analyze .` 和 `flutter test`；依改动覆盖相关子包、平台及真实产品。当前 CI 和脚本以 `.github/workflows/`、`tool/` 为准，不把 CI 成功当作产品验收。
- 发布、版本和部署属于单独操作，遵照用户授权与实际工作流；不要自行发布、合并或改版本。历史阶段计划及审查只供追溯，不是默认执行流程。
