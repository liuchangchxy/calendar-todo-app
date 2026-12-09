# DaySpark User Feedback Log / 用户反馈记录

**TL;DR / 快速了解**
- 2026-10-06：重复 Todo 架构回正：实例完成状态按 `(series syncId, occurrenceId)` 稀疏存储；完成/撤销只影响选定 occurrence；新 schema v14 不推断旧 `COMPLETED` series 的实例；同步、Busy Time 与 MCP 同步接入。PR #2 已建立；本轮 hard-delete 生命周期、MCP occurrence 查询与 missed-obligation 语义修正由 PR 更新承载。
- 本文件记录所有用户反馈及其修复，按版本倒序排列
- 最新版本 / Latest: **v0.34.0+34** — 全产品 UX 收敛收口：以 A″ 定稿为视觉参考、在真实 Flutter 中统一今天 / 待办 / 日历 / 时间槽 / composer / 详情 / 表单 / 设置的行为与状态；语义冻结为 SPEC §3.1.1「用户动作 × 唯一领域写入」12 行表；真机（MuMu）走查暴露并修掉日历头部挤压与月格溢出；三项产品裁定结案（FAB 直建 Event、捕获行底色 surface-2、补齐 6 个 l10n key） / Whole-product UX convergence: A2 stays the visual reference while the real Flutter app converges behavior and states across Today, Todos, Calendar, the slot sheet, the composer, details, forms and Settings; semantics are frozen as SPEC §3.1.1's twelve-row "user verb → single domain write" table; a real-device (MuMu) walkthrough exposed and fixed the calendar header squeeze and the month-cell overflow; three product rulings are closed (the FAB creates an Event directly, a captured row uses surface-2, and the six missing l10n keys are added)
- 上一版本 / Previous: **v0.33.0+33** — A″ 最终实现：按 OpenDesign A″ 定稿（`design/opendesign/a2-visual-rebase-2026-11-15/`）在 Direction C 视觉语言上重建 今天 / 待办 / 日历 三页，Today 只读真实今天、待办按日期与日历共享唯一 `browseDate`、截止与计划执行严格分离、同日同条只出现一次；删除旧的日历/待办组件与 9 个对应测试，迁移 20 个测试，新增日历页测试与整页截图工具 / A2 final implementation: Today, Todos and Calendar rebuilt on the Direction C language from the final OpenDesign A″ prototype — Today reads only the real clock, Todo-by-date and Calendar share one browseDate, deadline and planned execution stay separate, and the same Todo appears once per day; the old calendar/todo widgets and their nine test files are gone, twenty tests migrated, plus new calendar-page tests and a whole-page screenshot harness
- 更早 / Earlier: **v0.31.0+31** — 按 OpenDesign v030-v2 重写表现层：设计令牌（bg `#f3f3ef` / surface `#fdfdfb` / ink `#1b1b18` / primary `#2d4f7c`）、`lib/ui/design/ds.dart` 组件库、今天 / 日历 / 待办 / 详情 / 表单 / 搜索 / 设置 / 回收站 / 日历与标签管理全部重排，手机单日日历视图与共享日期条，桌面 236px 侧栏 + 主区 + 详情面，Android 生产小组件改为新色板与 18dp 圆角底 / Presentation rebuilt from the OpenDesign v030-v2 prototypes: new token set, a `ds.dart` component library, every page (Today, Calendar, Todos, details, forms, Search, Settings, Trash, calendar and tag management) relaid out, a phone single-day calendar view with a shared day strip, a 236px desktop rail with a detail pane, and Android production widgets on the new palette with 18dp rounded surfaces
- 更早 / Earlier: **v0.25.0+25** — Debt 2 unified event seam: every in-process record write now publishes a post-commit domain event (record-applied/record-removed); remote reschedule re-arms local reminders, remote delete cancels queued notifications, event-trash restore re-arms (incl. after a local soft delete — reminder rows are now kept, symmetric with todos); three ad-hoc invalidation channels collapsed into one seam with a single-write-entry guard and an emptied ratchet baseline / 债务2 统一事件缝：进程内一切记录写入改为"写入即登记、提交后发布"的领域事件；远端改期重挂本机提醒、远端删除撤销已排队通知、事件回收站恢复重挂（含本地软删后再恢复：提醒行改为保留，与待办侧对称）；三条临时通道收敛为一条缝 + 单写入口守卫 + 棘轮基线收敛为空
- 最新流程改进 / Pipeline: **门禁总账 + 变异实证（一条没红过的门禁视为不存在）+ 出口清单 + 流程文档五件** — 2026-10-01
- 查看 `docs/ROADMAP.md` 获取功能全景，`docs/CONSTRAINTS.md` 获取技术约束

---

## Unreleased — 云盘同步核心与 WebDAV / Cloud-drive sync core with WebDAV

**用户反馈原文 / User feedback:** 「Task 3：六大云盘同步」中不依赖开发者账号的另一半。六家托管云盘仍需要账号持有人注册应用并走 OAuth，本轮先把 provider 无关的同步核心与 WebDAV 落进 R9.1 产品，并复用 PR #98 的可靠设计，不搬旧设置 UI。

- [x] **共享仲裁**：字段级 LWW、tombstone vs upsert、同秒 `opId` 仲裁移到 `packages/dayspark_contracts/lib/src/lww.dart`；`server/lib/src/sync/lww.dart` 改为再导出，服务端与客户端只跑一份实现。
- [x] **云盘核心**：`cloud_sync_state` 定义 `dayspark.cloud.v1` 文档与 `mergeCloudOps`，写入时刻取 `max(墙钟, mergedAt + 1s)`；`cloud_sync_engine` 执行读 → 合并 → 条件写 → 412 重试（最多 3 次）→ 经 `SyncApplier` 在 `RecordScope` 落地。
- [x] **WebDAV**：`If-Match` / `If-None-Match`、`MKCOL`、Basic Auth；服务端不暴露 ETag 时明确失败，绝不退化成盲覆盖。
- [x] **同步源选择**：R9.1「账号与同步」页选择自托管 Server / WebDAV、配置地址与凭据、立即同步；同一时间只有一个传输。换源清 cursor / snapshots / ETag 并全量重登记现存行，同时把本地 `serverRev` 归零，避免旧服务端版本号污染新目标。
- [x] **首轮与全量类型**：云端首轮覆盖日历、事件、待办、Allocation、实例状态、提醒、标签、附件与标签关联；不再漏掉日历实体。
- [x] **测试**：新增云同步状态 / 引擎 / WebDAV 后端单测与 R9 账号页 widget test（同步源切换、WebDAV 表单、凭据只进安全存储、非法地址拒绝）；既有 `test/ui/r9` 与 `test/domain/sync` 全绿。
- [ ] **未实现**：六家托管云盘 OAuth（缺内置 client ID，百度 / 115 / 夸克还有账号侧门槛）；云端路径的服务端业务规则；真实 WebDAV 服务与两真机 E2E。详见 `docs/cloud-sync-providers.md` §6。

## v0.34.0+34 — UX Convergence Close-out / UX 收敛收口

**用户反馈原文 / User feedback:** 「全产品 Flutter UX 收敛」——以现有 OpenDesign 视觉原型为视觉参考、以真实 Flutter 实现为设计介质，先统一产品语义（待办 / 日程 / 计划执行 / 日历 / 提醒 / 截止 / 完成 + 10 个动词），再按完整用户任务单元收敛所有真实状态；大幅使用 subagent 并行，每个 subagent 必须真实调用 OpenDesign；在 Windows / Android（MuMu）/ Web 上增量验证并当场修；视觉方向冻结，不新增功能面。收口时追加三项裁定：「日历 FAB：按 SPEC，直接新建 Event」「新捕获行底色：用 surface-2」「6 个缺失 l10n key：现在补齐」。

- [x] **语义冻结**：`SPEC.md` §3.1.1 新增 12 行「用户动作 → 唯一领域写入 → 禁止发生」对照表（创建 / 编辑 / 安排 / 改期 / 取消安排 / 完成 / 撤销完成 / 删除 / 恢复 / 截止 / 提醒 / 改排不改提醒）。
- [x] **今天页**：捕获写裸 `Todo`（无截止、无计划）；捕获行整行可点、5 秒内原地保留并给行内「撤销 · 标签」；一勾双完时 meta 记录完成时刻与原截止；四节各自判空；「接下来 / 已逾期」>3 项折叠；投影失败给重试，有旧值时降级为「陈旧列表 + 重试条」；桌面未安排预览上限 3。
- [x] **待办页**：右缘 ghost「安排」直达 schedule 模式，标题仍开详情；相对日期改为「N 天后 / N 天前」（日期条是导航，不是逾期风险信号）；视图切换改为可见标题块（去掉 260×44 的隐形热区）；撤销按写入时的 occurrence 精确回滚，不再二次询问。
- [x] **日历**：24h 轴；现在线吸顶并读时间；「回到现在」浮动键；00:00–06:00 空段折叠；月格按可用高度折叠成 `+N`（真机溢出 15px 的修复）；全天泳道独立；`+N` 溢出标签统一。
- [x] **时间槽 sheet**：双行头（日期是事实 / 次行是范围并标注默认时长或既有日程）；三动作分级 —— 新建日程（实心）→ 新建并安排（描边）→ 安排待办（文字 + 计数徽标，0 时禁用）；候选**空与错分离**，错误只隔离在「安排待办」一行并给行内重试，加载失败不再伪装成空。
- [x] **Composer**：六态主按钮文案矩阵（无 / 仅截止 / 仅时段 / 两者 / 安排·时段 / 安排·截止+时段），动词按语境用「保存 / 安排」；安排模式隐藏提醒、日历、优先级与备注行；notes 行进完整表单；保存失败不关 sheet、不清草稿、可重试；成功后 `browseDate` 落到被安排的日期。
- [x] **详情 / 表单**：自动保存只在成功后更新基线（失败可重试且保留输入）；读取失败给错误 + 重试而非永久转圈；删除加守卫；完成改为草稿态、随保存提交（重复任务给出 occurrence 选择）；重复待办 + 草稿计划被明确拦截并说明。
- [x] **设置**：分组顺序统一为 通用 / 日历 / 同步 / 数据 / AI 助手 / 通知与提醒 / 关于，语言与启动视图收进「通用」，新增「数据」，AI 分组补「打开助手」（未配置或关闭时不给入口）。
- [x] **真机发现并修复（单测与桌面构建都看不出来）**：手机日历头部 5 个图标把标题压成「11月9日 …」→ 改为 1 个视图菜单 + 1 个新建键；月视图格子 `RenderFlex overflowed by 15px` → 按可用高度折叠。
- [x] **三项收口裁定**：日历 FAB 直接新建 Event（三动作菜单只属于具体时间槽），并同步删掉设计说明 §7 与 OpenDesign 项目内的冲突文字；新捕获行底色 `surface-2`（`primary-soft` 留给选中/强调）；补齐 `undoOccurrence` / `backToNow` / `dawnQuiet` / `slotRangeExistingEvent` / `slotRangeDefaultEditable` / `slotEmptyCreateHint` 六个 l10n key（中英双语），不再用既有 key 拼英文。
- [x] **门禁**：`dart analyze .` 0 issue；全量 `flutter test` 全绿；`tool/check_version_consistency.sh`、`check_whitespace.py`、`scan_hardcoded_paths.py` 通过；MuMu（1080×2400 @480dpi）重走捕获 → 未安排 → 详情 → 安排 → 日历链路。
- [x] **文档**：`docs/qa/ux-convergence-2026-11-15.md` 记录语义冻结、真机走查、按 OpenDesign 裁定落地的 15 项行为、裁定结案；`docs/CONSTRAINTS.md` 补日历头部入口、FAB 直建、捕获行底色三条约束。

**溯源（原文 → todo → 代码）**

| 原文 | todo | 代码 |
|------|------|------|
| 「先统一产品语义」 | 12 行动作×写入对照表 | `SPEC.md` §3.1.1 |
| 「按完整用户任务单元收敛」 | 捕获→未安排→详情→安排→日历全链路 | `today_page.dart`、`a2_todo_page.dart`、`a2_composer.dart`、`a2_calendar_views.dart` |
| 「收敛所有真实状态」 | 空 / 载入 / 错 / 禁用 / 保存失败 / 撤销 | `calendar_slot_sheet.dart`、`todo_detail_page.dart`、`event_detail_page.dart`、`quick_add_page.dart` |
| 「FAB 按 SPEC 直接新建 Event」 | 删掉冲突设计文字并固化约束 | `a2_calendar_page.dart`、`design-notes.md` §7、`docs/CONSTRAINTS.md` |
| 「新捕获行底色用 surface-2」 | 收回 `primary-soft` 的瞬时高亮用法 | `today_page.dart` `_unplannedRow` |
| 「6 个缺失 l10n key 现在补齐」 | 中英双语补 key 并接入调用点 | `lib/l10n/app_{en,zh}.arb` |

## v0.33.0+33 — A″ Final Implementation / A″ 最终实现

**用户反馈原文 / User feedback:** 「DaySpark｜A″ 最终实现与收口」——按 `docs/CORE_UX_SPEC.md` §16 与 OpenDesign A″ 定稿把 A″ 完整落到 Flutter，直到测试、独立评审、CI、合并 main 和可安装 APK 全部完成；「Cloud Sync #98 禁止触碰」；「旧测试与新 SPEC 冲突时迁移测试，不保留错误旧行为」；「整页对照，不允许只检查 token 或组件存在」。

