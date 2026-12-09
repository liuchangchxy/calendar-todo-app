# DaySpark 当前状态与待办

本文件记录当前状态和待办，不重复维护产品规则。产品、设计和工程入口见 [START_HERE](START_HERE.md)。

## 当前阶段

**PR #124：R9.1 全产品业务语义统一与质量收口。** 分支 `feat/r9.1-frontend-rebuild`。R9.1 表现层已在新前端重建；当前不是重新设计或再建前端，而是把旧界面中成熟的业务编排恢复到共享业务能力，统一截止/逾期、重复实例投影、保存、完成/撤销、计划执行与跨页面状态，同时继续收敛视觉与交互偏差。开启工作时先核对实际 HEAD 与未提交改动。

### 本轮已收口（产品可用性与交互一致性）

按真实源码与 `dart analyze .`、`flutter test`（642 项）复核后关闭：

- **工具栏与布局**：日历头在月/周/日间共享同一布局；标题固定宽度，待安排开关预留位置，切换视图不再跳动。
- **同步状态**：顶栏、账号页、设置与「我的」共用 `R9SyncState`，待上传队列计入 Pending；顶栏与「我的」显示同一真实状态，失败点可直达账号页。
- **反馈生命周期**：所有 SnackBar 走 `showR9SnackBar`，新反馈替换旧反馈且不再持久驻留；可操作消息 5 秒、普通成功 2 秒，无障碍模式下延长；切换语言时清空遗留提示；Undo 捕获 `ProviderContainer`，跨页/切标签后仍可撤销。
- **完成与撤销语义**：只有明确的 Undo 恢复本次完成释放的 Allocation，普通取消完成不再复活历史计划；恢复按完成身份（completion timestamp）精确匹配，不会恢复更早完成或用户后来取消/改期的计划。
- **优先级层级**：行、详情、Composer 统一用旗帜图标与高/中/低语义色；Priority 不再只用颜色或 `!` 表达，且与逾期状态分开。
- **符号语义**：事件、计划执行、截止、提醒、重复、优先级、待办各用固定图标；账号用人物轮廓、帮助用问号；完成圆圈只承担完成。
- **月历时间**：月格内事件与计划执行都显示同一时钟格式；计划执行使用实心点，不再出现无含义的空心方框。
- **草稿与详情上下文**：新入口不再静默清空已填草稿；继续、新建、确认覆盖三种意图由用户选择；打开设置/账号不清空已选详情。
- **时间语义**：全天事件存储为排他结束、界面按最后一天显示，深链/提醒带入的结束日期按含当日解释，修复 +1 天偏移；Composer 默认时间向上取整到下一个半点，不再落到 00:00；Event Time Picker 对非法结束给出明确原因。
- **安排占用**：Schedule Picker 的“当天已有安排”包含全部 Event 与全部有效 Allocation（其他 Todo、其他日历、重复实例），不再截断为 5 条；计划建议基于该占用计算空闲，并按 occurrence 重新校验。
- **计数与筛选**：待办标题计数、日期条计数、分组与筛选列表来自同一集合；隐藏日历不再产生入口数量与列表内容不一致。
- **重复事项**：从某次 occurrence 打开、安排与 AI 拆分都携带实例身份；occurrence 选择器可回看更早实例；截止与重复规则冲突时先解释并由用户确认调整或保留。
- **重复提醒**：改为「纯规划 + 平台差分」投递：稳定槽位、全局容量、滚动预排期、独立 Snooze、显式提前量规则与 schema v20 迁移；无进程内推进计时器，重启/回前台/同步批次都重新收敛。完成或跳过一次后取消该次提醒，并按正确 occurrence 身份安排下一次。实施与最终验收见 [证据](evidence/r9.1-2026-12-08-recurring-reminder-acceptance.md)。
- **加载/失败/空态**：Today、待办、Planning、设置统计、回收站与搜索区分首次加载、真正为空、刷新失败与“有旧数据但刷新失败”；失败保留旧数据并提供重试。
- **AI 写入**：Apply 在一个事务内完成，失败整体回滚并恢复可重试状态；允许部分成功时提供整体 Undo 与失败项；AI 拆分子任务由用户勾选，所选子项原子写入。
- **保存可靠性**：编辑器在读取日历等异步依赖前就进入保存态，阻止重复提交；数据库提交后不再因附件上传/清理失败误报“未保存”；附件上传失败显示 local-only 并可重试。
- **通知权限**：通知设置读取系统真实权限状态，从系统设置返回后重新读取，不再用本地开关假装已授权。

