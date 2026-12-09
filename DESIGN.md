# DaySpark 视觉与交互基准

唯一现行设计基准是冻结提交 `591c765874dd7595a7fd881f6d43dcf0eb32fca4` 的 [R9.1 可运行原型](design/opendesign/v1-r9.1-2026-11-29/index.html)。直接在浏览器打开入口；HTML、CSS、JavaScript 与所需资源保存在同目录。交互和业务语义由 [R9.1 规格](design/opendesign/v1-r9.1-2026-11-29/R9.1_SPEC.md) 解释，产品能力边界见 [SPEC](SPEC.md)。

原型包含本地模拟数据和模拟业务逻辑，账号与同步并非真实后端，原生通知与小组件不由原型完整模拟。它们用于理解设计，不能代替正式 Domain、Data、Sync、Server、MCP 或原生实现。冻结的原型与规格原样保留，其中历史阶段说明不代表当前工作状态。修复报告和原型验收记录仅为历史证据。

原型优先于旧 A2、D Final、v030、`ds.dart` 及旧视觉 token。正式 Flutter 组件可以重写；不以牺牲真实业务功能换取外观一致，也不修改冻结设计迎合旧代码。真实产品需在相同数据、时间、主题、语言、视口和交互状态下对照；自动测试通过不等于视觉验收。真实产品验收基础为 [tool/ui_acceptance](tool/ui_acceptance/README.md)，其现有隔离数据和参数不代表所有对照条件已实现。