- [x] **页面重建（三页）**：`lib/ui/pages/home/today_page.dart`、`lib/ui/pages/todo/a2_todo_page.dart`、`lib/ui/pages/calendar/a2_calendar_page.dart`，公共原语在 `lib/ui/design/a2.dart`（只取 Direction C 的令牌与语言，不改色/圆角/字阶/卡片语法）。
- [x] **Today 恒等于真实今天**：`A2TodayPage` 只接 `now`，不读 `viewedDateProvider`；日期头只读（无左右切换）。
- [x] **唯一 browseDate**：待办·按日期与日历共用 `viewedDateProvider`；切 tab 不改它，点日历日期才改（`a2_calendar_page.dart` `_setBrowse`，`calendar_view_provider.dart`）。
- [x] **三种时间不互相顶替**：`day_agenda.dart` 把 Event / TaskAllocation / dueDate 投影成 `DayItemKind.{event,allocation,deadline,instance}`；同日既截止又计划只出现一次（allocation 为主行，deadline 为次级 meta，按 `occurrenceId` 去重）。
- [x] **创建只写已表达的精度**：Today 捕获写裸 Todo（`dueDate=null`、无 allocation）；「安排到这一天」/composer 不预填时段；只有日历具体时间槽 `_slotAt` 继承精确时间。
- [x] **删除旧表现层**：`action_section`、`c_day_timeline`、`todo_quick_add`、`date_strip`、`todo_quick_create_sheet`、十个 `widgets/calendar/*` 旧组件及其 9 个测试移除；`calendar_week_view`/`month_view`/`event_tile` 等不再有引用。
- [x] **交互补全**：待办三模式（未安排 / 全部 / 按日期）与共用的月·年选择器；composer 的「截止」/「计划执行」两个独立字段；日历 月/周/日 三视图在手机头部彼此可达；桌面 Ctrl/⌘ K 搜索；移动端捕获行连续输入与键盘让位。
- [x] **缺陷修复（本轮新发现）**：`TaskAllocation` 以 UTC 瞬时落库（`task_allocation_writer.dart` `_canonicalRange`），而日历页按墙上时钟比较/打印，导致块内时间显示成 UTC（16:00 显示 08:00）、当地 08:00 前的计划落到前一天列 —— 在 `task_allocation_calendar_adapter.dart` 统一 `toLocal()`；`A2GroupHead` 的 `Flexible` 标签与 `Spacer` 平分余量，把计数挤到行中 —— 改为 `Expanded`；分组头计数/浮动信息在同一行互相挤压导致的 meta 截断（"Due today 1…"）—— 文案只在有富余时省略；桌面月格 chip 补时间（"Dentist · Mingzhou 14:30"）。
- [x] **测试**：全量 `flutter test --no-pub` 700 通过、`flutter analyze` 0 issue；新增 `test/ui/pages/calendar/a2_calendar_page_test.dart`（本地时区、日/月视图可达、长截止不越界）；迁移 20 个旧测试（今日页、待办三模式、导航、journey、widget 深链、架构门禁）。
- [x] **独立 Visual Review 后的修复**：未安排组出现"N 项 · 展开全部"（此前头部计数 5、只列 3 条且不存在第 4 条，两条带截止的未安排项无路可达；chevron 也是空转）；键盘态等 inset 落地后重新滚到未安排组（此前捕获行盖住它自己的组）；已完成项在全部与按日期两个模式里都沉到组尾（此前排第一，且两处顺序不一致）；桌面待办去掉与顶栏重复的日期条；空状态补 56px 灰底圆与图标；今日头副标题补年份；半宽周视图块把内边距让给标题；1000px 宽的桌面壳在宽字体面下右侧溢出 77px —— 日期改 `Flexible` + 省略号，导航项在 1180px 以下只留图标（带 tooltip），断点测试补上"无溢出"断言。
- [x] **第二轮独立 Review（Domain / Visual）后的修复**：手机月视图的 "+" 此前会自造 09:00–10:00 时段再交给创建流程（用户没选过的计划块）—— 改为只交出日期、不带时段；composer 的 "…" 此前丢掉已选的执行块与标题 —— 路由改为完整携带 `due/start/end/summary`，表单回填标题；键盘弹出后未安排组只露一行且 "更多" 落在捕获行之下 —— 改为跟随列表自身视口收缩滚动到组尾（Scaffold 已吃掉 viewInsets，原先读 MediaQuery 的路径从不触发）；月视图箭头翻页把共享日期拽到当月 1 号 —— 改为保留日号（月末夹取）；待办头部的模式切换热区补 `Semantics`；月·年选择器的"今天"改用 `calendarNowProvider`。视觉复审又补三处对版："N more · Show all"的行首与行标题同列（此前贴页面边距，左移 52px）；未安排组头部 chevron 按动作取向（无可展开项时指向"前往未安排视图"，不再假装可展开）；捕获行获得焦点时提示改为"Add"。
- [x] **Domain Review 的两个 P1**：日历月视图的 "+" 落到待办表单，而 §3.1 / 规则 19 要求"日历页 `+ 日程` 直接创建日程"——改为按浏览日打开日程创建（表单内时间可见可改），月视图重新能建日程；待办 composer 在"安排已有待办"模式下点 "…" 会用面板里的副本字段造出一个同标题同截止的新待办——改为打开该待办编辑。同时把月翻页测试从"月格里存在该日"（两种实现都成立的空转断言）改为直接读共享浏览日期，并补月末夹取用例；删除误入库的金相对比失败产物并把 `tool/shots/failures/` 加进 `.gitignore`；深链参数解析失败不再退化成 1970。
- [x] **CI 纠偏（server）**：`mcp_tools_test` 的"结构化重复往返"用例对同一组 `until` 调了两次 `now()`，跨秒时会拿差一秒的期望值与服务端规范串比较，导致 `server-test` 偶发红（本次 CI 即命中）。改为整例共用同一瞬时。
- [x] **整页视觉对照**：新增 `tool/shots/a2_shots_test.dart`，以 390×844 与 1440×900 渲染 16 个整页状态（正常/空/键盘/密集、待办三模式、composer 三态、日历月/周/日、桌面三页），与定稿 HTML 逐页比对；对照截图在 `build/a2-shots/`，参考图在 `build/design-ref/`。
- [ ] 真机键盘（Gboard 中文 composing / 语音输入）连建验收与截图验收记录，仍按 `docs/qa/` 既有先例待补。

**溯源（原文 → todo → 代码）**

| 原文 | todo | 代码 |
|------|------|------|
| 「Today 恒等于真实今天，不读可写日期」 | 日期头只读 + 只接 `now` | `lib/ui/pages/home/today_page.dart` |
| 「待办·按日期 / Calendar 共用一个 browseDate」 | 单一 `viewedDateProvider`，点日期才写 | `a2_todo_page.dart`、`a2_calendar_page.dart` |
| 「严格区分 Deadline 与 TaskAllocation」 | `DayItemKind` 四类投影 + 主/次信息位 | `lib/ui/pages/home/day_agenda.dart` |
| 「没有选中的时段就不得有 allocation」 | 捕获不建计划；槽位才继承时间 | `today_page.dart` `_capture`、`a2_calendar_page.dart` `_slotAt` |
| 「同日同条只出现一次」 | 按 `occurrenceId` 去重 | `day_agenda.dart` `plannedOccurrences` |
| 「不允许只检查 token 或组件存在」 | 16 个整页状态的截图工具 | `tool/shots/a2_shots_test.dart` |

## v0.32.0+32 — A″ UI Rollback / 回滚半成品 UI

**用户反馈原文 / User feedback:** 「完全是在瞎改，然后半成品。」

- [x] 回滚 PR #101（squash `230bf93`）的全部实现改动：`main` 的 UI 恢复到 v0.31.0 已验收的 Direction C 状态。
- [x] 保留 A″ 作为已确认的产品/领域结论（Today 读时钟、`browseDate` 唯一、`dueDate ≠ TaskAllocation ≠ Event time`、只继承已表达的精度），写入 SPEC 规则 20 与 `docs/CORE_UX_SPEC.md` §16，并标注“UI 待设计定稿后实施”。
- [x] 版本号保持 `0.32.0+32`（build number 不回退），仅内容为回滚。
- [x] 教训写入 `docs/CONSTRAINTS.md`：禁止从模型文档直接跳到生产代码；先完成生产级 UI 设计并经独立评审。

## 未发布 / Unreleased

**用户反馈原文 / User feedback:** 「连续创建约 2 条 Todo 后，再输入新的 Todo 会严重卡顿，甚至无法正常输入。」

- [x] 定位：逐键路径不是瓶颈（75 条待办时 UI 线程帧构建 ≤15ms）；累积在写入提交后的整条链路——每次提交立即全量重建小组件快照（58–152ms，其中 `ActionProjectionQuery.fetch` 14–30ms 在 UI isolate）+ 同步 `SharedPreferences.commit` + 3 次 AppWidget 广播（原生 `onUpdate` 21–36ms/实例），正好落在下一次按键之前，与 IME 投递抢主线程。
- [x] 修复：`WidgetRefreshScheduler` 合并突发提交（400ms 尾防抖）、文本焦点期间暂缓（上限 4s，小组件不会长期不更新）、单飞；零小组件实例时跳过渲染（命令与旧 pendingTaps 仍消费）。实测 15 次连续创建快照重建 15 → 5 次，且不再贴着保存时刻。证据见 `docs/qa/task1-input-latency-2026-11-14.md`。
- [ ] 待真机：Gboard 中文 composing 与系统语音输入下的 20 条连建验收（本机无连接设备）。

**用户反馈原文 / User feedback:** 「现役 Widget：Todos / Action / Calendar。当前问题：核心按钮实际触控区域太小，尤其 Widget 放大后仍难点击。目标不是单纯放大图标，而是提高真实 hit target，同时保持 Direction C 现有视觉设计。检查小 / 中 / 大尺寸。」

- [x] 触控尺寸抬到 Material 下界：待办行 44→48dp、勾选框 44→48dp、`+ Task`/`+ Event` 44→48dp、模式 chip 44→48dp、月历摘要行 44→48dp、完成页脚 32/36→48dp。放大的是布局框不是图标字号，点击区域就是整行/整键。
- [x] 月历日格改为按测量高度推导：27/32 固定 → 27/32/36/40/44 五档（新增 `widget_calendar_cell_36/40/44`），4×4 卡片实测格距 32→40dp（+25%），整格都是命中区（同格上下相距 49px 两次点击都选中同一天）。
- [x] 顺带修三个几何 bug：① 月历摘要行按名义 6/2 行灌入被 launcher 裁掉 → 改为「高度容得下几行就给几行」，超出的显示 "N more"（只剩一行时那一行就是 "N more"，此前 40 条只显示 1 条且无提示）；② 声明最小 250dp 的卡片放不下六周月份（106 chrome + 6×27 = 268dp，最后一行被切）→ 网格在放不下名义日格时退到 24dp 档，正好 250dp；③ Action 行预算固定扣头部+页脚（大 150/60、中 120/40、小 60/0，不论是否绘制）→ 改为按实际绘制的分区头与页脚扣除，实测同一张 340dp 卡片由「公式只给 2 行」变成 5 行铺满。
- [x] 真机验收（API 35 Pixel Launcher，浅色 + 深色）：三类 Widget 小/中/大；月历边角点击命中正确日期；无裁切、无布局回归。证据见 `docs/qa/task2-widget-touch-2026-11-14.md`。
- [ ] 未覆盖：该 launcher 不接受对 Calendar 组件的纵向缩放（句柄出现但拖拽无效，Todos/Action 同手势正常），故月历小/中尺寸由几何函数单测与 layout 档位覆盖，未在真机上拖到该尺寸实测。

**用户反馈原文 / User feedback:** 「Task 3：六大云盘同步 / 目标：普通用户不依赖 DaySpark 官方同步服务器。登录自己的云盘后，多设备自动同步全部业务数据。一等 Provider：百度网盘、夸克网盘、115、Google Drive、OneDrive、Dropbox。继续保留：WebDAV、DaySpark 自托管 Server。一等 Provider 只能使用官方 OAuth / 官方 API。禁止：Cookie、抓包 Token、模拟网页客户端、AList/OpenList 非官方接口、需要用户周期性重新抓凭证的方案。如果夸克没有可正式用于第三方 App 的稳定官方文件 API，则记录官方证据并明确标记不可用，不得强行使用非官方方案。普通用户流程：设置 → 同步 → 选择 Provider → 登录授权 → 自动同步。普通 Provider 不得要求填写 API Key、Client ID、Token、Server 地址。WebDAV / 自托管除外。同步范围包括全部业务数据……同步必须满足：Local-first、离线正常使用、联网后自动同步、新设备可完整恢复、多设备并发结果确定、删除可同步、重复同步不产生重复数据、OAuth 自动刷新、真正授权失效才要求重新登录、支持手动立即同步、禁止整个 SQLite 文件互相覆盖。复用现有 outbox、tombstone、LWW、idempotency、record model、sync tests。六个 Provider 必须共用同一 Sync Core……最终验收至少包括：两个真实设备同一 Provider……六个 Provider 分别真实账号 E2E；不可正式接入者需有官方证据。WebDAV 不回归。自托管 Server 不回归。全部测试和 CI 通过。」

- [x] 官方证据核查（逐条附 URL，见 `docs/cloud-sync-providers.md`）：**夸克判定 UNAVAILABLE**（`open.quark.cn` 是小程序平台、`pan.quark.cn/developer` 302 回消费端，无第三方文件 API）；百度 GATED（个人实名 + 应用上线审核，审核期 10 人上限、个人 1 个应用，OAuth 无 PKCE 且 refresh_token 一次性）；115 GATED（入驻 + 应用审核各约 7 工作日）；Google Drive / OneDrive / Dropbox 技术可用但需先注册应用拿 client ID；条件写只有 OneDrive（`If-Match`→412）、Dropbox（`rev`）、WebDAV 原生有。
- [ ] **未实现，任务未完成**：卡点在账号侧而非代码侧——「普通用户不得填写 Client ID」要求 client ID 随包内置，必须由账号持有人注册并承担审核；「两真机 + 六 Provider 真实账号 E2E」在无账号环境无法执行。可先推进的不依赖账号部分已列入 `docs/ROADMAP.md` Phase P6 与 `docs/cloud-sync-providers.md` §5。


**用户反馈原文 / User feedback:** 「在现有 Widget / Journey 与最终人工 / Agent GUI 验收之间，补回一个轻量、现役、可运行的真实 App 自动交互层，并把现有测试明确分成 fast / ui / full 三档。」

- [x] 重写 `integration_test/app_test.dart`，覆盖待办快速添加、日期浏览和宽屏详情切换。
- [x] 通过 `tool/test_fast.sh`、`tool/test_ui.sh`、`tool/test_full.sh` 提供分层入口；macOS CI 执行原生交互，职责见 `docs/UI_TESTING.md`。

**用户反馈原文 / User feedback:** 「Todo Detail Pane — Reminder 管理：显示已有 Reminder，支持添加、修改和删除，与现有 Todo 完整表单的能力保持一致，修改后正确保存并更新界面。Event Detail Pane — Calendar 切换：显示当前 Calendar，支持切换到其他 Calendar，修改后立即更新界面并持久化，与现有 Event 完整表单保持一致。」

- [x] Todo 详情面板复用提醒选择与保存路径，支持查看、添加、修改和删除。
- [x] Event 详情面板显示当前日历并支持切换，保存后随实时数据更新。

## v0.31.0+31 — OpenDesign v030-v2 Presentation / 按设计重写表现层

**用户反馈原文 / User feedback:** 「保留现有业务层，重新实现 Presentation」「这些 prototype 不是参考，而是要实现的目标产品；旧 Flutter 页面与 prototype 冲突时 prototype 优先；旧 Widget 很难改成目标样式就删除或重写」「从设计反推 Flutter，而不是从旧 Flutter 渐进修改」；必须保持 Domain model / Drift / Todo / Event / TaskAllocation / Reminder / Recurring / Sync / Account / AI / ICS / Backup 的业务语义与既有数据兼容性。

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **设计令牌替换为 OpenDesign v030-v2** | `context.ds` 提供 bg `#f3f3ef` / surface `#fdfdfb` / ink `#1b1b18` / primary `#2d4f7c` / warm / warn / danger 全套；圆角收敛为 6/8/12/16，字号改为 6 级，阴影只保留一层 |
| 2 | **表现层组件库 `lib/ui/design/ds.dart`** | DsTopBar、DsMainBar、DsSettingRow、DsSegmented、DsChip、DsField、DsGroup/DsGroupLabel、DsEmpty、DsHairline、DsCreateAction、DsKeyCap、`showDsSheet`、`AppRadii`，页面全部改由它们拼装 |
| 3 | **今天页按原型重排** | 桌面端 236px 侧栏 + 主区 + 1180px 以上详情面；手机端日期条 68px、行动区按「正在发生 / 稍后 / 今日时间轴 / 今天截止 / 逾期」分区，行内改为标题 + 元信息两级，不再卡片堆叠 |
| 4 | **日历页重写** | 时间轴 8:00–22:00、`_hourHeight = 56`、左侧 52px 刻度槽；新增手机端单日视图（DayStrip + 截止泳道 + 单日时间轴）；周议程改为「周一 · 11/9 + 今天 pill + N 项」分段 + 42px 时间列 + 3px 强调条；桌面月视图改为文字行（`HH:mm 标题` / `计划 标题` / `截止 标题`，超过 3 条折叠为 `+N`） |
| 5 | **共享日期条 `DayStrip`** | 3 天前 / 6 天后，48px 单元格，选中为主色实心圆，有事项的日期带圆点；今天页与待办页共用，不再各写一套 |
| 6 | **待办列表行按原型收敛** | 行尾由「拖拽手柄」改为日历色圆点（桌面端拖拽手柄叠加在其右侧），手机端不再出现拖拽手柄；截止/计划/重复元信息改为 `·` 分隔的单行 |
| 7 | **待办工具栏窄屏折行** | <430px 时三个视图分段控件整行等宽，筛选按钮落到第二行；桌面仍是一行 + `Spacer`，修复 390px 下溢出 81px |
| 8 | **日历管理与标签管理按原型重排** | 分组标签（我的日历 / 全部标签）+ 行内右侧「N 项」计数 + chevron + 全宽「新建」次按钮 + 说明行；删除入口保留 |
| 9 | **设置页 IA 与行结构对齐原型** | 日历与标签分组收敛为「日历管理 N 个 / 标签 N 个」两行入口；其他分组保留回收站计数；桌面两栏 + 188px 分区导航 |
| 10 | **回收站按原型重排** | 行内显示「删除于 M/d」+「恢复」次按钮 + 永久删除图标按钮，空状态改为图标 + 标题 + 一句说明 + 动作 |
| 11 | **AI / 账户 / 导入导出 / 外观 / 通知 / 关于 全部改用新令牌与新行组件** | 保留全部业务动作与文案 key，仅替换表现层 |
| 12 | **Android 生产小组件改为新色板 + 圆角底** | 新增 `widget_root_bg.xml`（18dp 圆角 + 1dp 描边），8 个布局文件统一引用；亮/暗色板同步为 v030 令牌（背景 `#FDFDFB` / 暗色 `#191A17`），`WidgetSupport.applyRoot` 改为 `setBackgroundResource` |
| 13 | **桌面壳层统一** | 侧栏 236px（<980px 折叠为 64px 图标栏）、搜索 Ctrl+K、设置常驻底部；所有页面经 `WorkspacePage` 渲染，标题栏 + 操作区一致 |