## 已知问题与待确认

以下为仍需真实设备或特定环境才能闭合的问题，不是范围上限：

- **平台实测**：Android widget 启动器布局、iOS 通知冷启动及 widget / Quick Add 交互仍需真机或模拟器证据；Windows Android 验收与 APK 构建优先派到 Windows 环境；旧 CI 或构建通过不代表这些交互已验收。
- **原生入口**：外部深链、通知动作与 Widget 创建的端到端路径需在真实设备上复验；本轮已修正代码侧的身份与失败保留契约，但平台层仍待证据。通知的排期/报告/取消已在 macOS 用真实插件验证；Android 与 iOS 的真机投递、精确闹钟、设备重启与通知动作仍未验收。
- **跨设备同步**：多人/多设备的冲突与离线合并仍以服务器与真实账号环境为准；本机验证覆盖的是状态显示与失败提示，不等同于同步语义全链路验收。
- **后台同步**：已重建为系统后台任务（P5-b）。Android 用 WorkManager 周期任务，iOS 用 `BGAppRefreshTask`；后台 isolate 复用同一 `SyncEngine`、`AuthSyncApiClient`、游标/快照、deviceId、outbox 与附件补传，未登录/未配置服务器/同步关闭时直接跳过且不建数据库、不发请求；登出或关闭同步会取消任务。前台恢复同步与 15s 兜底保持不变。注册/取消幂等，网络失败交由系统重试。验证方式（真实结果）：`test/domain/sync/background_sync_test.dart` 9 项（注册幂等、门控、后台 push/pull、失败重试、离线游标追赶、前台恢复）、`test/domain/providers/background_sync_provider_test.dart` 4 项（登录启用、任一门控关闭即取消、登出取消、重复重建不重复注册）、`test/architecture/background_sync_platform_config_test.dart` 6 项（workmanager 依赖与 Web 条件导入、后台入口 `vm:entry-point`、周期任务约束与 `keep` 策略、Android 权限、iOS BGTask 标识/后台模式/插件注册）；`flutter test` 690 项全绿；`dart analyze .` 零 issue（contracts / recurrence / server / mcp_stdio_wrapper / dayspark_cli 各自 analyze+test 也全绿）；`flutter build apk --debug` 成功（产物含 `androidx.work.WorkManagerInitializer` 与 `SystemJobService`）；`flutter build ios --simulator --debug` 成功，产物 `Runner.app/Info.plist` 已含 `UIBackgroundModes=fetch` 与 `BGTaskSchedulerPermittedIdentifiers`；`flutter build web` 成功且产物不含后台入口（条件导入生效）。后台 isolate 与 UI 同时开库，故 `openFlutterDatabase` 设置 WAL + `busy_timeout=5000` 降低锁冲突。**限制**：系统调度是 best-effort，不承诺实时；真机上的 Doze/配额、设备重启与 iOS 实际投递仍未验收，iOS 侧只证明了配置正确与可编译。

Phase 3 / PR #123 的差异清单与阶段证据（`docs/evidence/r9.1-phase3-*`、`docs/evidence/r9.1-integration/`）是历史资料，不再作为当前验收清单；其中仍然真实的缺陷已并入上述问题域。其他历史待办保留在 [历史路线图](archive/baseline-2026-12/ROADMAP-legacy.md)，状态可能过期。

## 历史资料

A2、D Final、v030 和旧阶段的设计、计划、审查及截图是历史资料，不是现行视觉或任务指令。原始业务规范与 Core UX 快照位于 `docs/archive/baseline-2026-12/`；其他历史证据保留在原位置或 Git 历史。设计冻结资产中的修复报告是原型历史，不是现行产品规格。