### Fixes / 修复

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **今天页副标题显示农历** | 桌面端今天页副标题此前显示 `周二 · 十月初二`，原型是 `周二 · 11/10`；改为 `DateFormat.E + DateFormat.Md` 并移除 `package:lunar` 依赖 |
| 2 | **截止泳道渲染成一条长行** | 周视图截止行原本是内联长文本，改为 IntrinsicHeight 网格行 + 堆叠文字（最多 2 条 + `+N`） |
| 3 | **桌面月视图单元格显示彩色条** | 改为原型要求的文字行（时间 + 标题，截止为暖色），超过 3 条折叠 |
| 4 | **待办详情页重复的提醒标题** | `RemindersSection` 自带标题，详情页去掉重复的一层 |
| 5 | **分段控件标签被截断为「未/全/按」** | 去掉外层 `Flexible` 包裹 |
| 6 | **日期条 2px 溢出** | 高度 64 → 68 |

### Constraints / 新增约束

- 待办工具栏窄屏必须折行，不能只靠 `Flexible` 压缩（见 `docs/CONSTRAINTS.md` UI 章节）
- 日历管理与标签管理行的计数口径与侧栏一致：未完成且未取消

## v0.30.0+30 — Core UX / 核心体验重构

**用户反馈原文 / User feedback:** 按 `docs/CORE_UX_SPEC.md` 一次性实现冻结的 Core UX；主界面统一为今天 / 日历 / 待办，今天按约束合并行并保留未安排入口，待办保留日期浏览与快速添加，新建动作按上下文显式区分待办与日程，日历选择器始终打开且可就地新建日历，设置按 通用 / 日历 / 数据 / 同步 / AI / 通知与提醒 / 关于 重组。

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **今天 / 日历 / 待办成为唯一主界面** | 内部 `AppTab.action` 保留，用户可见的「行动」全部改为「今天」；待办不再出现重复的「今天」导航目的地 |
| 2 | **未安排改为派生事实** | 未安排 = 没有有效计划执行的待办，不再以 `dueDate == null` 判定；取消或失效的计划会自动把待办放回未安排 |
| 3 | **今天一事项一行** | 同一待办既有计划执行又有截止时，计划行保留为主行、截止作为次要信息，不再显示两条完整行；逾期仍独立强调 |
| 4 | **新建按上下文显式区分** | 待办页 `+ 待办`、日历页 `+ 日程`、今天页中性的 `新建` 选择待办或日程；从上下文继承的截止时间在保存前可见、可编辑，不静默写入 |
| 5 | **待办时间模型与表单顺序统一** | 截止 = `dueDate`，重复开始 = `startDate` 只出现在重复设置中，计划执行 = `TaskAllocation`；表单与详情按 任务 / 时间 / 提醒 / 整理 / 内容 排列，详情支持子任务 |
| 6 | **日历选择器始终可用** | 字段统一为「所属日历」；即使只有一个日历也会打开选择器，并始终提供「+ 新建日历」，创建后回到选择器并选中新日历；设置入口统一为「日历管理」 |
| 7 | **设置 IA 重组** | 通用 / 日历 / 数据 / 同步 / AI 助手 / 通知与提醒 / 关于；同步说明自托管多设备用途；数据分为日历数据交换与 DaySpark 备份；「隐藏已完成」移动到待办的显示菜单 |
| 8 | **六件事退出主界面** | 今天、待办工具栏与设置不再出现六件事；持久化偏好仅作为内部数据保留 |

### Fixes / 修复

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **粗暴文本替换回归** | 桌面端今天页的新建按钮此前误传 `isActionTab: false`，会直接打开待办快速创建；现按当前页签正确显示待办 / 日程选择 |
| 2 | **默认日历本地化** | 未改动的默认日历在中文启动时显示「个人」，用户改过名称或颜色的日历不会被覆盖 |

## v0.29.0+29 — One Product / 全局 UI/UX 骨架统一

**用户反馈原文 / User feedback:** 「Home 的三页换了皮，别的地方还是旧软件」「先冻结正确的产品骨架，然后直接实施」「避免不必要的次级标签和说明文字，让布局本身说明功能」「不要改数据库 schema / sync protocol / 领域模型 / 重写 recurrence engine」「如果已经完成，不要主动制造下一阶段。」

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **顶层导航只剩 Action / Calendar / Todo** | Today 与 Inbox 不再是并列的顶层页，而是 Todo 内部的视图（`TodosView` 三态：某一天 / 收件箱 / 全部）；「六件事」跟着 Todo 走，不再由 Action 去控制另一个页面。导航只有唯一所有者 `workspaceTabProvider` + `todosViewProvider`，侧栏、底栏、页面标题都读它 |
| 2 | **Action 只回答"现在/今天该做什么"** | 保留：正在发生（暖色）、稍后、今日时间轴、今日截止、逾期。移出：重复规则修复、引擎诊断、技术错误、Todo 管理能力。桌面右侧 Inspector 是只读详情面，编辑是独立的第二步 |
| 3 | **Todo 只问两个时间问题** | `截止时间`（by when）与`执行时间`（when I'll do it）。执行时间在**新建时**就能填，不再"先保存、再打开、再安排"；时间区间的长度是选项而不是让用户自己减 |
| 4 | **Todo / Event 各自只有一个表单页** | 新建与编辑是同一个 `TodoFormPage` / `EventFormPage`（传不传对象而已），点开对象进入只读 `TodoDetailPage` / `EventDetailPage`。"看"和"改"不再共用同一个手势，误触不会改坏一行数据 |
| 5 | **桌面 Shell 真正全局** | `ShellRoute` 包住 settings / search / tags / calendars / ai-chat / about / trash / feedback / 新建 / 详情 / 编辑，侧栏在整站常驻；所有页面统一 `WorkspacePage`（移动端 AppBar、桌面端紧凑工作区头），不再出现"桌面里套手机页 + 自己的返回箭头" |
| 6 | **排期词汇表统一** | `ScheduleRow` / `SectionLabel` / `RowDivider` + `pickDeadline` / `pickDateTime` / `formatMoment` / `formatDeadline` / `formatExecutionRange`：截止与执行靠布局区分，不靠说明文字 |

### Fixes / 修复

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **全天事件不再问钟点** | 全天事件的起止走日期选择器；给一个没有钟点的东西问时间，是用户已经回答过的问题 |
| 2 | **事件日历被删后不再静默搬家** | 悬空 `calendarId` 会在表单里标为"日历不可用"并要求重新选择；此前会悄悄落到第一个日历 |
| 3 | **过去的时间不再被叫"逾期"** | `formatMoment` 只描述"事情发生在什么时候"，"逾期"是另一件事（截止）的判词 |
| 4 | **重复规则不再显示成"自定义"** | 带 `COUNT`/`UNTIL` 的规则仍然是每天/每周/…，行里按 `FREQ` 说话，细节留在面板里 |
| 5 | **移动端 Todo 头部不再溢出** | 月份与三个视图筛选在 390pt 宽度下从一行改为两段（筛选横向可滚），不再 `RenderFlex overflowed` |
| 6 | **旧重复待办的一次性修复只问一个问题** | 对话框不再展示 RRULE 字符串、导入证据（如 `vtimezoneConflict`）、VTIMEZONE 说明，也不再让人手打时区名与 `YYYY-MM-DDTHH:mm:ss`；只问"从哪天开始重复"，并给出后续日期预览，时区取设备值 |
| 7 | **桌面 Todo 重新拿到 day strip** | 桌面工具栏此前只剩"全部 / 收件箱 / 六件事"三个筛选，换日只能在移动端做；现在两端共用 `TodoWeekStrip`，同一份日期导航不再分叉 |
| 8 | **桌面页头与内容列对齐** | 标题原来贴在窗口最左边、和居中的 720px 表单脱节；页头改为使用内容列同一横向内边距并跟随 `maxContentWidth` |
| 9 | **返回键在无上一页时落地** | 深链直达的页面此前按返回推不动；`WorkspacePage` 统一走 `canPop()` 判断，没有上一页就回首页 |
| 10 | **深链缺对象的文案改成人话** | 原为"缺少待编辑的待办参数"，既在只读路由上说"编辑"，又把内部概念当借口。改为"这个链接没有带上待办，请从清单打开"，并给出"返回首页"按钮 |
| 11 | **搜索页顶部输入框不再像第二条导航栏** | 去掉继承来的填充底色与描边，输入框回归输入框 |
| 12 | **未安排执行时间时不再多一句说明** | 分组标题已经说明这一节是什么、右侧已经有"添加执行时间"，底下的"还没安排执行时间"只是在复述布局 |
| 13 | **日历打开时停在 7:30 而不是 8:00** | 正好压在 8:00 会把这第一条小时标签顶出可视区，让人分不清网格从几点开始 |
| 14 | **重复实例选择器改用 App 自己的勾** | 最后一处 Material `Icons.check` + 硬编码绿色，换成 `CupertinoIcons` + 主题主色 |
| 15 | **“开始日期晚于截止”不再用符号表达** | 原来是 `Starts at > Deadline time`（向量记法）；改成一句完整的话，中英各一条 `startAfterDeadline` |
| 16 | **详情页的开始日期跟随表单规则** | 表单只在有重复规则时问开始日期，详情页原来对任何存过 `startDate` 的行都显示；现在两边一致，数据不动 |
| 17 | **Action 不再给只有日期的截止时间编一个钟点** | 时间列原来把每个截止都格式化成 `HH:mm`，纯日期因此显示成 `00:00`，读起来像午夜约会；现在这一列让给日期本身 |
| 18 | **表单保存要么整份落地、要么什么都不落地** | 原来先存主对象、再逐项写 execution/tag/reminder/attachment/subtask，每项失败只记进 `failures` 然后照样 `context.pop()`：标题改了、附件没存上，页面也退了。现在整份 draft 在同一个 `RecordScope.run` 里提交，任何一项失败都会把标题一起回滚，表单留在原处；附件字节在事务外先解析（源文件丢了在写任何东西之前就失败），上传与残留清理放在提交之后（网络和文件系统不该抱着一个开着的事务） |
| 19 | **备份带上"只删这一次"与重复待办** | 事件补 `exdates`（否则"仅删除这一次"的重复日程备份→恢复后会重新出现）；待办补 `rrule` 与整组 recurrence 列（`recurrenceAnchorSource`/`ValueType`/`AnchorValue`/`TimeZone`/`Rule`/`LegacyState`/`Evidence`/`Revision`）、`percentComplete`、`sortOrder` —— 少任何一列，一条每周重复的待办恢复后会静默变成一次性。旧备份缺这些键时按空值恢复，不会报错 |
| 20 | **删日历时"移动内容"走同步** | `deleteCalendarProvider` 原来直接 `db.update` 改 `calendarId`，绕过 `EventWriter`/`TodoWriter`，因此没有 enqueue `SyncOutbox`：本机换了 Calendar，其他设备收不到这次 re-home。现在搬移与删除都在一个 `RecordScope.run` 里经 writer 完成，每条记录都进队；仍持有记录的日历拒绝删除，而不是留一堆悬空 `calendarId` |
| 21 | **导入 ICS 不再复活被排除的重复实例** | `enough_icalendar` 的 `excludingRecurrenceDates` 返回的是 `DateTimeOrDuration` 包装对象，而导入路径按 `DateTime` 过滤——于是全部被丢掉，`_exdatesFromIcal()` 返回 null：一份带 `EXDATE` 的外部 ICS 导入后，被排除的实例全部回来了。导出与导入对同一个字段的类型判断互相矛盾。改为读 wrapper 的 `dateTime`，并补上「带 EXDATE 的事件 → 导出 ICS → 导入」往返测试（此前 `ical_converter_test` 完全没有 EXDATE 覆盖） |

### Constraints / 新增约束

- 桌面壳层用 `GoRouter.maybeOf`：`WorkspaceSidebar` 可能在路由之外渲染（如测试里直接挂页面），拿不到 router 时降级为 `/`，不抛 `GoError`
- `WorkspacePage` 是页面唯一外壳：新增页面不要自己 `Scaffold` + `AppBar` + 返回箭头，否则桌面端会退回手机形态
- 导航状态只有 `workspaceTabProvider` / `todosViewProvider` 两个写点；侧栏跳转用 `go('/?tab=N')` 而不是只改 provider，否则新挂载的 Home 会读回默认值

---
## v0.28.0+28 — Sync Closure & Full Backup / 同步补齐与整机备份

**用户反馈原文 / User feedback:** 「DS-023 Attachments Sync ⚠️ 未完全清零 —— Server 已有 upload/download，测试也能手工上传下载，但生产客户端 createAttachmentProvider 仍只保存本地 filePath + enqueue metadata，没有实际把文件上传到 Server，也没有正常客户端的下载/删除文件闭环」「DS-024 Native Backup ❌ 未清零 —— BackupService 只备份 Attachment metadata / filePath / serverFileRef，没有把附件文件本体打进备份包；测试也只验证 metadata」「OE-012 recurrence legacy ❌ 没做 —— 当前 sync_engine.dart 仍存在 recurrenceLegacyState、knownZoned 等 legacy 分支」→「修复这些问题。」

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **提醒 / 标签 / 附件元数据同步** | schema v15 给 `reminders`、`tags`、`event_tags`、`todo_tags`、`attachments` 补 `sync_id`/`parent_sync_id`/`server_rev`，`calendars` 补 `sync_id`，事件与待办补 `ics_uid`（同一条 ICS 在两个设备上可被认出，而不是各导入一份）；出站队列、载荷差分、应用器与服务端 `record_writer` 四条链路一起覆盖这四类记录（DS-003/DS-007/DS-022） |
| 2 | **附件本体真正过网** | `AttachmentService` 在新建附件时上传文件、在本地文件缺失时按需下载；服务端新增 `DELETE /attachments/<ref>`，附件通道单独 25MB 上限（JSON 控制面仍是 256KB）；离线新建的附件在下一轮同步前由 `beforeRound` 钩子补传，因此不会出现「行同步了、文件永远到不了」 |
| 3 | **删除附件三处一起清** | 本地行 → 本地文件 → 服务端 blob；blob 删除是尽力而为（失败只记日志），因为离线设备也必须能删掉记录，残留 blob 只占磁盘、不会复活任何数据 |
| 4 | **整机备份改为 zip 包** | 备份是一个 zip：`db.json` + 每个附件本体一条二进制 entry；恢复同时重建行与文件，并且当备份里的 `filePath` 指向本机已不存在的文件时清空该字段而不是留一个悬空路径（DS-024） |
| 5 | **客户端重复规则 legacy 分支删除** | `sync_engine.dart` 不再有 `recurrenceLegacyState`/`knownZoned` 与能力探测配对的剥离逻辑，也不再有 `knownZoned` 字样；能力机制本身（`taskAllocationV1`/`todoRecurrenceV1`/`taskInstanceStateV1` 探测、capability state、backfill）按裁定保留（OE-012；OE-013 未执行） |

### Fixes / 修复

| # | Change / 变更 | Detail / 说明 |
|---|------|------|
| 1 | **附件在 Web 上也能用** | Web 没有文件系统：`localFiles=false` 时不落盘，打开附件改走浏览器下载（新增二进制下载 seam），不再抛 `UnsupportedError` |
| 2 | **同步测试不再往仓库里写文件** | 集成测试的 `AppServer` 显式传 `attachmentDir` 到临时目录；`.gitignore` 加 `/data/` 兜底，避免下次再长出未跟踪目录 |
| 3 | **旧客户端不会被新记录类型打断** | 新增 `reminder_tag_attachment_v1` capability：服务端只向声明它的客户端返回 `reminder`/`tag`/`tag_association`/`attachment` 行（被过滤的行仍推进 raw-seq 水位线，不会卡住游标）；v0.27 客户端把未知 `type` 解析成 `FormatException` 会让整轮 pull 失败，所以不能靠"反正大家都会升级"。v0.28 客户端首次声明该能力时从 cursor 0 回扫一次，补上旧版本窗口里被服务端扣下的记录 |

### Constraints / 新增约束

- 附件写入顺序固定为「先写行、后写文件」，因为 `serverFileRef IS NULL` 是可补偿状态（下一轮 `uploadPending` 补传），而「有文件没行」是不可见的垃圾
- 附件通道与服务端 25MB 上限对齐；超限请改上限而不是绕过（见 `docs/CONSTRAINTS.md`）

---

## Unreleased / 未发布

**用户反馈原文节选 / User feedback excerpt:** “建立一个明确、唯一的‘哪些记录实际占用用户时间’的读模型。”

- **TaskAllocation Busy-Time**：服务端 `find_free_time` 通过统一只读 BusyInterval 投影读取 Event occurrence 与有效 TaskAllocation；按半开窗口裁剪并合并，且不把 Todo `dueDate` 当作时间占用。完成 Todo 保留历史及进行中的有效安排，完成后的未来安排不会阻塞空闲时段。
- **TaskAllocation busy-time projection**: `find_free_time` now consumes one read-only projection of Event occurrences and effective TaskAllocations. It clips and merges half-open intervals, keeps valid history and in-progress blocks after Todo completion, and never treats `dueDate` as reserved time.
- **搜索建议中的普通 Todo 无法完成**：收件箱建议项改用独立 Checkbox，点击复选框只切换状态，点击标题/内容仍进入编辑页；撤销完成显式清除 `completedAt`，保留已失效 Allocation 的既有状态。 / **Inbox search suggestions could not complete a Todo**: suggestions now use a separate Checkbox; it only toggles completion while title/body still opens editing. Undo explicitly clears `completedAt` and preserves invalidated Allocation states.

**用户反馈原文节选 / User feedback excerpt:** 「日历核心功能缺陷集中修复 —— 修复日历核心功能的数据正确性问题和明显的交互缺陷」

- **重复日程编辑不再改坏整个系列**（P0，数据正确性）：`CalendaEventAdapter` 现在分两套时间——`start`/`end` 是展开后的 occurrence（只用于渲染），`seriesStart`/`seriesEnd` 是行的 DTSTART/DTEND，写库只写后者。点开第三次重复只改标题，过去会把系列 DTSTART 挪到那一天（回归测试实证：改前 10-01 → 10-03）；现在原样不动。编辑重复日程时页面明确说明"改的是整个系列、下面的时间是系列起始、暂不支持只改单次实例"，删除对话框也明说删的是整个系列而不是当前那一次。 / **Editing a recurring event no longer corrupts the series** (P0): `CalendaEventAdapter` now carries two time pairs — `start`/`end` for the expanded occurrence (rendering only) and `seriesStart`/`seriesEnd` for the row's DTSTART/DTEND, and only the latter is ever written. Renaming the third occurrence used to move the series' DTSTART onto that day (proven by regression test: 10-01 → 10-03 before the fix). The edit page now states that the whole series is being edited, that the times shown are the series start, and that per-occurrence editing is not supported; the delete dialog says it removes the whole series.
- **新建/编辑事件可以选日历**（P1）：两个事件表单都加了日历选择器（多个日历时才显示，单个时收起），新建默认落在默认日历，编辑可在现有日历间迁移；原日历已被删除时回退到可用日历而不是写一个悬空 id。 / **Events can pick a calendar** (P1): both event forms gained a calendar selector (shown only when there is more than one), new events default to the default calendar, editing can move an event between calendars, and an event whose calendar was deleted falls back to a live one instead of writing a dangling id.
- **清空描述/地点真的会清空**（顺带发现）：`copyWithData` 的 `??` 分不清"没传"与"传了 null"，此前把描述或地点删空再保存会静默保留旧值。 / **Clearing description/location now clears them**: `copyWithData`'s `??` could not tell "not passed" from "passed null", so emptying either field silently kept the old text.
- **重复/全天事件的拖动不再有假象**（P1）：kalender 侧 `allowNone()` 继续在入口禁用拖动，回调层补上第二层——命中即复位 + SnackBar 说明；普通事件落库失败同样复位并报错（与 TaskAllocation 路径对称），不再出现"界面移过去了、库里没变"。 / **Dragging recurring/all-day events no longer lies** (P1): kalender's `allowNone()` still blocks the drag at the entry point, and the callback layer now resets the tile and explains itself; a failed plain-event persist resets and reports too (symmetric with TaskAllocation), so a tile can no longer sit where the row did not move.
- **全天事件的起止合法性**（P2）：全天事件现在也校验结束不早于开始，并且只在"本次刚切成全天"时把起止归一到日期——本来就是全天的行保留原值，避免只改标题就把系列锚点挪到午夜。 / **All-day range legality** (P2): all-day events are now validated for end-before-start too, and are normalised to whole days only when all-day was just switched on — rows that were already all-day keep their stored times, so a title-only edit cannot drag the series anchor to midnight.

---

## v0.27.0+28 — Connected Devices + Localization Guards / 设备注册与本地化护栏

**用户反馈原文 / User feedback:** 「加一个双语切换和日夜切换功能。要写进我们的需求文档里」→「我要的不是那种非常简单的双语设计，而是从根本上就是一键双语，彻底的双语那种」

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|----------|
| 1 | **已连接设备** | 服务端 `POST /devices/register`（幂等 upsert）+ `GET /devices`；客户端 `x-device-id` 真正发出去，登录后与每次冷启动各上报一次；设置页列出设备名与最后活跃时间。此前 `devices` 表建好了却**从没有任何一处写入**——客户端一直在发 deviceId，服务端一直没收 |
| 2 | **AI 按界面语言回答** | 对话提示词由「跟用户同语言」的启发式改为硬约束 `Respond strictly in {界面语言}`；解析器透传语言但**明确要求不要翻译用户写的标题**（那是用户自己的话）。两个提示词抽成纯函数，测试断言语言约束真的进去了 |
| 3 | **切语言后已排期的提醒会重发** | 通知文案是排期时写进系统的，切语言不会自动刷新——用户切到英文后，之前排的提醒仍弹中文。现在语言一变就按新语言重下 |
| 4 | **四道本地化护栏** | 字典中英键对齐守卫（双向，漏译与废弃键都报）、裸文案扫描守卫（`lib/` 非注释行不得含中文，豁免须写 WHY）、**文案出口清单**（`docs/l10n-outlets.md`：通知/小组件/服务端错误/AI/原生资源逐条登记）、**门禁总账**（`docs/GATES.md`） |
| 5 | **流程文档补齐至五件** | `docs/process/` 从四件更新到新版并新增 `LOCALIZATION.md`（五个返工源 → 三层强制 + 可执行配方） |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **切语言后已排期提醒不刷新**（真 bug） | 以「上次排期实际用的语言」为判据整轮重排；同时发现重排器的「父状态没变就早退」优化会挡住它，加了强制旁路 |
| 2 | **AI 语言靠启发式** | 界面英文而用户中文提问时照旧回中文；改为显式透传 |
| 3 | **一条守卫本地绿、CI 红** | 守卫扫的是文件系统而不是 git 跟踪的文件，把本机才有的生成文件也算进去了（CI 干净检出里没有它）。改为只扫 git 跟踪的文件；**同一个陷阱当天犯了两次**，已立成规矩 |
| 4 | **一条测试每月约 4 天假红** | 它假设「月视图显示当前月」，但实际显示的是「本周周一所在月」，月初跨月时对不上。已按真实规则改；**产品行为经用户拍板确认为设计意图，未改** |
| 5 | **服务端从没有迁移测试** | 客户端早有，服务端一直缺——而这次的 schema 变更（v3→v4）是服务端第一次被迫迁移，它跑在用户 NAS 上、没有备份可回。已补迁移测试（用裸 sqlite3 把库倒回旧形状再打开，验数据保留、新列补上、重复打开幂等） |
| 6 | **契约解析缺字段时抛错类型不对** | 抛 `_TypeError` 而不是约定的 `FormatException`，调用方按契约写的 `on FormatException` 会漏成未捕获异常 |

### Notes / 说明

- **仍未做**：关掉 App 也能收到远端更新（P5-b）。方案已定：以后台拉取 + 回前台补同步为主，第三方推送做成可选开关且默认关——因为它会让「何时、哪台设备有变更」这类信息经过 Google/Apple，这个取舍留给用户自己开。已写入 `docs/superpowers/plans/2026-10-01-p5-background-sync.md`
- **门禁可信度**：本次给当时没被验证过的 9 条门禁补了 8 条「打坏它、看它是否报错」的实证；剩下 1 条（Linux 兼容性检查）被查出**环境不对时会静默放行**，已登记待修
- 应用内语言/主题切换本身（跟随系统/中文/英文、浅色/深色）此前已交付，本次补的是它**后面那些容易被忽略的地方**：通知、小组件、AI、原生资源

## v0.26.0+27 — Visual Redesign / 视觉重设计

**用户反馈原文 / User feedback:** "我让改前端" → 选用 `taste` + `impeccable` 两个 skill 重新设计前端，方向选定 **Apple 日历式温和清晰**，浅深同做、适度留白、锁死自带色卡、真 iOS 质感。

### Features / 新功能

| # | Change / 变更 | Detail / 说明 |
|---|------|----------|
| 1 | **设计系统重写** | `DESIGN.md` 由「Linear 冷淡 + 信息密度优先」改为「Apple 日历式温和清晰」：色板换 iOS 系统色、字阶 5 级改 6 级（26/20/17/15/13/11）、圆角放宽到 8/10/12/16、引入分层阴影（禁止彩色阴影）、图标统一 `CupertinoIcons`。新增硬规矩：**主标题与正文字号差 ≥ 1.7 倍**，有测试守护 / Rewritten around the iOS system palette with a guarded display-to-body ratio |
| 2 | **锁死的主题色卡** | 删掉自由选色器（一个坏色相会把整个语义色族拖出 token 表），改为 5 套预设（蓝/绿/橙/紫/粉），每套自带配好的浅深配对；换色只替换 accent 系，`error`/`surface` 等语义色一律回填 token，禁止 `ColorScheme.fromSeed` 整套派生。老用户存在 `SharedPreferences` 里的自定义色自动映射到最接近的预设，设置不丢 / Free picker replaced by five curated presets; a stored custom colour migrates onto the nearest preset |
| 3 | **空状态四页差异化** | `DESIGN.md` 的空状态模板此前只立了规矩没落地（假完成）。现补：搜索给收件箱最近 3 条直接点入、AI 助手给「去哪找 key」一句话 + 「去填 key」按钮、回收站给解释 + 「回到待办」、标签补说明文案。抽了共享组件统一模板（图标圆底 + 标题 + 说明 + 行动按钮） / Four empty states differentiated through one shared template |
| 4 | **设置页分组卡片** | 原来所有分组直接浮在页面底色上靠发丝分割线分隔，深色下那条线等于不存在、整页读成「一片黑 + 几个字」。改为 iOS 分组卡片（安静的大写标签 + 圆角表面卡片）/ Settings regrouped into labelled cards |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **`备注` 输入框完全不可见** — `todo_create_page` 里硬编码 `border: OutlineInputBorder()` 覆盖了主题的填充样式，字段渲染成空 | 删掉硬编码边框；输入框改走主题（填充色比卡片深一档，否则同色即隐形） |
| 2 | **全项目 10 处同类硬编码输入框边框** — 每处都会让输入框隐形（标签页、日程新建/编辑、待办编辑、反馈页） | 一次清剿，全部改走 `inputDecorationTheme` |
| 3 | **拖拽展开日历/待办时整页闪屏** | 根因：手柄每移动一像素就 `setState` → 整页重建 + 两边内容反复重排重查。改为**松手才提交** |
| 4 | **深色一进页面就一圈霓虹蓝** | `autofocus: true` + 2px 全亮描边。描边降到 1px、深色下 45% 透明，让填充色承担聚焦提示 |
| 5 | **深色纯黑底在桌面大屏又硬又平** | `#000000` → `#0A0A0C`（`DESIGN.md` 与测试同步） |
| 6 | **信息密度** | 36 处硬编码字号全部改走字阶 token；越界圆角全部对齐新刻度 |

### Notes / 说明

- 主页曾按预览做成「日历 + 今日待办各半屏」，用户复核后**裁定撤回**，恢复「日历整页 + 底部切 tab」。app bar 保留新的大标题（`9月` / 日期区间）。
- 日历仍是 kalender 驱动：**皮肤全换，骨架归库**（定位/滚动/翻页/拖拽吸附算法不动）。
- 事件块改为浅底 + 左侧 3px 色条（分类色：工作跟随主题色 / 生活绿 / 产品紫 / 提醒橙）。


## v0.25.1+26 — Web Blank-Screen Fix / Web 白屏修复

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **Web 产物恒白屏（P1）— v0.25.0 已发布的 Web 包在浏览器里完全不可用**：截图唯一颜色数 = 1。根因链：`main.dart` 在 `runApp` **之前**调 `AlarmService.init()` → `Platform.isAndroid`（`dart:io`）在 dart2js 产物里是**一调用就抛**的 stub → `main()` 中断、组件树从未构建 | 新增 `lib/core/utils/platform_target.dart` 作为 `Platform.*` 的**唯一读点**（`kIsWeb` 短路在前）；`alarm_service.dart`（5 处）与 `notification_service.dart`（3 处，含原本已有 `kIsWeb \|\|` 的两处一并收敛）改用 `isAndroid`/`isIOS`/`isNativeMobile`；`notifications_section.dart` 补 `!kIsWeb` 守卫（Android 手机浏览器不再露出「系统闹钟」开关）。 / All platform reads funnel through one web-safe helper |
| 2 | **同类点：`notification_service.dart` 的 web 抛错点 + 设置页在手机浏览器上的误判** — `:116` 的 `Platform.isAndroid` 在 web 上抛（被 `reminders_provider` 的 `.catchError((_) {})` 吞掉）；设置页两处 `defaultTargetPlatform` 闸门在 Android 手机浏览器上会露出「系统闹钟」开关 | `:116` 与另两处原本已带 `kIsWeb ||` 的判断一并用 `isAndroid` 收敛（web 上恒 `false`），设置页补 `!kIsWeb &&`。**据实说明**：web 上通知**依然不可用**——`flutter_local_notifications` 无 web 实现，`_plugin.initialize()`（`notification_service.dart:110`，在守卫之前）照样抛、照样被吞；本次只消除"因 `Platform.*` 而抛"与"按 UA 误判成 Android"这两条，行为与修复前一致（既有缺口，另记 ROADMAP P3 #10） / Same seam removes the `Platform.*` throw and the UA misdetection; web notifications stay unavailable (no web plugin) — behaviour unchanged, tracked separately |
| 3 | **防复发：白屏只能靠人肉开浏览器才发现**（v0.25.0 发版时无人察觉） | ① 静态守卫 `test/architecture/web_platform_guard_test.dart`：`lib/**` 里 `Platform.*` 只允许出现在 `platform_target.dart`，且必须与 `kIsWeb` 同行；② CI 冒烟断言 `tool/web_smoke.dart`（零依赖：静态服务 + headless Chrome CDP 截图 + 手写 PNG 解码数唯一颜色/着墨比，纯白即红），挂在 `ci.yml` 与 `release.yml` 的 `build-web` job 上。判据不止"不白"：**产物自检** + **主文档（仅主框架）2xx/304** + **Flutter 主脚本加载成功** + **宿主元素存在**，四道正身信号挡住"有内容的非 App 页"（独立审查实测的假绿）；静态服务改为拒绝点段（补掉 `..%2f` 目录穿越）。 / Static guard + CI/release screenshot smoke with positive identity signals |

### Pipeline / 流程

| # | Change / 变更 |
|---|------|
| 1 | `ci.yml` 与 `release.yml` 的 `build-web` 都在构建后跑 `tool/web_smoke.dart --dir build/web`，**Web 白屏 = CI 红 / 发布门红**（v0.25.0 正是从 release 那条链路发出去的）；截图作为 artifact 上传，失败时可直接回看现场 |
| 2 | 反证已跑通（正-反-正）：抽掉 `kIsWeb` 守卫后 ① 静态守卫测试红 ② 重建产物冒烟判「白屏：唯一颜色数 1 < 2」并复现 `main.dart.js` 那条 minified 堆栈；恢复后两者皆绿。另跑两条冒烟反证：非 Flutter 占位页 → `不是 Flutter web 产物`；产物文件齐全但引擎没启动（真 `index.html` + 真 `flutter_bootstrap.js` + 零字节 `main.dart.js`）→ `未探测到 Flutter 宿主元素` |


## v0.25.0+25 — Unified Event Seam / 统一事件缝（债务 2）

### Features / 新功能

| # | Feature / 功能 |
|---|------|
| 1 | **Single invalidation seam for derived state / 派生态单一失效缝** — 进程内一切 `events`/`todos`/`reminders` 行写入收敛到单写入口 `RecordScope.run` + `lib/domain/records/writers/**`：**写入即登记**（`applied` / `removed` / `bulkChanged`），**提交后**才发布（事务回滚 = 零发布）；三条临时通道（provider 内联手调、UI save 后手写补丁、小组件 `tableUpdates`）收敛为一条缝，`rescheduleRemindersProvider` 与全部内联 `cancel`/`schedule` 调用点撤除。新增两个消费端：`ReminderReconciler`（四档取消 + 位移锚点归属 + 幂等零调用）与小组件刷新器（驱动源 → 领域事件总线）。 / **派生态单一失效缝** — 写入路径统一登记 + 提交后发布；三条临时通道 → 一条缝，两个消费端接管闹钟重排与组件刷新 |
| 2 | **Remote schedule edits re-arm local reminders / 远端改期重挂本机提醒** — 同步落地（pull / push conflict / piggyback，含 MCP 与 AI 的远端写入）经 applier 写入时登记 `applied(previousReference: 写前 startDt/dueDate)`，重排器按 Δ 搬迁提醒时刻并把新触发时刻**物化回写** `reminders.triggerTime`（行内值是下一次位移的锚）。 / **远端改期重挂** — 四种同步落地分支统一重排，远端改期不再让本机闹钟停在旧时间 |
| 3 | **Mechanical anti-escape guards / 机械防漏守卫** — `record_seam_guard_test.dart`（G1 写入白名单 / G3 已删通道符号 / G4 `RecordScope.run` 站点数 == 常量）+ `tool/record_seam_baseline.txt` 棘轮账本：未登记的写入即红，**条目失效 / 条数变少 / 等量置换也红**（逼审查者看 diff）。基线已收敛为空 = 全仓零豁免。 / **机械防漏守卫** — 写入白名单 + 站点计数 + 棘轮基线（收敛为空） |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **远端删除不撤销已排队通知 → 幽灵响铃** — 同步 applier 把远端 tombstone 落到本机软删后，此前排给 OS 的提醒/闹钟仍在原时刻响（债务2 勘察新发现的未登记缺陷） | 远端 tombstone 落地时登记 `removed(type, id, reminderIds: 写前抓下的全部 id)`，重排器第一档无条件 `cancel` 这些 id；reminder 行保留为惰性（远端删除不是用户在本机做过的动作，不连带销毁本机数据）。 / Ghost ringing fixed: remote tombstones now cancel every queued notification for that record |
| 2 | **远端改期后本机闹钟停在旧时间（P2.5 #1）** — `pull`/`piggyback` 应用的 start/due 变更不会重排本机提醒，跨设备改期后本机按旧时刻响 | 引擎两处事务改经 `RecordScope.run`、applier 六个写点走 writer 并携带写前参考时间；重排器按 Δ 重排 + 物化回写，绝对时刻 `newTrigger = 新参考 − (旧参考 − 旧触发)`。 / Local alarms now follow remote schedule edits |
| 3 | **远端删除后本机 `deletedAt` 已置但提醒行仍在** — tombstone 只改父行，提醒副作用无人接手 | 与修复 1 同一刀：登记 `removed` + 携带 reminderIds，撤通知不再依赖父行重读。 / Covered by fix 1 |
| 4 | **事件进回收站再恢复，提醒永远不响** — 事件软删连带硬删提醒行（与待办侧不对称），`restoreEventProvider` 不重建行，用户恢复事件后提醒永久沉默 | 统一为**保留**：`EventWriter.softDelete` 不再删提醒行、登记改回 `applied`（`previousReference` = 写前 `startDt`），OS 通知由重排器读父行 `deletedAt != null` 走 `inactive` 档撤销；恢复时同一批 id 按行内 `triggerTime`（Δ=0）重新排上（触发时刻已成过去的按 `pastDue` 档保持惰性、不补响，与待办侧同）。硬删路径（`hardDeleteEventWithChildren` / `emptyEventTrash`）仍硬删行。 / **Deleted-then-restored events re-arm their reminders** — soft delete keeps reminder rows (symmetric with todos); restore re-schedules the same ids |

### Infrastructure / 基础设施

| # | Change / 变更 |
|---|------|
| 1 | **Version guard's first real use** — `tool/check_version_consistency.sh` 在本次版本号变更中首次实战（五处一致 + `--selftest` 能红）；`test/architecture/record_seam_guard_test.dart` 的 `_scopeRunSites` 随站点增删显式改常量（22 → 25）。 / **版本守卫首次实战** + 守卫常量随站点收敛 |
| 2 | **Full verification** — root `dart analyze .` 0 issue、`flutter test` 316/316（`skipped=0`）；server / contracts / wrapper / CLI / Kotlin 五套本任务未触碰，跑一遍确认无意外。 / **全量验证** — app 316 全绿 + 五套回归确认 |

---

## v0.24.0+24 — P4 Platform Parity + Todo UX / P4 平台补齐与待办体验

### Features / 新功能

| # | Feature / 功能 |
|---|------|
| 1 | **Apple asset unification** — bundle id `dev.opencal.*` → `com.dayspark.app*`（Runner/扩展/测试 target）、App Group `group.com.calendarTodoApp` → `group.com.dayspark.app`（entitlements + Swift suiteName + Dart `setAppGroupId` 原子同改），`dayspark` URL scheme 双端注册，CI 新增 iOS simulator 编译门。 / **Apple 资产统一** — bundle id 与 App Group 全量迁入 `com.dayspark.app` / `group.com.dayspark.app` 族（宿主/组件/代码原子同改），双端注册 `dayspark` scheme，CI 加 iOS simulator 构建门 |
| 2 | **Widget v2, three variants** — Today / Upcoming / 月点阵 × Android/iOS/macOS 全部改读 versioned `widget_snapshot` v2（+`monthDots` 10 键契约）；**pendingTaps** 勾选队列（原生只入队、app 经既有 toggle 单一写路径消费，同 todoId last-wins）；**`dayspark://quick-add` 快速添加 deep link**（interactivity 回调只导航）；`ui` 块按 locale 预本地化（原生零硬编码英文）+ `theme` 暗色样式；macOS home_widget 方法通道 shim。 / **小组件 v2 三变体** — Today/Upcoming/月点阵 × 三端改读 v2 快照（含 `monthDots`）；`pendingTaps` 勾选队列走既有单一写路径；`dayspark://quick-add` 快速添加通路；文案预本地化 + 暗色主题；macOS 方法通道 shim |
| 3 | **Six things + hide-completed** — 今天视图 Ivy Lee 六槽收敛（DateStrip chip，**默认 OFF**）+「更多 (N)/收起」折叠，复用既有拖拽排序前缀语义；设置 → 待办区六件事/隐藏已完成双开关（`hide_completed` 持久化，ON 隐藏三视图已完成分组）。 / **六件事 + 隐藏已完成** — 今天视图六槽收敛（默认 OFF，chip + 设置开关）与「更多/收起」折叠，复用既有拖拽管线；隐藏已完成过滤全部待办视图 |
| 4 | **Solar-term & holiday month markers** — 接入纯 Dart `lunar ^1.7.8`：月视图日期头渲染节气微标签（24 个 zh/en l10n key）+ 法定班/休角标（数据止于 2026，2027+ 班/休静默降级、节气算法不受影响）；月视图非当月日期整格淡化。 / **节气/调休月标记** — 接入 `lunar ^1.7.8`：节气微标签 + 班/休角标（法定数据止于 2026，2027+ 角标静默降级），非当月日期淡化 |
| 5 | **Settings IA terminal** — 一级精简为外观组（语言/默认标签/主题色等）→ 功能组（待办/数据/账号/AI/通知）→ 折叠「高级」收纳关于 + 开源许可；危险/低频项不再平铺一级。 / **设置 IA 终态** — 一级 = 外观组 → 功能组 → 折叠「高级」（关于 + 许可），低频项全部入高级 |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **macOS adhoc 启动 SIGKILL（2026-09-24 用户实测崩溃）— `keychain-access-groups` 填 `$(AppIdentifierPrefix)` 在 adhoc/teamless 签名下展开为裸 bundle id，taskgate 以 `Invalid Signature` 拒绝 spawn（`codesign --verify` 仍通过）** | 实验证明**空数组同样崩**（exit 137 复现）→ 整键从 `macos/Runner/{DebugProfile,Release}.entitlements` 删除并留 WHY 注释；重建后直跑存活 ≥7s。约束见 `docs/CONSTRAINTS.md` macOS 签名章节 / Root cause proven by experiment: even an empty array crashes — key removed entirely; launch gate re-verified |
| 2 | **P1 日历遗留 (b) 类欠账** — 日/周从 00:00 起滚、事件 tile 桌面无 click 光标、空白槽无语义节点、月视图非当月日期不淡化 | `initialTimeOfDay` 08:00、事件 tile `MouseRegion(click)` ×2、空白槽 `Semantics(button)`（day/week）、非当月 header `Opacity 0.3` / Four calendar debts cleared (scroll/cursor/semantics/dim) |
| 3 | **iOS time-sensitive 通知从未真正生效 — `Runner.entitlements` 文件存在但 pbxproj 无 `CODE_SIGN_ENTITLEMENTS`（inert）；接线后个人 team 拒绝 capability，device/TestFlight 构建 fail-closed** | 补齐 Runner Debug/Release/Profile 三配置接线 + schedule/snooze 两路径 `interruptionLevel: .timeSensitive`；**设备门 caveat**：真机/TestFlight 前须付费 team 保留或删该 entitlement 行（代码优雅降级），模拟器/CI 不受影响 / Entitlement wired on all 3 configs + time-sensitive on both schedule paths; device-gate caveat recorded (keep-vs-remove decision before TestFlight) |

### Infrastructure / 基础设施

| # | Change / 变更 |
|---|------|
| 1 | **Hygiene bucket（P1–P3 评审结转）** — tool 测试（`mcp_stdio_wrapper` + `dayspark_cli`）进 ci.yml `server-test` job；MCP `WINDOW` hint 去 cursor 承诺措辞；工具内部错误 `$e` → 不透明 `INTERNAL` + stderr 日志（recurrence 解析同款）；consent/error HTML 加 `X-Frame-Options: DENY` + `frame-ancestors 'none'`；RFC 7591 补 `client_secret_expires_at`/`client_id_issued_at`；`response_mode` 非 `query` 拒绝；Linux `APPLICATION_ID` → `com.dayspark.app.dayspark`（存量安装视为新应用，需重钉启动器，数据无损）。 / **卫生桶（P1–P3 评审结转）** — tool 测试进 CI、`$e` 脱敏、consent 防帧头、RFC 7591 两字段、`response_mode` 校验、Linux APPLICATION_ID 迁移 caveat |
| 2 | **Windows 通知 stub 上游复查** — pub.dev 3.1.1（2026-06-14）无 gen_snapshot AOT 修复记录且 platform-interface 版本冲突，`patches/flutter_local_notifications_windows` override **保留**，记 ROADMAP 跟进。 / **Windows 通知 stub 上游复查** — 上游无 AOT 修复且依赖冲突，override 保留，跟进记 ROADMAP |
| 3 | **Full verification** — root `dart analyze .` 0, `flutter test` 217/217, server 195/195, contracts 37/37, wrapper 9/9, CLI 20/20, Kotlin 7/7; manual QA checklist `docs/qa/p4-manual-qa.md`. / **全量验证** — 根 analyze 0、flutter 217、server 195、contracts 37、wrapper 9、CLI 20、Kotlin 7 全绿；手工验收清单见 `docs/qa/p4-manual-qa.md` |

---

## v0.23.0+24 — Server MCP + CLI / 服务端 MCP 与命令行

### Features / 新功能

| # | Feature / 功能 |
|---|------|
| 1 | **Server MCP endpoint (`POST /mcp`)** — stateless Streamable-HTTP MCP in-process with the sync backend: **18 tools** (8 read + 10 write, including bounded `list_task_occurrences`) + **3 resources** (`dayspark://today`/`overdue`/`inbox`); errors-as-tool-results with code/message/hint. / **服务端 MCP 端点（`POST /mcp`）** — 与同步后端同进程的无状态 Streamable HTTP MCP：**18 个工具**（8 读 + 10 写，含有界 occurrence 查询）+ **3 个资源**；业务错误以工具结果返回 |
| 2 | **OAuth 2.1 authorization server, two-track** — RFC 8414/9728 discovery, RFC 7591 DCR, PKCE-S256-only authorize + minimal consent page, token rotation reusing the P2 family-revoke machinery, RFC 7009 revoke; scopes `mcp:read`/`mcp:write` double-gated over tools AND resources; **track claim** — CLI login tokens vs Agent OAuth tokens never cross (`track:"oauth"` rejected on `/sync/*`). / **OAuth 2.1 授权服务器（双轨）** — 发现文档、动态注册、PKCE-S256、最小同意页、复用 P2 家族吊销的 token 轮换、撤销端点；`mcp:read`/`mcp:write` 对工具与资源双门校验；**track 声明**——CLI 登录 token 与 Agent OAuth token 互不越界 |
| 3 | **MCP stdio wrapper (`tool/mcp_stdio_wrapper`)** — stdio↔HTTP line bridge feeding local agents (Claude Code / Codex) from `POST /mcp`; network failure surfaces JSON-RPC −32002 instead of hanging; exit 78 when `DAYSPARK_MCP_URL` missing. / **MCP stdio 桥（`tool/mcp_stdio_wrapper`）** — stdio↔HTTP 行协议桥，本地 Agent（Claude Code/Codex）经此接 `/mcp`；网络失败回 −32002 不挂死；缺 `DAYSPARK_MCP_URL` 退出码 78 |
| 4 | **`dayspark` CLI (`tool/dayspark_cli`)** — thin HTTP **MCP client** (dogfoods the frozen tool surface) over `/auth/login` + `credentials.json` (chmod 600, tokens never logged): `task list/add/done/trash`, `event list/add`, `login/logout/status`. / **`dayspark` CLI（`tool/dayspark_cli`）** —以 `/auth/login` 取 token 后**以 MCP 客户端身份**调用冻结工具面的薄封装（dogfood），凭证文件 600 权限、token 永不打印 |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **OAuth discovery and 401 challenge advertised `http://` origins behind an HTTPS reverse proxy — connectors following discovery got non-followable URLs / 反代 HTTPS 后 OAuth 发现文档与 401 challenge 仍广告 `http://` 源，connector 拿到无法跟随的 URL** | Trust first value of `X-Forwarded-Proto` when present (direct-exposure behavior byte-identical when absent); `DEPLOY.md` already ships the nginx `proxy_set_header`. / 有该头时取首个值生效（缺头时行为与原来逐字节一致）；`DEPLOY.md` 已含 nginx `proxy_set_header` 配置 |

### Infrastructure / 基础设施

| # | Change / 变更 |
|---|------|
| 1 | **MCP write path = P2 LWW/`nextSeq` internal-op seam** — every AI write lands in `applyInternalOp` (AI acts as one virtual device); device pull/SSE converge automatically; e2e matrix ①–⑤ (create propagate, complete converge, disjoint-field concurrent merge, OAuth full chain, scope demotion) all green. / **MCP 写通路 = P2 LWW/`nextSeq` 内部 op 缝** — AI 写全部走 `applyInternalOp`（AI 即一台虚拟设备），设备经 pull/SSE 自动收敛；e2e 矩阵 ①–⑤ 全绿 |
| 2 | **Body-size cap 256KB on `/mcp` + OAuth POSTs** → 413 contracts envelope (review carry, heap-DoS guard); exactly-256KB still parses. / **`/mcp` 与 OAuth POST 请求体 256KB 上限** → 413 contracts 信封（评审结转，防堆 DoS）；恰好 256KB 仍可解析 |
| 3 | **CI tool-package resolve steps** — `dart pub get` in `tool/mcp_stdio_wrapper` + `tool/dayspark_cli` (root analyze scans their tests), mirroring the contracts/server pattern. / **CI tool 包解析步骤** — 两个 tool 包各加 `dart pub get`（根 analyze 会扫到其测试），沿用 contracts/server 模式 |
| 4 | **Full verification** — root `dart analyze .` 0, `flutter test` 174/174, server analyze 0 + 187/187, contracts 0 + 37/37, wrapper 0 + 9/9, CLI 0 + 20/20; manual Inspector/Claude Code/Codex/ChatGPT checklist at `docs/qa/p3-mcp-qa.md`. / **全量验证** — 根 analyze 0、flutter test 174 全绿、server 0+187、contracts 0+37、wrapper 0+9、CLI 0+20；手工四客户端 QA 清单见 `docs/qa/p3-mcp-qa.md` |

---

## v0.22.0+24 — Sync Backend / 同步后端

### Features / 新功能

| # | Feature / 功能 |
|---|------|
| 1 | **Sync server (Docker)** — Dart shelf backend (`server/`: auth/JWT with refresh rotation, `POST /sync/push` idempotent per-op, `GET /sync/pull` watermark cursor, field-level LWW, tombstones, `GET /sync/stream` SSE cursor-only signal), drift/SQLite single-file storage, single-container deploy on NAS via `docker compose` (`docs/DEPLOY.md`). / **同步服务端（Docker）** — Dart shelf 后端（JWT 认证与刷新轮换、幂等逐条 push、水位线游标 pull、字段级 LWW、墓碑、SSE 只发 cursor 信号），drift/SQLite 单文件存储，NAS 上 `docker compose` 单容器部署 |
| 2 | **Client sync engine** — schema v9 `sync_outbox` (explicit same-transaction enqueue at provider exits) + pull/piggyback applier (event + todo) + `SyncEngine` rounds + SSE listener with reconnect/foreground triggers; offline-first, seconds-level convergence. / **客户端同步引擎** — schema v9 出站队列（provider 出口显式同事务入队）+ pull/piggyback 应用器（event/todo）+ 引擎轮次 + SSE 监听（断网恢复/回前台触发），离线优先、秒级收敛 |
| 3 | **Dual-device e2e matrix** — 5 cases against a real server inside `flutter test`: create propagate, edit converge, delete tombstone, offline field-disjoint conflict merge, alternating edits with monotonic cursors. / **双设备 e2e 矩阵** — 在 `flutter test` 内对真 server 跑 5 例：创建传播、编辑收敛、删除墓碑、离线不相交字段合并、交替编辑游标单调 |
| 4 | **Account & sync settings** — settings `account_section`: server URL / register / login / logout, sync status display, engine invalidation on auth change. / **账号与同步设置** — 设置页账号区：服务器地址 / 注册 / 登录 / 登出、同步状态展示、登录态变化驱动引擎失效重建 |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **Lost-update on concurrent field-disjoint edits (caught by e2e case ④) — client pushed full payloads, so field-level LWW degraded to record-level overwrite and a remote description edit was reverted / e2e 例 ④ 抓到的并发丢更新——客户端全量推送使字段级 LWW 退化为整条覆写，他端 description 被改回旧值** | Client sends dirty fields only: `SyncSnapshot` store (last applied server payload, in prefs alongside cursor) + `dirtyFields` diff; empty diff = converged, op dropped. No schema change. / 客户端只发脏字段：`SyncSnapshot`（上次应用的服务端 payload，与游标同居 prefs）+ `dirtyFields` 求差；空 diff 视为收敛丢弃 op。无 schema 变更 |

### Infrastructure / 基础设施

| # | Change / 变更 |
|---|------|
| 1 | **JWT fail-fast** — container refuses to start without `JWT_SECRET` (`REQUIRE_JWT_SECRET=1` → `Config.fromEnv` throws; compose also errors on missing var); secrets never baked into the image. / **JWT 快速失败** — 缺 `JWT_SECRET` 容器拒绝启动（compose 同样报错），密钥绝不烧进镜像 |
| 2 | **`dayspark_contracts` protocol package** — shared DTOs/error codes between client and server (SSOT), 37 contract tests. / **`dayspark_contracts` 协议包** — 客户端与服务端共享 DTO/错误码（SSOT），37 项契约测试 |
| 3 | **CI `server-test` job** — `dart analyze` + `dart test` in `server/` plus contracts tests in `packages/dayspark_contracts`, independent of the Flutter jobs. / **CI `server-test` 任务** — `server/` analyze+test 与 contracts 测试，独立于 Flutter job |
| 4 | **Docker image** — multi-stage build (dart:stable → debian:trixie-slim), system `libsqlite3-0`, `/health` + HEALTHCHECK, 173 MB. / **Docker 镜像** — 多阶段构建（dart:stable → debian:trixie-slim）、系统 libsqlite3-0、/health + HEALTHCHECK、173 MB |
| 5 | **Full verification** — root `dart analyze .` 0, `flutter test` 167/167, server analyze 0 + 44/44, contracts analyze 0 + 37/37; manual dual-device QA checklist at `docs/qa/p2-manual-qa.md`. / **全量验证** — 根 analyze 0、flutter test 167 全绿、server 0+44、contracts 0+37；手工双设备 QA 清单见 `docs/qa/p2-manual-qa.md` |

---

## v0.21.0+24 — Phase 1 Foundation Refactor / Phase 1 基础重构

### Breaking Changes / 不兼容变更

| # | Change / 变更 |
|---|------|
| 1 | **DB schema v7→v8** — CalDAV sync columns (`caldav_*`, `sync_token`) and `accounts` table dropped with the sync-layer removal; automatic migration on upgrade, migration test covers v1→v8. / **数据库 schema v7→v8** — CalDAV 同步列与 accounts 表随同步层移除，升级自动迁移，迁移测试覆盖 v1→v8 |

### Features / 新功能

| # | Feature / 功能 |
|---|------|
| 1 | **kalender calendar views** — day/week/month views rebuilt on `kalender ^0.17.0` (pinned minor), replacing hand-rolled views; fixes DST wall-clock drift, GlobalKey collisions, overlapping layout, all-day series classification. / **kalender 日历视图** — 日/周/月视图基于 kalender（钉 0.17.x）重建，修复 DST 漂移、GlobalKey 冲突、重叠布局、全天系列分类问题 |
| 2 | **Event trash bin** — soft-deleted events get their own trash section with restore / permanent delete / empty-all (parity with todos). / **事件回收站** — 事件软删除后可恢复/永久删除/清空，与待办对齐 |
| 3 | **Android exact-alarm guidance tile** — shown in settings when exact alarm permission is missing (fallback; `USE_EXACT_ALARM` normally grants it). / **精确定时权限引导** — 权限缺失时设置页显示引导入口（兜底） |
| 4 | **Widget data path repair** — App Group wiring (`setAppGroupId` + macOS Runner entitlements), write-driven refresh, versioned snapshot dual-write; widget reflects todo/event edits without restart. / **小组件数据通路修复** — App Group 接通、写驱动刷新、版本化快照双写，编辑后组件即时更新 |
| 5 | **Settings/home slimming** — settings page split into `settings_sections/{appearance,import_export,ai,notifications,about}`, home page initState side effects extracted to named methods (zero behavior change). / **设置页与首页瘦身** — 设置页拆分为 sections、首页 initState 副作用抽为命名方法，零行为变更 |
| 6 | **Governance baseline** — `SPEC.md` / `DECISIONS.md` / `AGENTS.md` as cross-tool truth sources + pre-commit `dart analyze` gate. / **治理基线** — SPEC/DECISIONS/AGENTS 真理源文档 + pre-commit analyze 卡口 |

### Removals / 移除

| # | Removed / 移除 | Reason / 原因 |
|---|------|------|
| 1 | **CalDAV sync layer** (accounts, sync queue, providers, settings UI, client sync service) / **CalDAV 同步层** | Replaced by planned self-hosted sync backend (Phase 2, contracts-first: push/pull/SSE + LWW) / 由 Phase 2 自托管同步后端替代 |
| 2 | **Client-side MCP server** / **客户端 MCP** | Rebuilt as server-side MCP with OAuth 2.1 + 22 tools in Phase 3 / Phase 3 以服务端 MCP + OAuth 2.1 重建 |

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|------|
| 1 | Reminders never fired on device (missing Android receivers, UTC timezone scheduling, hardcoded English notification text) / 真机提醒不响、文案硬编码 | Added 3 Android receivers (ScheduledNotification / Boot / Action), local-timezone init before `runApp`, notification text routed through l10n / 补 3 个 receiver + 本地时区初始化 + 文案接 l10n |
| 2 | Snoozed notification could not be cancelled / 延后的通知取消不到 | Snooze schedules on `reminder.id` with payload `parentType:parentId:reminderId` (same id space as `cancel()`); legacy 2-segment payload still parsed / snooze 改用 reminder.id、payload 三段式，旧格式兼容 |
| 3 | Completing a todo from a notification left remaining reminders firing; due-date edits and deletes didn't reschedule/cancel / 通知上完成后提醒仍响、改期/删除不重排 | Mark Complete routes through `toggleTodoProvider` (cancel chain); due-date change reschedules, cleared due date clears reminders; delete/empty-trash/hard-delete cancel first / 动作改走 toggle provider，改期重排、清空到期清提醒、删除先 cancel |
| 4 | Restore from trash was a no-op / 回收站恢复无效 | `restoreTodoProvider` wrote `Value.absent()` (Drift skips absent columns) → explicit `Value(null)`; restore cascades to child todos / 改为显式写 null + 子任务级联恢复 |
| 5 | Deleting a parent todo left children alive; event trash missing / 删父任务子任务残留、事件无回收站 | Soft-delete cascades to direct children; `events_dao` gains watch/restore/hardDelete/empty with FK-order child cleanup / 级联软删直接子任务；events_dao 补回收站全套（FK 顺序清子表） |
| 6 | Soft-deleted events/todos still exported to ICS / 回收站内容仍被导出 | Export queries filter `deletedAt.isNull()` / 导出过滤软删 |
| 7 | New-event FAB created at midnight, not the browsed date / 新建日程不落在浏览日期 | FAB prefills `viewedDateProvider` (week-view Monday anchor) / FAB 预填当前浏览日期 |
| 8 | Dragging/resizing an event left notifications at the old time / 拖拽事件后旧提醒不挪 | `onEventChanged` reads old start from DB, calls `rescheduleRemindersProvider` after write / 落库后按新时间重排提醒 |
| 9 | Family providers leaked instances (search, event range, tag lists) / family 泄漏 | Converted to `autoDispose.family` (static range-key contract kept) / 改 autoDispose，静态 range key 契约保留 |
| 10 | About-page update check crashed on odd version strings / 版本比较崩溃 | `int.tryParse` with fallback → treat as no-update / tryParse 兜底，失败视为无更新 |
| 11 | Widget showed stale/empty data (macOS host app lacked App Group entitlement, refresh write paths bypassed) / 小组件数据不更新 | macOS Runner entitlements gained `application-groups`; single `tableUpdates` choke point drives coalesced refresh; cold-start refresh kept in home initState / macOS Runner 补 App Group、tableUpdates 单点写驱动刷新 |
| 12 | Widget todo slots showed subtasks first and NULL due dates on top; iOS legacy payload mismatch / 小组件待办排序错、iOS 解码不匹配 | NULL due dates sink, subtasks filtered, legacy payload keys aligned with iOS Swift decoder, versioned `widget_snapshot` dual-written / NULL 沉底、子任务过滤、legacy 键对齐 Swift 解码器、双写 versioned 快照 |
| 13 | Child restore/delete asymmetry, cascade trash gaps, drag `onReorderItem` migration debt (batch from prior-version bug backlog) / 恢复删除不对称、级联回收站缺口、拖拽 API 迁移欠账 | `onReorderItem` migrated (manual `newIndex-1` removed), child cascade delete/restore symmetric / 三处 onReorderItem 迁移，级联删/恢复对称 |
| 14 | Local APK release build broken — Java 25 incompatible with Gradle 8.14; then `home_widget 0.9.1` floating Android deps drifted (`glance-appwidget:1.+` resolved to 1.3.0-alpha02 requiring compileSdk 37 vs AGP cap 36; `work-runtime-ktx:2.+` JVM-11 bytecode vs plugin jvmTarget 1.8) / 本地 APK 构建失败——Java 25 与 Gradle 8.14 不兼容，home_widget 浮动依赖漂移 | Pointed Flutter at local JDK 17 (`flutter config --jdk-dir`); upgraded `home_widget` → **0.9.4** (upstream 0.9.2 #418 pins dep versions, within existing `^0.9.1`); kept Flutter migrator flags in `android/gradle.properties` / 指向 JDK 17、升级 home_widget 0.9.4、保留 migrator flags |

### Infrastructure / 基础设施

| # | Change / 变更 |
|---|------|
| 1 | **l10n cleanup** — dead keys removed, placeholders fixed, Semantics labels added, `flutter gen-l10n` regenerated. / **l10n 清理** — 死 key 删除、placeholder 补齐、Semantics 补充 |
| 2 | **Toolchain baseline** — local Flutter 3.47.3 vs CI pin 3.41.7 drift documented in `docs/CONSTRAINTS.md`; setup-hooks install script. / **工具链基线** — 本地/CI 版本漂移记录入 CONSTRAINTS，setup-hooks 安装脚本 |
| 3 | **Full verification** — `dart analyze .` 0 issues, `flutter test` 127/127, web + APK release build smoke. / **全量验证** — analyze 0、测试 127 全绿、web+APK release 构建冒烟 |

---

## v0.20.5+24 — Security: Remove Signing Keys from Repo / 从仓库移除签名密钥

### Fix / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **Android signing keys exposed in git repo / Android 签名密钥暴露在仓库中** — `android/app/release-keystore.jks` and `key.properties` (with plaintext passwords) were tracked by git and pushed to GitHub. Anyone with access could sign fake APKs. / `android/app/release-keystore.jks` 和 `key.properties`（含明文密码）被 git 追踪并已推送到 GitHub，可用于伪造签名 APK | Generated **new keystore** with random password. Removed both files from git tracking. Added to `.android/.gitignore`. CI now injects keystore from **GitHub Secrets** (`ANDROID_KEYSTORE`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`) at build time. / 生成新 keystore + 新密码，移出 git 追踪，加入 gitignore；CI 改为从 GitHub Secrets 还原签名 |

### Cleanup / 清理

| # | Action / 操作 | Size / 大小 |
|---|------|------|
| 1 | Removed local build artifacts / 清理本地构建缓存 | `build/` (6.3 GB) + `.dart_tool/` (1.7 GB) + `.opencode/node_modules/` (57 MB) = **~8 GB** |

---

## Pipeline Change / 流程改进 — 2026-05-16

### Changes / 变更

| # | Change / 变更 |
|---|------|
| 1 | **CI 全平台改为 release 构建** — `ci.yml` 中 Android/macOS/Windows/Linux 全部从 `--debug` 改为 `--release`，release-only 构建问题（AOT 编译、R8 混淆、tree-shaking）在每次 push/PR 阶段即可暴露 / CI now builds all platforms in release mode, catching release-only bugs before tagging |
| 2 | **Release 默认为 Draft** — `release.yml` 添加 `draft: true`，打 tag 后自动上传产物到 Draft Release，人工下载验收后点 Publish 才公开 / Releases are draft by default — build artifacts are uploaded to a draft release, requiring manual review before publishing |
| 3 | **`v1.0.0` tag 删除** — 违反"1.0 之前不跳版"规则，本地 + 远程均已清除 / `v1.0.0` tag deleted from local and remote (violated "no 1.0 before ready" rule) |
| 4 | **`v0.20.1` tag 补打** — 该版本有完整 release commit 但遗漏了 tag，现已补上 / `v0.20.1` tag added for existing release commit (was missing) |
| 5 | **release.yml 移除 `--verbose`** — Windows AOT 排查添加的诊断标志，问题已修，清理回 clean 状态 / Removed `--verbose` diagnostic flag from Windows build (AOT issue fixed) |
| 6 | **DB migration 支持** — `build.yaml` + `dart run drift_dev make-migrations` 生成 v7  schema 快照；编写 `migration_test.dart` 验证 v1→v7 数据完整性，3 项测试全绿 / DB migration support: schema snapshots, build.yaml, migration test passes v1→v7 |

### Motivation / 动机
- 之前 release-only bug 只在打 tag 发版时暴露，导致 prerelease 版本经常有构建崩溃，缺乏打磨感 / Release-only bugs only surfaced on tag push, making pre-releases feel unpolished

---

## v0.20.5 Windows Release Fix + CI Fix / v0.20.5 Windows 发版修复 + CI 修复

### Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | **Windows release build crashes** — `gen_snapshot` AOT crash on `NativeLaunchDetails` FFI struct (exit code -1073740791, "Class with illegal cid"). Tried: `base class → final class`, removing getter, Flutter 3.41.5→3.41.7. All failed. Root cause: Dart VM bug in AOT serialization of FFI structs passed by value in callbacks. / **Windows release 构建崩溃** | Replaced `flutter_local_notifications_windows` with pure-Dart stub (no FFI, no native DLL). Windows notifications temporarily disabled but release builds succeed. / 替换为纯 Dart stub 实现 |
| 2 | **CI flutter analyze fails** — 48 info-level lint warnings from patched plugin cause exit code 1. / **CI analyze 失败** | `analysis_options.yaml` excludes `patches/**` directory. / 排除补丁包目录 |
| 3 | **Flutter version inconsistency** — release.yml Windows used 3.41.5, CI used latest, macOS used 3.41.7. / **Flutter 版本不一致** | Unified all Windows builds to 3.41.7. / 统一到 3.41.7 |

### Trade-off / 权衡
- Windows 平台暂时不支持本地通知（stub 实现所有方法为空操作）
- 其他 4 平台（Android/macOS/Linux/Web）通知功能不受影响
- 等 Dart VM 修复 FFI AOT bug 后可恢复完整功能

---

## v0.20.2 CI Hardening + Code Review Skill / v0.20.2 CI 加固 + 代码审查 Skill

### Features / 新功能

- **dayspark-code-review skill** — 60 条领域特定审查规则，嵌入 release-prep 流程。
- **代码审查自动化** — release-prep 阶段 2.5 自动加载，BLOCKER 不修完不能发版。

### Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | Windows release build fails with MSB8066 / Windows release 构建失败 | Flutter 3.41.9 release 模式 MSB8066 → 锁定到 3.41.7（与 macOS 一致） |
| 2 | CI gen-l10n causes undefined_method errors / CI 上 gen-l10n 后 analyze 报 undefined_method | 补齐 6 个缺失的 ARB key（subtaskHint/reminderLabel/rateLimited/connectionTimedOut/updateCheckFailed/gitHub）中英双语 |
| 3 | Web build crashes: dart:ffi not available / Web 构建 dart:ffi 不可用 | 将 CLI 专用的 NativeDatabase 调用从 app_database.dart 拆到 app_database_file.dart |
| 4 | 26 empty catch blocks across codebase / 26 处空 catch | 全部改为 `catch (e) { debugPrint(...) }` |
| 5 | Border radius inconsistency / 圆角不一致 | 22 处非标值统一到 6/8/12 |
| 6 | dart:io Platform imports in UI files / UI 文件 dart:io 残留 | 替换为 `defaultTargetPlatform` |
| 7 | GestureDetector remnants / GestureDetector 残留 | 月视图 + 子任务页 3 处 → InkWell |

## v0.20.1 Comprehensive UI Fixes / v0.20.1 大规模 UI 修复

### Summary / 概览

47 issues identified via code review, all fixed. Categorized by severity and cross-cutting concern.

通过代码审查发现 47 个 UI 问题，全部修复。按严重程度和横切关注点分类。

### Accessibility / 无障碍

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 1 | Zero Semantics across entire app / 全应用无无障碍标签 | Added `Semantics(button:,label:,hint:)` to 30+ interactive elements across 7 files |
| 2 | Decorative icons not excluded / 装饰性图标未排除 | Wrapped empty state icon, tag dots with `ExcludeSemantics` |
| 3 | Color picker purely visual, no text label / 颜色选择器仅视觉 | Added `Semantics(label:)` to each color circle in settings + tags pages |
| 4 | Attachment delete button missing tooltip / 附件删除无 tooltip | Added `tooltip: l.delete` |

### Desktop Experience / 桌面端体验

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 5 | No platform-adaptive scroll physics / 无平台自适应滚动动效 | Created `AppScrollBehavior`: `BouncingScrollPhysics` on iOS/macOS, `ClampingScrollPhysics` elsewhere |
| 6 | No keyboard shortcuts / 无键盘快捷键 | Added `CallbackShortcuts` with Escape→pop in main.dart framework |
| 7 | No hover/cursor feedback / 无悬停/光标反馈 | Added `MouseRegion(cursor: click)` to 17+ interactive elements |
| 8 | LongPressDraggable on desktop (should be Draggable) / 桌面端长按拖拽 | `_buildDraggableEvent` helper: `Draggable` on desktop, `LongPressDraggable` on mobile |
| 9 | `context.findRenderObject()` in drag callbacks / 拖拽回调不稳定 | Replaced with `GlobalKey` map in week/day calendar views |
| 10 | Chat bubble 75% screen width on desktop / 气泡宽度过大 | Capped at 600px: `min(screen*0.75, 600)` |

### Platform Compatibility / 平台兼容

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 11 | `dart:io Platform` import crashes Web build / Web 构建崩溃 | Replaced with `defaultTargetPlatform` from `flutter/foundation.dart` |
| 12 | Hardcoded weekday labels only handle zh/en / 星期标签硬编码中英 | `DateFormat.E()` handles all locales properly |
| 13 | `showTodayButton` minimumSize zero hurts touch / 按钮触摸过小 | Removed `minimumSize: Size.zero` and `shrinkWrap` |

### Touch Targets / 触摸目标

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 14 | Color picker circles 32x32px (GestureDetector, no ripple) / 颜色圈太小 | Replaced with `InkWell + borderRadius:20 + MouseRegion` (2 files) |
| 15 | Date strip cells ~34px touch height / 日期触摸高度不足 | Vertical padding 4→10; chips padding 5→8 |
| 16 | Calendar nav chevrons visualDensity.compact / 导航箭头密度紧凑 | Removed `visualDensity.compact` from 3 IconButtons |
| 17 | EventTile padding horizontal:4 vertical:2 / 事件卡片内边距过紧 | Increased to h:6 v:4; added `onTap` + InkWell wrapper |
| 18 | 6+ GestureDetector→InkWell replacements / 多处 GestureDetector 替换 | Date cells, chips, color circles, event tiles |

### i18n / 国际化

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 19 | `'+N more'` hardcoded in month view / 月视图数字硬编码 | New key `nMore(int count)` |
| 20 | `'Subtask text'` hardcoded hint / 子任务提示硬编码 | New key `subtaskHint` |
| 21 | `_reminderLabel` returns `'min'/'h'` hardcoded / 提醒标签硬编码 | New key `reminderLabel(int minutes)` |
| 22 | `_friendlyError()` 3 error messages hardcoded / 错误信息硬编码 | New keys: `rateLimited`, `connectionTimedOut`, `updateCheckFailed` |
| 23 | `Text('GitHub')` hardcoded in feedback page / 反馈页 GitHub 硬编码 | New key `gitHub` |
| 24 | Share subject hardcoded English / 分享标题硬编码 | Used l10n key for share subject |

### Performance / 性能

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 25 | Search fires on every keystroke / 搜索每次按键触发 | Added 300ms debounce `Timer` |
| 26 | Month view O(n×42) event filtering on every build / 月视图循环过滤 | Added events-by-date cache map, compute once per grid |
| 27 | `PackageInfo.fromPlatform()` called every build / 每次构建调 API | Cached in `_cachedVersion` static field |

### Visual Consistency / 视觉一致性

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 28 | Chat bubble `BorderRadius.circular(16)` vs app 6-8px / 圆角不一致 | Changed to `BorderRadius.circular(8)` |
| 29 | Update prompt `BorderRadius.circular(12)` / 更新提示圆角不一致 | Changed to `BorderRadius.circular(6)` |
| 30 | Light tag colors at alpha 0.3 nearly invisible / 浅色标签选中不可见 | Theme-aware alpha: 0.4 light / 0.3 dark |
| 31 | Today indicator alpha 0.12 near-invisible on dark theme / 今天指示器颜色弱 | Changed to alpha 0.3 |
| 32 | Color list duplicated in 2 dialog methods (DRY) / 颜色列表重复 | Extracted to top-level `_tagColors` constant |
| 33 | User-Agent version hardcoded 0.19 / 版本号硬编码 | Dynamic from `PackageInfo.version` |

### Code Quality / 代码质量

| # | Issue / 问题 | Fix / 修复 |
|---|------|----------|
| 34 | Side effects in `build()` — home_page connectivity listener / build 方法副作用 | Moved to `initState()` via `ref.listenManual()` |
| 35 | Side effects in `build()` — settings 4× Future.microtask / 设置页副作用 | Added `_loaded` guard flag |
| 36 | GestureDetector nested inside InkWell (gesture arena conflict) / 手势冲突 | Replaced with inner InkWell |
| 37 | `FutureBuilder` with uncached Future in settings_page / 未缓存 Future | Replaced with cached static field |

### Build / Architecture / 构建与架构

| # | Change / 变更 |
|---|------|
| 38 | New file: `lib/core/utils/platform_scroll_behavior.dart` — `AppScrollBehavior` |
| 39 | `lib/main.dart` — Wrapped app with `ScrollConfiguration` + `CallbackShortcuts` + `Focus` |
| 40 | `lib/l10n/app_localizations.dart` — 6 new abstract methods |
| 41 | `lib/l10n/app_localizations_en.dart` — 6 new overrides |
| 42 | `lib/l10n/app_localizations_zh.dart` — 6 new overrides |

### Changed Files Summary / 变更文件统计

**20 files touched** across lib/ (pages, widgets, core, l10n):

| Category / 类别 | Files / 文件 |
|------|------|
| Core infrastructure | `main.dart`, `platform_scroll_behavior.dart` (new) |
| Pages (7) | `home_page.dart`, `settings_page.dart`, `about_page.dart`, `feedback_page.dart`, `search_page.dart`, `tags_page.dart`, `ai_chat_page.dart` |
| Calendar widgets (5) | `month_calendar_view.dart`, `week_calendar_view.dart`, `day_calendar_view.dart`, `calendar_section.dart`, `event_tile.dart` |
| Todo widgets (2) | `date_strip.dart`, `todo_list_tile.dart` |
| Other widgets (3) | `wheel_time_picker.dart`, `tag_chips.dart`, `attachment_list.dart` |
| l10n (5) | `app_localizations.dart`, `app_localizations_en.dart`, `app_localizations_zh.dart`, `app_en.arb`, `app_zh.arb` |

---

## v0.20.0 Bug Fixes + Subtask + Terminal CLI + Headless MCP / v0.20.0 修复 + 子任务 + 命令行 + Headless MCP

### Breaking Changes / 不兼容变更
- **DB schema v6→v7** — Added `parentId` column to todos table for subtask support. Automatic migration on upgrade. / 数据库 schema 升级到 v7，待办表新增 `parentId` 列。

### New Features / 新功能
- **Subtask support** — Todo edit page shows subtask list with "Add subtask" button. Subtasks navigate to their own edit page. / 子任务功能，待办编辑页可添加和管理子任务。
- **Terminal CLI** (`bin/dayspark.dart`) — Full CRUD from the command line: `todo add/list/complete/delete`, `event add/list`, `search`. Shares the same SQLite database as the GUI app. / 全新命令行界面，不启动图形界面即可管理待办和日程。
- **Headless MCP auto-start** — Settings toggle to auto-start MCP server on app launch. Enable once, always available for external tools (opencode, etc.). / MCP 服务器可设置为"启动时自动开启"。
- **Windows Inno Setup installer** — Release now produces `DaySpark-*-Setup.exe` instead of a raw zip. / Windows 发版打包为正规安装包。

### Bug Fixes / 修复

| # | Issue / 问题 | Fix / 修复 |
|---|------|------|
| 1 | Linux alarm / notification doesn't work | Added Linux init to NotificationService; hide system alarm switch on non-Android/iOS |
| 2 | Settings switches (system alarm, sync) lag / 设置开关卡顿 | Fixed provider never loading from SharedPreferences; platform-gate alarm switch |
| 3 | Check update returns 403 / 检查更新 403 | Added User-Agent header, 10s timeout, friendly error messages for rate-limit / timeout |
| 4 | Export fails on Linux (`Share.shareXFiles`) / Linux 导出失败 | Fallback to SnackBar with saved file path when sharing not supported |
| 5 | New events not showing in calendar / 新建日程不显示 | Fixed date filter: `date.isBefore(end)` → `!end.isBefore(date)` in month/week/day views |
| 6 | Todo checklist no sequence number / 待办无序号 | Added `index` parameter; uncompleted items show number badge instead of blank checkbox |
| 7 | Todo All-view can't drag reorder / 全视图不能拖拽 | Changed `SliverList` → `SliverReorderableList` |
| 8 | Todo alarm reminder UI missing / 待办闹钟提示缺失 | Added reminder section (15min/30min/1h/2h/24h + None) to both create and edit pages |
| 9 | RRULE text always Chinese / 重复文本硬编码中文 | Created `LocaleAwareRRuleTextDelegate` — switches between Chinese/English based on app locale |
| 10 | MCP port not configurable / MCP 端口不能自定义 | Added port configuration dialog + SharedPreferences persistence |
| 11 | Linux date picker mouse wheel doesn't work / Linux 滚轮不兼容 | Use Material `showTimePicker` on Linux instead of CupertinoDatePicker |
| 12 | AI model detection has no URL format hint / 无格式提示 | Added hint text "Format: http://host:port/v1"; added 5s connect timeout on Dio |
| 13 | Sync refresh button gives no feedback / 同步刷新无反馈 | Show "Sync complete" SnackBar on success |

### Infrastructure / 基础设施
- **Linux builds now use Impeller** (`--enable-impeller`) — Vulkan/GLES-backed rendering for smoother UI, fixes laggy switches and scrolling. / Linux 构建启用 Impeller 渲染引擎，大幅提升界面流畅度。
- **Windows installer** — InnoSetup-based `.exe` installer replaces raw zip in release assets. / Windows 发版从 raw zip 改为正式安装包。

### Architecture / 架构
- **Subtask DB** — `todos.parentId` (nullable int, self-reference). No FK constraint for simplicity. / 子任务通过 `parentId` 自引用实现。
- **CLI architecture** — Initial version used raw `package:sqlite3` with hand-written SQL. Refactored in v0.20.1+ to reuse Drift DAOs via `AppDatabase.forFile()` + `NativeDatabase` (`package:drift/native.dart`), eliminating schema drift and adding full migration support. See `docs/CONSTRAINTS.md` for details. / CLI 初始版本手写 SQL，后重构为复用 Drift DAOs，消除 Schema 漂移并支持完整迁移。

---

## v0.19.2 Linux CI Baseline & macOS Fix / v0.19.2 Linux 构建基线 + macOS 修复

### Infrastructure / 基础设施
- **Linux CI baseline locked to Ubuntu 22.04** — CI runs-on changed from `ubuntu-latest` to `ubuntu-22.04`, ensuring GLIBC ≤ 2.35 for all Linux builds. / Linux CI 基线锁定到 Ubuntu 22.04，确保 GLIBC 不超过 2.35。
- **GLIBC version check** — `tool/check_glibc_version.sh` added, runs in CI to verify no `.so` file requires GLIBC > 2.35. / 新增 GLIBC 版本校验脚本，CI 中自动检查。
- **macOS Flutter version pinned to 3.41.7** — Prevents transient SDK download failures on ARM64 runners. / macOS Flutter 版本锁定，防止 ARM64 运行器偶发下载失败。

### Docs / 文档
- **CONSTRAINTS.md** — Added Linux Distribution section with build baseline / no dual-track / plugin check rules. / 新增 Linux 分发约束章节。
- **CLAUDE.md** — Collaboration rules expanded to cover CI/platform changes, Linux build rule added. / 协作规则扩展覆盖 CI/平台构建，新增 Linux 构建硬约束。

---



## v0.18.0 Calendar Navigation Fix + Open Source Prep / v0.18.0 日历导航修复 + 开源准备

### Fixes / 修复
- **Calendar page range** — Restored Day 20000/Week 4000/Month 800 constants, fixing 2004 date issue. / 日历滑动范围常量恢复，修复显示 2004 年日期问题。
- **Calendar static range** — `_calendarRange` fixed to prevent CalendarSection rebuild on swipe. / 日历 range 改为静态，防止滑动时 CalendarSection 重建。
- **Multi-day event rendering** — Cross-day events no longer hidden after first day. / 多日事件不再只在第一天显示。
- **Dark mode contrast** — Accent #3B82F6 → #60A5FA (WCAG AA). / 暗色 accent 对比度修复。
- **Page swipe deadlock** — `_isAnimating` guard prevents infinite loop. / 防止 `onPageChanged` → `animateToPage` 循环。
- **Event equality** — `==` now covers all 12 fields. / 事件 equality 覆盖全部字段。
- **ICS import duplicates** — Fixed `insertOnConflictConflictUpdate` → `insert`. / ICS 导入修复。
- **Alarm ID conflict** — Event +500000, Todo +600000 offset. / 闹钟 ID 偏移防冲突。
- **Time picker locale** — No longer forces 24h, follows system. / 时间选择器跟随系统 locale 不再强制 24h。
- **Month touch feedback** — InkWell ripple added. / 月视图触摸反馈。
- **Version dynamic read** — `package_info_plus` replaces hardcoded. / 版本号动态读取。

### New Features / 新功能
- **Settings page locale switch** — Chinese/English/Follow System. / 设置页语言切换。
- **Open source community files** — CODE_OF_CONDUCT, CONTRIBUTING, SECURITY. / 开源社区文件。

---

## v0.19.1 CI Cleanup & Docs Sync / v0.19.1 CI 清理与文档同步

### Infrastructure / 基础设施
- **release.yml test job removed** — Duplicate test job removed from release workflow, build jobs run in parallel. / 发版 workflow 移除重复 test job，构建 job 改为并行。
- **release-prep skill rewritten** — Simplified to 4-step flow matching actual process. / 发版 skill 简化为 4 步流程。

### Docs / 文档
- **ROADMAP.md updated** — Added v0.18.0/v0.19.0 entries, updated Pending Items, synced to v0.19.1. / ROADMAP 补充 v0.18.0/v0.19.0 条目，更新待完成项。
- **changelog.md updated** — Added v0.18.0 section. / 补充 v0.18.0 记录。
- **CLAUDE.md version** — Synced to current version. / 版本号同步。

---

## v0.19.1+ Code Cleanup / v0.19.1+ 代码精简

### Refactoring / 重构
- **Shared scrollable page** — `_DayScrollablePage` / `_ScrollablePage` merged into shared `CalendarScrollablePage`, removing ~92 lines of duplication. / 日/周视图的滚动页合并为共享组件，去重 ~92 行。
- **Duplicate `prefs.setString` removed** — Version changelog check fixed. / 修复版本号检查中重复的 `prefs.setString` 调用。
- **`_NavObserver` gated by `kReleaseMode`** — Debug observer no longer registered in production builds. / 导航观察器仅在 debug 模式注册。
- **Android notification plugin** — `resolvePlatformSpecificImplementation` result cached locally. / Android 通知插件调用结果缓存为局部变量。

---

## v0.19.0 Security & Stability Fixes / v0.19.0 安全与稳定性修复

### Security / 安全
- **Signing key removed from Git** — `key.properties` and `release-keystore.jks` untracked, added to `.gitignore`. Keystore rotation required on next release build. / 签名密钥从 Git 追踪中移除，加入 .gitignore。下次发版需轮换密钥。
- **Release build hardened** — Enabled R8 minification (`isMinifyEnabled`) and resource shrinking (`isShrinkResources`) with ProGuard rules. / Release 构建启用 R8 混淆和资源压缩。
- **Password fallback removed** — CalDAV sync no longer falls back to plaintext DB password when SecureStorage read fails; skips account instead. / CalDAV 同步不再回退到数据库明文密码，SecureStorage 读取失败时跳过该账户。
- **Android permission typo fixed** — `FOREREGROUND_SERVICE` → `FOREGROUND_SERVICE` (Android 14+ foreground service requirement). / 修复 Android 权限拼写错误。

### Bug Fixes / 修复
- **Todo soft-delete sync** — Added missing `isDirty: true` to `deleteTodoProvider` so soft-deleted todos are pushed to CalDAV server. / Todo 软删除补充 `isDirty` 标记，确保同步到服务器。
- **Provider crash guard** — `eventsInDateRangeProvider` now uses `int.tryParse` with fallback, preventing `FormatException` cascade crash. / 事件 Provider 改用 `tryParse`，防止格式异常导致级联崩溃。
- **Color parsing safety** — `ColorUtils.parseHex` now validates input length and uses `tryParse`, returning a default blue on invalid hex. / 颜色解析增加输入校验，非法值回退到默认蓝色。
- **Account deletion cascade** — Deleting an account now properly removes all associated events, todos, reminders, attachments, and tag links in a transaction. / 删除账户时级联清理所有关联数据（事件、待办、提醒、附件、标签），使用事务保证原子性。
- **Changelog read-mark timing** — Version changelog dialog now marks "read" only after user dismisses it, not before showing. / 更新日志在用户关闭对话框后才标记"已读"。
- **Sync error visibility** — Replaced 7 empty `catch (_) {}` blocks in `sync_service.dart` with `debugPrint` logging for diagnosability. / 同步层 7 处静默异常改为 `debugPrint` 日志输出。

---

## v0.9.8 Feedback (12 issues) / v0.9.8 反馈（12 个问题）

### #1 Calendar view switch date jump / 日历视图切换日期跳转
**Issue / 问题**: Switching day/week/month views caused inconsistent dates, title showing wrong month (two Junes). / 切换日/周/月视图时日期不一致，标题显示错误月份（两个六月）。
**Fix / 修复**: Introduced `_anchorDate` as single anchor point, pass `initialDateTime` on view switch, unified title format. / 引入 `_anchorDate` 作为唯一锚点，视图切换时传递 `initialDateTime`，统一标题格式。

### #2 Extra week numbers in week/day view / 周视图/日视图多余周数显示
**Issue / 问题**: kalender showed ISO week numbers by default. / kalender 默认显示 ISO 周数，用户不需要。
**Fix / 修复**: `weekNumberBuilder` returns `SizedBox.shrink()`. / `weekNumberBuilder` 返回 `SizedBox.shrink()`。

### #3 Todo date strip logic errors / 待办日期滑块逻辑错误
**Issue / 问题**: Anchoring logic, arrow behavior, date selection all had issues. / 锚定逻辑、箭头行为、选日期交互都有问题。
**Fix / 修复**: Rewrote `date_strip.dart` to show current week 7 days only, left/right arrows switch weeks. / 重写 `date_strip.dart`，只显示当前周 7 天，左右箭头切周。

### #4 No visual feedback on calendar tap / 日历点击无视觉反馈
**Issue / 问题**: Tapping empty area to create event had no feedback. / 点击空白区域创建事件无任何反馈。
**Fix / 修复**: `_lastTappedDate` + `Timer` for tap highlight. / `_lastTappedDate` + `Timer` 实现点击高亮。

### #5 Month view title date format error / 月视图标题日期格式错误
**Issue / 问题**: Format "7 第三周" missing "月", confusing. / 格式 "7 第三周" 缺少"月"，令人困惑。
**Fix / 修复**: Custom headers — day: "4月30日 周四", week: "4/27 – 5/3", month: "2026年4月". / 改为视图专属头部。

### #6 Settings page structure messy / 设置页结构混乱
**Issue / 问题**: Advanced feature toggles at bottom, AI/CalDAV hidden behind toggles. / 高级功能开关在底部，AI/CalDAV 需要先开开关才能看到。
**Fix / 修复**: Restructured as ExpansionTile, AI/CalDAV/MCP in "Advanced Features" section. / 重构为 ExpansionTile，AI/CalDAV/MCP 放入"高级功能"折叠区。

### #7 Advanced features lack tutorials / 高级功能缺少教程
**Issue / 问题**: Users don't know how to configure AI, CalDAV, MCP. / AI、CalDAV、MCP 用户不知道怎么配。
**Fix / 修复**: Tutorial links next to each advanced feature, created setup docs. / 每个高级功能旁添加教程链接。

### #8 MCP server settings misplaced / MCP 服务器设置位置不合理
**Issue / 问题**: MCP mixed with basic settings. / MCP 和基础设置混在一起。
**Fix / 修复**: MCP moved into advanced features ExpansionTile. / MCP 移入高级功能 ExpansionTile。

### #9 Overdue todo check not timely / 过期待办提示不及时
**Issue / 问题**: App left open past midnight wouldn't trigger overdue check. / app 一直开着过了午夜不会触发过期待办检查。
**Fix / 修复**: One-shot Timer calculating precise delay to midnight, recursive scheduling. / 改为 one-shot Timer 计算到午夜的精确延迟，递归调度。

### #10 Calendar header buttons crowded / 日历头部按钮拥挤
**Issue / 问题**: Date picker tap area too small. / 日期选择器点击区域太小。
**Fix / 修复**: Enlarged tap area, unified colors with `colorScheme.primary`. / 增大点击区域，颜色统一。

### #11 Calendar date jump (same cause as #1) / 日历日期跳转（与 #1 同因）
**Issue / 问题**: `_viewConfig()` not passing `initialDateTime`. / `_viewConfig()` 不传 `initialDateTime`。
**Fix / 修复**: Same as #1. / 同 #1。

### #12 Calendar header layout poor / 日历头部布局不合理
**Issue / 问题**: All buttons crammed in one row. / 所有按钮挤在一行。
**Fix / 修复**: Two-row layout — row 1: date + picker + today button, row 2: view switch + nav arrows. / 两行布局。

---

## v0.10.0 Feedback / v0.10.0 反馈

### #13 Per-minute date change check is wrong / 每分钟检测日期变化没逻辑
**Issue / 问题**: `Timer.periodic(1 min)` to detect midnight, too frequent and illogical. / 用 `Timer.periodic(1分钟)` 检测午夜，频率过高且不合理。
**Fix / 修复**: One-shot Timer with precise delay to midnight, recursive on trigger. / 改为 one-shot Timer 计算精确到午夜的时间差，触发后递归调度下一次。

### #14 CI repeatedly fails on formatting / CI 反复因格式化失败
**Issue / 问题**: Local Flutter version and CI version produce different `dart format` results. / 本地 Flutter 版本和 CI 版本 `dart format` 结果不同。
**Fix / 修复**: Removed `dart format --set-exit-if-changed` from CI. / 从 CI 移除 `dart format --set-exit-if-changed`。

### #15 CI analysis failures suppressed instead of fixed / CI 分析失败用压制而非修代码
**Issue / 问题**: `--no-fatal-infos` suppressed 26 info-level lints. / 用 `--no-fatal-infos` 压制 26 个 info 级别 lint。
**Fix / 修复**: Fixed all 26 infos, achieving zero issues. / 逐一修复所有 26 个 info，达到零 issue。

### #16 Version jumped to 1.0.0 / 版本号跳到 1.0.0
**Issue / 问题**: Version went from 0.9 directly to 1.0.0. / 从 0.9 直接跳到 1.0.0。
**Fix / 修复**: Changed to 0.10.0, all versions before 1.0 are 0.x. / 改为 0.10.0，1.0 之前都是 0.x 递增。

---

## v0.11.0 Feedback / v0.11.0 反馈

### #17 All releases should be marked pre-release / 所有 release 应标记为 pre-release
**Issue / 问题**: v0.9.4~v0.10.0 not marked as pre-release. / v0.9.4~v0.10.0 未标记为 pre-release。
**Fix / 修复**: `release.yml` uses `!startsWith(github.ref_name, 'v1.')`, batch-updated historical releases. / `release.yml` 改为 `!startsWith(github.ref_name, 'v1.')`，手动批量修改历史 release。

### #18 User feedback needs archiving / 用户反馈需归档
**Issue / 问题**: Feedback scattered in conversations. / 反馈散落在对话中，无法翻阅。
**Fix / 修复**: Created `docs/changelog.md` to record all feedback. / 创建 `docs/changelog.md` 记录所有反馈。

---

## v0.12.0 Feedback (19 issues) / v0.12.0 反馈（19 个问题）

### #19 Calendar month→week/day view date inaccurate / 日历月→周/日视图日期不准
**Issue / 问题**: Month view used middle date as anchor (e.g. 4.16), switching to week/day gave wrong date. / 月视图以中间日期为锚点，切换到周/日视图时日期不对。
**Fix / 修复**: Month view doesn't update `_anchorDate`, anchor only changes on user action. / 月视图不更新 `_anchorDate`，锚点只在用户主动操作时变化。

### #20 About page version display wrong, update check broken / 关于页版本号显示不对，检查更新功能失效
**Issue / 问题**: Version hardcoded, update check says "up to date" when it's not. / 版本号硬编码，检查更新显示"已是最新"但实际不是。
**Fix / 修复**: `package_info_plus` for dynamic version; API changed to `/releases?per_page=1` including pre-releases. / 用 `package_info_plus` 动态读取版本号；API 改为包含 pre-release。

### #21 Feedback should stay in-app / 反馈入口应停留在 app 内
**Issue / 问题**: Feedback jumped directly to GitHub. / 反馈直接跳转 GitHub，用户希望 app 内反馈。
**Fix / 修复**: Created `feedback_page.dart` with text input + copy to clipboard + link to GitHub Issue. / 新建 `feedback_page.dart`，支持文本输入 + 复制到剪贴板 + 跳转 GitHub Issue。

### #22 Tutorials need bilingual / 教程需双语
**Issue / 问题**: Tutorials mixed Chinese and English. / 教程中英混杂。
**Status / 状态**: Deferred to next version / 延期至下一版本。Done in v0.17.0. / v0.17.0 已完成。

### #23 New todo default date should be today / 新建待办默认日期应为今天
**Issue / 问题**: `_dueDate` defaulted to null when creating new todo. / 新建待办时 dueDate 默认为空。
**Fix / 修复**: `_dueDate` initialized to `DateTime(now.year, now.month, now.day)`. / 初始化为当天。

### #24 Custom repeat options / 自定义重复选项
**Issue / 问题**: rrule custom repeat rule UI. / rrule 自定义重复规则 UI。
**Status / 状态**: Already provided by rrule_generator library. / 已由 rrule_generator 库提供。

### #25 Touch feedback needs better solution / 触摸反馈需要更好的方案
**Issue / 问题**: Current highlight approach not intuitive enough. / 当前高亮方案不够直观。
**Fix / 修复**: `_lastTappedDate` mechanism implemented in month and day views with semi-transparent primary color, auto-clears after 400ms. / `_lastTappedDate` 机制已在月视图和日视图中实现。

### #26 Time picker should be scroll wheel / 时间选择器应为滚动式
**Issue / 问题**: Used Material TimePicker, should be wheel picker. / 使用 Material TimePicker，应改为滚轮选择器。
**Fix / 修复**: Created `wheel_time_picker.dart` based on `CupertinoDatePicker` + optional keyboard input. / 基于 `CupertinoDatePicker` + 可选键盘输入。

### #27 All todos view / 全部待办视图
**Issue / 问题**: Missing entry to view all todos. / 缺少查看所有待办的入口。
**Fix / 修复**: `todos_dao` added `watchAllNotDeleted()`, new `allTodosProvider`. `date_strip` added "All" chip. / 新增全部待办视图。

### #28 Multi-day todo display / 多天待办显示
**Issue / 问题**: How to display todos with start and due dates. / 有开始和截止日期的待办如何显示。
**Fix / 修复**: Show on due date only; when `startDate ≠ dueDate` and gap > 1 day, show range label (e.g. "3/1 – 3/5"). / 只在截止日期显示，间隔 > 1 天时显示日期范围标签。

### #29 Show changelog after each update / 每次更新后显示更改说明
**Issue / 问题**: Should show changelog popup after update. / 更新后应弹出 changelog。
**Fix / 修复**: `home_page` startup uses `SharedPreferences` to compare versions, popup on change. / 启动时用 SharedPreferences 对比版本号，版本变化时弹出对话框。

### #30 MCP server LAN access / MCP 服务器局域网访问
**Issue / 问题**: Whether MCP supports LAN access. / MCP 是否支持局域网访问。
**Fix / 修复**: Bind address changed from `loopbackIPv4` to `anyIPv4`. / 绑定地址从 `loopbackIPv4` 改为 `anyIPv4`。

### #31 Theme color feature / 主题色功能
**Issue / 问题**: Users want custom theme colors. / 用户希望自定义主题色。
**Fix / 修复**: `theme_provider` added `themeColorProvider`, `app_theme` supports optional `seedColor`. Settings page color picker grid (10 presets + reset). / 新增颜色选择网格。

### #32 UI design should match iOS/macOS quality / UI 设计需向 iOS/macOS 看齐
**Issue / 问题**: Frontend design needs improvement. / 前端设计需要提升。
**Status / 状态**: Ongoing — CupertinoIcons, Material 3 rounded corners. / 持续改进，已使用 CupertinoIcons、Material 3 圆角。

### #33-36 AI Agent design / AI Agent 设计
**Issue / 问题**: AI agent interaction protocol, persistence, task separation, CLI mode. / AI agent 交互协议、持久化、任务区分、CLI 模式。
**Status / 状态**: MCP serves as interaction protocol. Agent-created todos use `mcp-` prefix. CLI mode deferred. / MCP 已是交互协议。CLI 模式延期。

### #37 Clean up entire workspace / 整理整个 workspace
**Issue / 问题**: Project file structure needs cleanup. / 项目文件结构需要整理。
**Fix / 修复**: `flutter analyze` zero issues, no dead code, no duplicate imports. / `flutter analyze` 零 issue，无死代码、无重复导入。
