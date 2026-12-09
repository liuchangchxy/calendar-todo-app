> 本文保留工程安全约束和历史技术教训。旧 UI、阶段及 SPEC 章节仅是当时的证据，不是当前设计或业务权威；参见 [接续入口](START_HERE.md)。涉及具体实现前核对现行源码与 [R9.1 规格](../SPEC.md)。

# Technical Constraints / 技术约束记录

> 防止上下文压缩后遗忘已踩过的坑，导致回归 bug。
> 每次修 bug 或做关键决策后必须更新此文件。

**TL;DR / 快速了解**
- 本文件记录所有技术约束，按领域分组（Calendar / Database / UI / Security / Platform）
- 核心约束：kalender 钉 0.17.x、App Group 家族名 `group.com.dayspark.app` 双写、adhoc 下 macOS 禁 keychain-access-groups、iOS entitlements 三配置接线、小组件 v2 快照 10 键（含 monthDots）、**派生态失效只有一条缝（单写入口 `RecordScope.run` + 提交后发布）**、**`dart:io Platform.*` 全仓唯一读点 = `lib/core/utils/platform_target.dart`（`kIsWeb` 短路在前；缺守卫会白屏）**、版本号必须动态读取、Linux 构建必须 Ubuntu 22.04
- 修改日历/DB/Provider/通知/小组件/Apple 签名相关代码前**必须先读**对应章节

---

## Date Model / 日期模型（A″ 目标，2026-11-15 回滚）

### UI 回滚不等于模型作废（2026-11-15）
- 2026-11-15 起 `main` 的界面是 v0.31.0（规则 16/19）。A″ 的日期与创建结论（Today 读时钟、`browseDate` 唯一、`dueDate ≠ TaskAllocation ≠ Event time`、只继承已表达的精度）仍是**已确认的目标**，写在 SPEC 规则 20 与 `CORE_UX_SPEC` §16。
- 在覆盖全部生产状态（Today 正常/空/键盘、未安排/全部/按日期、月年选择器、composer 未选时段/已选时段/显式截止、日历月/周/日/时间槽、长标题与高密度、桌面）的 UI 设计定稿并评审前，**禁止**再次从模型文档直接改生产代码。
- **Why**: PR #101 证明了“模型正确”不足以推出“界面可用”；表现层必须单独设计、单独评审。回滚保留模型，避免把产品结论一起丢掉。
- **Date**: 2026-11-15

## Calendar / 日历

### kalender 钉 0.17.x minor
- `pubspec.yaml` 只允许 `kalender: ^0.17.x`，禁止跨 minor 升级
- **Why**: pre-1.0 破坏性变更落在 minor；跨 minor 必须先读上游 migration guide 并回归日历测试
- **Date**: 2026-09-22

### 重复事件只按可见窗口展开
- `expandRecurringEvents` 用 `before/after` 窗口参数（`home_page` 传 viewedDate ±45 天），禁止回到 2000–2030 全量展开
- **Why**: 全量展开是性能 bug；±45 天覆盖月视图 6 周网格（anchor 前 7 天、后 34 天）
- **Date**: 2026-09-22

### 重复事件的编辑只写系列锚点（2026-10-19）
- `CalendaEventAdapter` 携带两套时间：`start`/`end` 是展开后的 occurrence（只用于渲染），`seriesStart`/`seriesEnd` 是行的 DTSTART/DTEND；`toUpdateCompanion()` **只写后者**
- `copyWithData(start:)` 对 occurrence **不动锚点**——要移动锚点必须点名 `seriesStart`/`seriesEnd`。普通事件没有"自己的位置"，两者恒等，所以既有的拖拽路径行为不变
- 编辑页编辑的是系列锚点本身（`_start`/`_end` 初值取 `seriesStart`/`seriesEnd`），被点开的实例日期永远不会进 companion；重复日程的页面顶部有说明横幅，删除对话框也明说删的是整个系列
- **Why**: `expandRecurringEvents` 让每个实例共享同一个 `drifId` 却各带自己的时间。编辑页若把渲染时间写回，点开第三次重复只改个标题就会把系列 DTSTART 挪到那一天，整条系列错位（已用回归测试实证：改前 DTSTART 从 10-01 变成 10-03）
- **Date**: 2026-10-19

### 全天事件只在"本次刚切成全天"时归零到午夜（2026-10-19）
- 保存时以 `_isAllDay && !打开时就是全天` 为条件把起止归一为日期；本来就是全天的行**保留原值**
- **Why**: 无条件归一会把既有全天系列（DTSTART 带时分）在"只改标题"时也挪到午夜，违反"未明确修改系列时间则 DTSTART/DTEND 不变"
- **Date**: 2026-10-19

### 重复/全天事件禁止拖拽（S1 系列损坏守卫）
- 第一层：`KalenderCalendarEvent.fromAdapter` 对 `rrule != null || isAllDay` 设 `EventInteraction.allowNone()`（kalender 0.17.0 实测：`TileDraggable` / `TileResizable` 直接返回 child，拖动根本不会发起）
- 第二层：`CalendarSection.onEventChanged` 回调层再拦一次——命中即 `_syncEvents(force: true)` 复位 + SnackBar 说明原因；普通事件落库失败走同一条复位 + 报错路径（与 TaskAllocation 对称）
- **Why**: 拖单次实例会把新时间写回共享 drifId，改坏整个系列。第二层存在的意义是"永远别让界面停在被拖到的位置而库里没变"——静默 `return` 会让用户以为改成功了
- **Date**: 2026-09-22（2026-10-19 补第二层反馈与复位）

### _calendarRange 必须是静态的
- `home_page.dart` 中的 `_calendarRange()` 返回固定的 `DateTime(2000,1,1)` 到 `DateTime(2030,12,31)`
- 不能跟 `_calendarAnchor` 联动
- **Why**: 动态 range 会改变 provider key → `eventsInDateRangeProvider(rangeKey)` 重新加载 → CalendarSection 被销毁重建 → 滑动状态丢失
- **Date**: 2026-05-03

### CalendaEventAdapter == 必须包含所有字段
- equality 和 hashCode 必须覆盖全部字段（含 `seriesStart`/`seriesEnd`/`occurrenceStart`）
- **Why**: Flutter widget diffing 依赖 ==，漏字段会导致旧数据不被替换
- **Date**: 2026-05-02

## Calendar / 日历（A″ 实现，2026-11-15）

### TaskAllocation 是 UTC 瞬时，Event/Todo 是本地墙上时间
- 现象：日历周/日视图的块准时出现在 16:00，块内时间却写成 `08:00 – 09:00`；凌晨 08:00 前的计划还会落到前一天那一列。
- 根因：`TaskAllocationWriter._canonicalRange` 有意把 `startAt`/`endAt` 归一化成 `isUtc: true` 的瞬时（跨设备同步需要绝对时刻），而 Drift 读回来仍标 UTC；Event 的 `startDt`/`endDt` 则按本地时间存读。日历页按**墙上时钟字段**（`year/month/day/hour`）比较和打印，UTC 值一进去就差一个时区偏移。
- 对策：日历适配层单点转换 —— `TaskAllocationCalendarAdapter.fromItem` 里 `startAt.toLocal()` / `endAt.toLocal()`，下游 `calDayBlocks`、块内 meta、月格时间全部拿到本地时间。凡是新增消费 allocation 时间的 UI，先问一句"这是瞬时还是墙上时间"；比较字段必须 `toLocal()`，比较瞬时（`isBefore`/`difference`）可以直接比。
- 守卫：`test/ui/pages/calendar/a2_calendar_page_test.dart`（UTC 存储 → 本地 07:00 的 allocation 必须仍属当天、块内打印本地时间）。
- **Date**: 2026-11-15

### 三视图切换走一个菜单，创建只留一个入口（手机）
- 设计定稿的头部用图标切换视图，但它没有给出月→周/日的完整入口。曾在手机上按模式摆三四个图标（月/周/日 + 今天 + 设置），真机实测把日期标题挤成「11月9日 …」。
- 对策：头部只留**一个视图菜单**（`ValueKey('calendar-view-menu')`，当前模式图标 + 菜单里列 月/周/日）与**一个新建键**（周/日视图；月视图的创建走 FAB，避免同屏两个入口）。设置后台在月视图与今日页可达。
- **Why**：390dp 宽度容不下 5 个图标与完整日期标题共存；菜单比图标墙省 3 个槽位，且不需要用户记住图标语义。
- **Date**: 2026-11-16

### 日历 FAB 直接新建 Event，不弹动作菜单
- 月视图 FAB = 在 `browseDate` 当天直接创建 Event（默认 1 小时），不弹「新建日程 / 新建并安排 / 安排待办」菜单。
- 三动作菜单**只属于具体时间槽**场景（点周/日视图某格 → `calendar_slot_sheet.dart`）。全局 FAB 已经处在"选好日期"的上下文里，再让用户选一次动作是重复提问。
- **Why**: SPEC 规则 19「显式创建语义」。设计说明 §7 早期写的是「FAB 点击弹动作菜单」，已在 `design/opendesign/a2-visual-rebase-2026-11-15/design-notes.md` 与 OpenDesign 项目内一并更正，避免实现者按旧文字回退。
- **Date**: 2026-11-16

## Version / 版本号

### 版本号必须动态读取
- 设置页、关于页用 `PackageInfo.fromPlatform()` 读取
- 禁止硬编码 `'DaySpark v0.17.0'` 这种字符串
- **Why**: pubspec.yaml 版本改了但硬编码不跟着改，APK 显示旧版本
- **Date**: 2026-05-03

### 版本标记由 CI 守卫，SSOT 是 pubspec.yaml
- `tool/check_version_consistency.sh` 校验 `CLAUDE.md`（Current version）、`docs/changelog.md`（`Latest` + 顶部 `## v` 节 + `Previous` 行必须等于第二节版本）、`docs/ROADMAP.md`（`Last updated` + `Current` + `Version` 行）、`server/lib/src/mcp/schemas.dart`（`mcpServerVersion` = pubspec 的 major.minor.patch）
- 门的位置：`ci.yml` `test` job 首步（`test` 是所有构建 job 的 `needs`，不一致即全红）+ `release.yml` `version-gate`（`--tag` 要求 tag = `v<pubspec semver>`，防止打错 tag 发出标注错误的产物）
- **README 徽章与 `docs/START_HERE.md` 不在门内**：徽章已改 shields.io 动态徽章（`github/v/release?include_prereleases`，读 GitHub Releases，无手同步点）；START_HERE 的版本一律指向 `pubspec.yaml` / `docs/ROADMAP.md`，不复制（其自身第 3 行的防漂移原则）
- **`releases/latest` 对本仓库无效**：全部 release 都是 prerelease，GitHub 的 `/releases/latest` 只认非 prerelease → 302 回 `/releases` 列表。徽章靠 `include_prereleases` 参数绕开，文档链接一律用 `/releases`
- **Why**: 四处版本号靠人同步，发布提交漏改一处即静默漂移；tag 与 pubspec 不一致时 `release.yml` 仍会照常出包
- **Date**: 2026-09-24

## Database / 数据库

### ICS import 用 insert 不用 insertOnConflictUpdate
- `ics_service.dart` 里用 `insert(companion)` 直接插入
- 不能用 `insertOnConflictUpdate(Event(id: -1, ...))`
- **Why**: `id: -1` 永远不会匹配已有行，且不传 id 时 Drift 自动生成，不会冲突
- **Date**: 2026-05-02

### emptyTrash 必须级联删除子表
- `todos_dao.dart` 的 `emptyTrash` 必须先删 todo_tags、attachments、reminders，再删 todos
- **Why**: 外键约束，不先删子表会报错
- **Date**: 2026-05-02

## Notifications / 通知

### Alarm ID 用偏移量避免冲突
- Event alarm: id + 500000
- Todo alarm: id + 600000
- **Why**: 同一个 todo/event 的 notification 和 alarm ID 不能冲突
- **Date**: 2026-05-02

### 通知 payload 带 reminderId，snooze 用 reminder.id
- Payload 格式：`parentType:parentId:reminderId`（旧两段格式仍可解析）
- Snooze 以 reminder.id 调度（不再用 parentId+100000 偏移）
- **Why**: parentId 会撞 notification id 空间，且 cancel 够不到 snooze 后的通知
- **Date**: 2026-09-22

### 通知链手工验证清单（真机/模拟器，每次改通知相关代码后过一遍）
- [ ] 创建带提醒的待办 → 到点响
- [ ] 通知上点 Snooze 1h → 1 小时后再次响
- [ ] 通知上点 Mark Complete → 待办完成且剩余提醒不响
- [ ] 完成待办 → 其提醒不再响；取消完成 → 提醒恢复
- [ ] 修改 due date → 提醒按新时间响
- [ ] 待办进回收站 → 提醒不响；恢复 → 未来提醒恢复调度
- [ ] 父待办删除（级联子任务）→ 父子提醒都不响
- [ ] 清空回收站 / 永久删除 → 无残留通知
- [ ] 事件删除/清空事件回收站 → 提醒不响
- [ ] 事件进回收站 → 提醒不响；恢复 → 未来提醒恢复调度（与待办侧对称）
- [ ] **远端改期**（另一台设备/手机改 start 或 due，或 AI·MCP 改期后 pull 到本机）→ 本机该记录的提醒**按新时间重挂**，不留在旧时刻
- [ ] **远端删除**（另一台设备/AI 把记录丢进回收站）→ 本机已排队的通知**到点不再响**
- [ ] 重启设备 → 提醒仍会响（ScheduledNotificationBootReceiver）
- [ ] 语言切中文后新建提醒 → 通知文案为中文
- [ ] Android 14+：系统设置→精确定时权限已授予（设置页有引导入口兜底）
- **Date**: 2026-09-22

### time-sensitive entitlement 的设备门：个人 team 不支持 capability，上真机/TestFlight 前必须 keep/remove 拍板
- `ios/Runner/Runner.entitlements` 保留 `com.apple.developer.usernotifications.time-sensitive` + 代码两路径（schedule/snooze）`interruptionLevel: .timeSensitive`；但**个人免费开发 team 不支持该 capability** → `flutter build ios`（device）在 provisioning profile 创建阶段 **fail-closed** 失败（无损坏产物）；模拟器/CI 不受影响
- 真机/AdHoc/TestFlight 前二选一并记录决策：**保留**（付费 team 开启 capability）或**移除**（删 entitlement 中该单行——代码优雅降级为普通 `.active` 行为，无需改 Dart）
- macOS 侧 `timeSensitive` 无对应 capability 时由系统降级，故意不动 macOS entitlements
- **Why**: 与 macOS keychain 同类的「capability 与签名身份不匹配」风险——这次落在构建期 fail-closed 而非启动期 SIGKILL，但放行真机签名前不拍板就发不出 TestFlight 包
- **Date**: 2026-09-24

## Time Picker / 时间选择器

### CupertinoDatePicker 不强制 24h
- 不传 `use24hFormat` 参数，让它跟随系统 locale
- **Why**: 强制 `use24hFormat: true` 导致 12h locale 的用户看到错误的格式
- **Date**: 2026-05-03

## UI / 界面

### 待办工具栏窄屏必须折行，不能只靠 Flexible 压缩
- 三个视图分段控件（未安排 / 全部待办 / 按日期）在 <430px 宽度下改为整行等宽，筛选按钮落到第二行；桌面宽度下仍是一行 + `Spacer`。
- **Why**: 分段控件用 `Flexible` 只压缩不换行，中文标签 + 筛选按钮在 390px 视口下会溢出 81px（`RenderFlex overflowed`），而原型在 360px 断点就是折行的。
- **Date**: 2026-11-10

### 搜索收件箱建议项必须使用真实 Todo 完成控件
- 搜索页空查询下的收件箱建议 Todo 使用 `TodoListTile` 或等价的独立 Checkbox；不要用装饰性空心圆加整行 `ListTile.onTap` 伪装完成控件。
- 手工验收搜索页时区分空查询建议项与提交查询后的搜索结果。屏幕上有空心圆不代表运行时存在 Checkbox；需核对实际控件树与点击区域，并同时验证 Checkbox 完成、标题/正文编辑。
- **Why**: Windows 上空查询建议项实际是 `ListTile`，圆圈只是 `CupertinoIcons.circle`，点到它会触发整行编辑；既有测试输入了查询词，只覆盖结果行 `TodoListTile`，漏掉了真实 GUI 使用的建议路径。
- **Date**: 2026-10-05

### Computer Use 截图：区分窗口观察与截图文件落盘
- CUA 返回的应用窗口画面只能证明“观察到了窗口”，不能证明项目目录已生成截图文件；交付截图前必须检查目标目录并打开核验图像内容。
- macOS 截图必须选择目标应用窗口，不得把全屏截图误当成应用截图；如系统截图权限/保存流程失败，应明确报告失败，不以未经验证的替代方式宣称完成。
- **Why**: Todo 对标调研中曾误存全桌面图并误报截图进度；随后 ScreenCaptureKit 因终端无屏幕录制权限失败，说明观察能力与文件截图能力不是一回事。
- **Date**: 2026-10-01

### 主题色不能用 const 引用运行时值
- `SizedBox(child: CircularProgressIndicator(color: Theme.of(context)...))` 不能加 const
- **Why**: Theme.of(context) 是运行时值，const 构造函数要求编译期常量
- **Date**: 2026-05-02

### 行内富余量归标签，不归 `Spacer`（2026-11-15）
- 现象：分组头的计数/浮动时间停在行中间（`A2GroupHead`），看起来像没对齐的错觉。
- 根因：`Row` 里 `Flexible(label)` 与 `Spacer` 都是 flex:1，剩余宽度被二者平分；标签只要一半，Spacer 拿走另一半。
- 对策：标签用 `Expanded`，不要 `Flexible` + `Spacer`；需要右侧控件时把计数与控件排在标签之后。同理，`A2MetaLine` / `A2Block` 的 meta 行只让**正文**参与收缩，分隔符、间距、chip 是固定标记，平分会把 "Due today 18:00" 截成 "Due today 1…"。
- **Date**: 2026-11-15

### 新捕获行底色用 `surface-2`，`primary-soft` 只属于选中/强调（2026-11-16）
- Today 捕获后 5 秒内的高亮行、以及其他「刚发生、提示一下」的底色一律用 `ds.surface2`。
- `primary-soft` 是选中态与强调态（当前项、已选时段、段控选中），拿来做瞬时高亮会让用户误以为那一行被选中。
- **Why**: Visual Rebase 已清过一次同类误用；本轮真机走查又抓回一处（`today_page.dart` `_unplannedRow`），故写进约束防止第三次。
- **Date**: 2026-11-16

## Architecture / 架构

### 派生态失效只有一条缝：单写入口 + 提交后发布
- 进程内一切 `events`/`todos`/`reminders` 行写入必须经 `RecordScope.run(db, (tx) async { ... })`，写与登记在同一函数体内（写入口 = `lib/domain/records/writers/**`）。**发布只发生在事务提交之后**（`RecordScope.run` 在 `runZoned` 返回后 `publish`）：回滚 = 零发布
- 引擎/DAO 不得自开 `db.transaction`（或 `exclusively` / `runWithInterceptor`）再调 `RecordScope.run` —— 会 fail-fast 抛 `StateError`（那里的"提交"只是 `RELEASE SAVEPOINT`，外层回滚会留下幽灵事件）。已有 `db.transaction` 要换成本缝自己开事务
- **派生文物化写登记为空**：重排器算出的触发时刻回写 `reminders.triggerTime` 经 `ReminderWriter.materializeTrigger`（还在缝内、但**不登记**）——它不改变领域事实，登记会让事件在总线上转一圈回到重排器自己（空批被 `publish` 丢弃）
- **同步 applier 不回灌 outbox**：远端真值落地走 `EventWriter/TodoWriter.applyRemote*`（只写行 + 登记）。若顺手 `SyncOutbox.enqueue*`，服务端权威值会回声成一次本地推送（改期回声、tombstone 回声删除）
- **软删一律"行保留 + 靠父行状态判定"，只有硬删才连带删行（2026-09-25 统一，此前本地/远端不对称）**：本地软删（`EventWriter.softDelete`）与远端 tombstone（`applyRemoteTombstone`）现在都**保留**提醒行、父行只置 `deletedAt`——"进回收站 → 恢复"两条路径都能把同一批 id 重新排上（此前本地软删**硬删**行，事件恢复后提醒永久沉默，是与待办侧不对称的异类；远端 tombstone 一贯保留行——pre-T4 的 applier 根本不动提醒行）。两侧差别只剩**登记格**：本地软删登记 `applied`（`previousReference` = 写前 `startDt`；**不登记 `removed`**——记录仍在回收站里，而 `removed` 的语义是"记录已不存在"），由重排器读父行 `deletedAt != null` 走 `inactive` 档撤通知；远端 tombstone 仍登记 `removed` + `reminderIds`（远端删除不是用户在本机做过的动作、也不知本机有哪些行，故按父级整体携带删前 id）。**硬删必须连带删行**：`hardDeleteEventWithChildren` / `emptyEventTrash` / 待办 `permanentDelete` / `emptyTrash` 删行并发 `removed` + `reminderIds`，否则永久删除后留下的惰性行成永久垃圾 → `SPEC.md` §3.5 规则 4；`docs/ROADMAP.md` Pending Items P3 #5（已关单）
- 守卫：`test/architecture/record_seam_guard_test.dart`（G1 写入白名单 / G3 已删通道符号在 `lib/ui/` 零出现 / G4 `RecordScope.run` 站点数 == `_scopeRunSites`）；棘轮账本 `tool/record_seam_baseline.txt` —— **未登记的违规即红，条目失效 / 条数变少 / 等量置换也红**（逼审查者在 diff 里看见）。基线现为空 = 全仓零豁免，新增写入必须进白名单目录，不得往基线里加
- **已知限制（诚实披露，不假装覆盖；口径与 `test/architecture/record_seam_guard_test.dart` 头注释一致，改守卫请同改本行）**：跨 DB 嵌套不拦（只探测"是否已在 `RecordScope` 里"）；`final dao = db.todosDao; dao.markComplete(..)` 这类**别名**调用漏网（当前 `lib/**` 无此写法）；**表名经变量/拼接传入**（`db.update(table)`）、`customStatement` / `db.execute` 直写 SQL、以及任何不出现 `into|update|delete` 字样的自定义封装都逃逸——守卫的保证是"常见写法必红"（**含拆行写法**：`await db` / `.into(` / `db.todos,` 各占一行由"空白归一化"那一趟接住，selftest 有 3 条 fixture），不是"证明没写表"；缝**盖不住跨进程写**（`bin/dayspark.dart` 直开同一库文件，靠冷启动/恢复前台重算兜底，见 `SPEC.md` §5 规则 9）；漏发**不是运行期异常而是静默过期**，防线是编译期（`tx` 必填）+ 守卫，不是运行期自检
- **Why**: 派生态失效曾靠三条临时通道（provider 内联手调 / UI save 补丁 / 小组件 `tableUpdates`），合起来仍留 7 处盲区、其中 3 处用户可见；根因是没有单一失效机制
- **Date**: 2026-09-24

### 基础设施服务放在 lib/infrastructure/ 而非 domain/services/
- 平台插件调用（alarm、notification、home_widget）→ `lib/infrastructure/platform/`
- `domain/services/` 只保留纯领域逻辑（ai_scheduler、ics）
- **Why**: 平台 API 变化不应触及领域层；基础设施可独立替换
- **Date**: 2026-05-14 (updated 2026-09-22: CalDAV sync 与客户端 MCP 已移除)

### file_reader 属于 data 层
- `lib/data/file_reader.dart` + `_native.dart` + `_web.dart`
- 不在 `core/utils/`，因为文件 I/O 是数据访问操作
- **Date**: 2026-05-14

## Routing / 路由

### 桌面壳层在路由之外渲染时，取 router 必须用 `GoRouter.maybeOf`（2026-10-23）
- 现象：`WorkspaceSidebar` 通过 `ShellRoute` 常驻后，仍可能在**没有路由**的上下文里构建——`HomePage` 自己包 `WorkspaceScaffold`，测试也直接挂页面；此时 `GoRouter.of(context)` 抛 `GoError: There is no GoRouterState above the current context`，页面整块炸掉（表现为 `RenderFlex overflowed by 98560 pixels` 这种离谱数值）
- 对策：`WorkspaceSidebar.currentPath` 用 `GoRouter.maybeOf(context)`，拿不到就返回 `/`；跳转同样 `GoRouter.maybeOf(context)?.go(...)`
- **Why**: 壳层是"可缺席的装饰"，不是路由的一部分；把 router 当必需依赖会把纯组件变成只能在特定挂载方式下工作
- **Date**: 2026-10-23

### 导航状态只有两个写点，跨页跳转必须走 URL（2026-10-23）
- 现象：侧栏点"待办"只改 `workspaceTabProvider`，但 Home 若重新挂载会从 `defaultTabProvider` 读回默认值 → 点了没反应
- 对策：侧栏跳转统一 `go('/?tab=N')`（`HomePage` 的 `initialTab` 消费它），provider 只做当前会话的单一所有者
- **Why**: provider 是"当前选中"，URL 是"要去哪"；两者混用会出现"状态改了、界面没动"
- **Date**: 2026-10-23

### 新页面一律走 `WorkspacePage`，不要自建 Scaffold + AppBar + 返回箭头（2026-10-23）
- 自建外壳在桌面端会退回手机形态（页面里再出现一条导航栏和返回按钮），与常驻侧栏叠加成两层壳
- `WorkspacePage` 在移动端是 AppBar，在桌面端是紧凑工作区头；`maxContentWidth` 控制宽屏内容列
- **Date**: 2026-10-23

### 新建与编辑共用一个表单页，点开对象先进只读详情（2026-10-23）
- `TodoFormPage` / `EventFormPage` 传对象即编辑、不传即新建；点开列表项进 `TodoDetailPage` / `EventDetailPage`
- **Why**: "看"和"改"若共用同一个手势，误触会直接改坏一行数据；两个页面也曾经长出两套不一致的字段与校验
- **Date**: 2026-10-23

### URL query params 用 tryParse 不用 parse
- `app_router.dart` 里 `int.tryParse` 而不是 `int.parse`
- state.extra 使用前必须做类型检查
- **Why**: URL 参数可能为空或格式不对，parse 会抛异常
- **Date**: 2026-05-02

## Security / 安全

### 密钥文件禁止提交到 Git
- `key.properties`、`*.jks` 必须在 `.gitignore` 中
- CI 中从 **GitHub Secrets** 注入：`ANDROID_KEYSTORE` (base64)、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS`
- `release.yml` 的 `build-android` job 在 `flutter build` 前通过 `echo "${{ secrets.ANDROID_KEYSTORE }}" | base64 -d` 还原 keystore 文件
- `build.gradle.kts` 有 `if (keystorePropertiesFile.exists())` 守卫，无 keystore 时跳过签名（CI 验证构建走 unsigned 路径）
- **Why**: 签名密钥泄露可导致供应链攻击
- **Date**: 2026-05-14 (updated 2026-05-17)

### Release 构建必须启用 R8 混淆
- `build.gradle.kts` release buildType 必须有 `isMinifyEnabled = true`
- **Why**: 不混淆的 APK 类名/方法名/字符串明文可读，逆向极容易
- **Date**: 2026-05-14

### Provider 中解析外部输入用 tryParse + fallback
- `eventsInDateRangeProvider` 等 family provider 解析 key 时用 `int.tryParse`
- 解析失败返回空数据而非抛异常
- **Why**: 异常 key 会导致 Provider 级联崩溃，整个视图白屏
- **Date**: 2026-05-14

## Home Widget / 小组件

### App Group 固定 `group.com.dayspark.app`，宿主与组件必须同组
- iOS 宿主与 widget extension 的 entitlements `application-groups` 都必须含 `group.com.dayspark.app`；**macOS Runner 的 DebugProfile/Release 曾整段缺失**，沙盒宿主写不进组件读的 suite
- `lib/main.dart` 在 `WidgetsFlutterBinding.ensureInitialized()` 后立即 `HomeWidget.setAppGroupId('group.com.dayspark.app')`（仅 iOS），必须在任何 `saveWidgetData` 之前
- **Why**: 不同组 = 静默写入失败，组件永远显示旧数据；改组名需同时改 5 个 entitlements + Swift/Kotlin 读取端，禁止单边改
- **Date**: 2026-09-24（P4 资产统一群组从 `group.com.calendarTodoApp` 迁移到 `group.com.dayspark.app`，宿主/组件/代码三处必须原子同改）

### `home_widget` 平台 API 仅允许 Android/iOS
- 所有 `HomeWidget.*` MethodChannel 调用必须受 `lib/core/utils/platform_target.dart` 的 `homeWidgetPlatform` 守卫；Android/iOS 保持原路径，macOS/Windows/Linux/Web 安全 no-op
- Web 判断必须先于 `defaultTargetPlatform` 能力判断，避免移动浏览器 UA 被误当作原生插件实现
- **Why**: home_widget 官方平台 API 仅支持 Android/iOS；桌面/web 调用会抛 `MissingPluginException`
- **Date**: 2026-10-05

### 小组件刷新由领域事件总线驱动，不再挂 `tableUpdates`
- `homeWidgetAutoRefreshProvider` 订阅 `RecordBus.of(db).changes`（**领域事件总线**，不再是 `db.tableUpdates`），经 `WidgetRefreshScheduler` 合并后调 `HomeWidgetService.updateWidget`：400ms 防抖、文本输入持有焦点时推迟、兜底上限 4s、同一时刻最多一个 in-flight，运行中到达的请求合并成一次补跑；快照**永远重写**（晚装的小组件直接读它，且旧快照 `pendingTaps` 只能靠重写清除），只有原生广播 `refreshNativeWidgets()` 受 `hasWidgets` 探针门控（零实例时无接收者）；闹钟侧由 `ReminderReconciler` 订阅同一条总线
- 驱动源必须保持"写路径的副产物"：**禁止**改回 `tableUpdates`——`TableUpdate` 只有 `{table, kind}`、**无行 id**，结构上不可能驱动逐记录闹钟重排；**禁止**改为逐 provider 手动调刷新
- 旧条目里"UI 绕过 provider 直写库，挂 provider 会漏"的理由**已过期**：v0.25.0 起 `events`/`todos`/`reminders` 的行写入收敛到 `lib/domain/records/writers/**`（守卫 G1 强制），UI 层零裸写。现行理由门槛更高：**唯一发点**（`RecordScope.run` 提交后发布）才是不可绕过的路径
- 冷启动读不触发（总线只在写时发）；冷启动刷新保留在 `home_page` initState
- **Why**: 进程内统一走缝，不再维护第二套失效机制；跨进程写（CLI）与非记录刺激（locale/theme/跨午夜）盖不住，由重算兜底
- **Date**: 2026-09-22（2026-09-24 债务2 T4 重写：驱动源 `tableUpdates` → `RecordBus`；原条目"UI 直写"前提已随单写入口失效）

### 小组件快照收敛至 Action 投影（Snapshot v3）与独立命令队列
- **快照契约 v3**：`widget_snapshot` v3 包含 `{version: 3, generatedAt, today: {timeline, actions}, upcoming: {days, items}, monthDots, pendingTaps, ui, theme}`。
  - `today.timeline`：统一聚合事件（EventOccurrence）与有效任务安排（TaskAllocation），按开始时刻升序排列。
  - `today.actions`：统一聚合今日 Action 项（Todo 截止与 TaskInstance 实例），对齐 Action 页面投影规则。
  - `upcoming.items`：今天之后连续 7 天的事件与任务安排，日期计算使用 `DateTime(y, m, d + n)` 严格公历算术。
  - `monthDots`：自然月内包含事件或安排的日期集合。
  - 迁移兼容：读取端兼容旧版 v2 结构；旧版独立三键（`today_events`、`pending_todos`、`todo_count`）已在原生端全面迁移至 snapshot 后停止双写。
- **单写入者（Single-Writer）与独立命令存储**：
  - 原生小组件为纯只读渲染器，**严禁直接打开或写入 SQLite 数据库**。
  - 用户在小组件上勾选完成任务时，原生端不修改快照 JSON blob（避免 Read-Modify-Write 覆盖竞争），而是原子写入独立平台键 `widget_command_<commandId>`（Android `SharedPreferences`，iOS/macOS `UserDefaults`）。
  - 命令格式为强类型 `WidgetCommand`（含 `target: "todo" | "taskInstance"`、`commandId`、`occurrenceId` 等），支持对重复任务具体实例进行打勾完成。
  - Flutter 客户端在 App 启动、前台唤醒（Resumed）与小组件快照刷新前，通过平台通道批量拉取并排空命令；按发生时刻顺序经由 `toggleTodo(todo, occurrenceId: occurrenceId)` 统一领域写入器落库，完成后调用 ack 删除原生存储中的命令键。
- **Why**: 独立命令键消除了快照刷新与用户打勾并发时的覆盖丢失竞争；Single-Writer 保证 SQLite 事务完整性与同步一致性。
- **Date**: 2026-10-07（Phase 4 收敛：Issue #9）

### 小组件快速添加通路：home_widget interactivity 回调 + `dayspark://quick-add`
- widget 按钮点击走 `HomeWidget.registerInteractivityCallback(widgetInteractivityCallback)`（main() 注册，vm:entry-point）；回调**只做导航**（→ `/todo/new?source=widget`），不碰数据库——落库只在 flush 的 pendingTaps 消费路径
- 通用 deep link 统一翻译函数 `widgetDeepLinkLocation`（`dayspark://quick-add` → quick-add location）；go_router 只认 path 不认 scheme，scheme→path 的映射必须集中在此
- Android intent-filter / iOS URL types 注册在原生任务（T3）；本任务只保证 Dart 侧 route + 回调入口存在
- **Why**: 双通道（SP 队列勾选 + interactivity 导航）职责分离，防双写库
- **Date**: 2026-09-24

### 小组件几何按测量高度推导，禁止名义行数；hit target 是布局框不是图标
- 原生三组件（Todos / Action / Calendar）的行数、日格高度、摘要行数一律由 `WidgetSupport.dimensionsOf` 得到的实际高度算出：行预算 = `(height - 实际绘制的 chrome - 页脚) / 行高`，日格 = 高度均分后按 `27/32/36/40/44` 档位吸附（每档必须有对应 layout），摘要行 = 剩余高度能放几行就是几行
- 触控尺寸写在 layout 上（行/键 ≥48dp、勾选框 48×48dp），**不要**只放大字号或图标——RemoteViews 的点击区是 View 边界，缩字形不改命中区
- **Why**: 名义数量（月历固定 6/2 行、Action 按大 150+60 / 中 120+40 / 小 60+0 固定扣除）会被 launcher 直接裁掉或留下空白；实测出现过"摘要被切"与"340dp 卡片只画 2 行"两种回归。声明的最小尺寸也必须能装下名义几何（250dp 卡片放不下六周月份时退到 24dp 日格），否则最小尺寸本身就是裁切
- **Date**: 2026-11-14

## Apple Signing / Apple 签名

### adhoc/teamless 签名下 macOS entitlements 禁止出现 `keychain-access-groups`（整键必须缺失）
- `macos/Runner/DebugProfile.entitlements` 与 `Release.entitlements` 在 adhoc/teamless 签名（本地 debug 直跑、CI release/DMG）下**不得包含** `keychain-access-groups` key——**空数组也不行**
- 现象：`$(AppIdentifierPrefix)` 展开为裸 bundle id → sandboxed adhoc app 被 taskgate 以 `Invalid Signature` SIGKILL（`codesign --verify` 仍通过、`spctl` 是红鲱鱼）；2026-09-24 用户实测崩溃，填值版与**空数组版均 exit 137**，整键删除后存活（VM service + GoRouter home）
- `flutter_secure_storage` 落 default keychain partition（Dart 侧不传 groupId）；只有真实 Developer-ID/Team 签名构建才可加回该键（WHY 注释留在 plist dict 内）
- **Why**: upstream README 的 empty-array 写法只适用于有真实签名身份的场景；macOS 27 adhoc+sandbox 下 key 存在即触发 taskgate 拒绝，CI macOS DMG 走同一 adhoc 路径会全军覆没
- **Date**: 2026-09-24

### iOS `Runner.entitlements` 必须挂在全部三个构建配置
- `ios/Runner.xcodeproj/project.pbxproj` 的 Runner Debug/Release/Profile 必须各有 `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`（现位于 :728/:911/:934）；文件存在但 pbxproj 不引用 = **inert**（2026-09-24 实锤：entitlements 文件从未被接线，time-sensitive/app-group 都没真正嵌入，旧「sim build 绿」门禁是空的）
- 新增/修改 entitlement key 后必须用 `xcodebuild -showBuildSettings` 核对该配置，并检查构建产物链接进的 `__TEXT,__entitlements` 段；注意 Xcode 27 对 `iphonesimulator` SDK 报 `ENTITLEMENTS_ALLOWED = NO`——`codesign -d --entitlements -` 在 sim 产物上打印空 `{}` 是平台策略，不代表没嵌入
- **Why**: 接线遗漏让 entitlement 静默失效，验收门形同虚设；三配置缺一（如只挂 Release）会在对应构建形态下丢失 capability
- **Date**: 2026-09-24

### `build-ios-simulator`：无证书 iOS 编译门（首跑未验）
- `ci.yml` 新增 `build-ios-simulator` job（`needs: test` → `runs-on: macos-latest` → `flutter build ios --simulator --debug`），是个人/无证书 team 下的 iOS 编译门；对 `ci.yml` 的改动 insertion-only（只新增 job/步骤，不动既有逻辑）
- **首跑未证实**：job 本地同命令跑绿过，但 CI 运行时行为要到首次普通 push 才验证——按正交法则，首次 push 必须盯该 job 首跑
- 与上条互补：sim 编译绿 **≠** entitlement 已嵌入（Xcode 27 对 `iphonesimulator` 的 `codesign -d` 打空 `{}` 属平台策略；嵌入验证见上条 `Runner.entitlements` 的 `__TEXT,__entitlements` 段检查）
- **Why**: 个人 team 无证书、device `flutter build ios` 在 provisioning 阶段 fail-closed，没有此门则 iOS 编译回归只能靠手工冒烟兜底；同时防止把「sim 编译门」误当 entitlements 验收门（旧「sim build 绿 = 门禁空」教训）
- **Date**: 2026-09-24

### pending_todos 查询：NULL 到期沉底 + 过滤子任务
- `ORDER BY (due_date IS NULL) ASC, due_date ASC` + `parentId.isNull()`
- **Why**: 普通 `ASC` 在 SQLite 中 NULL 排最前，组件三个槽位会被无日期/子任务占满
- **Date**: 2026-09-22

## Linux Distribution / Linux 分发

### Linux 构建必须在 Ubuntu 22.04 上执行
- CI 中 Linux 构建 job 的 `runs-on` 必须是 `ubuntu-22.04`，不能用 `ubuntu-latest`
- **Why**: Ubuntu 22.04 的 GLIBC 是 2.35，这是支持的最低目标版本。用更新系统构建会引入高版本 GLIBC 依赖，导致用户在旧系统上无法启动
- **验证方法**: `tool/check_glibc_version.sh` 会检查产物 GLIBC 版本需求不超过 2.35
- **Date**: 2026-05-14

### Linux 分发不做 Flatpak/AppImage/Snap 双轨制
- 只维护裸二进制 bundle 分发（`flutter build linux --release` 产物）
- 不做 Flatpak 打包，不做双轨制
- **Why**: 项目用户群体偏技术，Ubuntu 22.04 基线覆盖绝大多数用户。双轨制维护成本 > 收益
- **Date**: 2026-05-14

### 新增原生依赖前必须检查 GLIBC 基线
- 引入包含 `.so` 的 Flutter 插件后，在 CI 中通过 `tool/check_glibc_version.sh` 验证
- **Why**: 插件原生 `.so` 可能引入高版本 GLIBC 依赖，CI 未捕获会导致发布后用户无法运行
- **Date**: 2026-05-14

## Database / 数据库 (continued)

### subtask parentId 不加外键约束
- `todos.parentId` 定义为 `IntColumn get parentId => integer().nullable()()`，不设置 `REFERENCES todos(id)`
- 删除父待办时使用软删除（`deletedAt`），子待办的 `parentId` 保留
- **Why**: 子任务删除后父任务可能还存在，不需要级联删除；自引用 FK 在迁移中容易引发循环依赖
- **Date**: 2026-05-15

## CLI / 命令行

### CLI 数据库路径必须匹配 Flutter 应用
- `bin/dayspark.dart` 中的路径生成逻辑：
  - Linux: `$XDG_DATA_HOME/com.dayspark.app/calendar_todo.db` (fallback `~/.local/share`)
  - macOS: `~/Library/Application Support/com.dayspark.app/calendar_todo.db`
  - Windows: `$APPDATA/com.dayspark.app/calendar_todo.db`
- 如果 Flutter 应用更改了数据库路径，CLI 必须同步更新
- **Why**: CLI 和 GUI 共享同一个 SQLite 数据库文件，路径不一致会导致数据隔离
- **Date**: 2026-05-15

## Web / 网页

### app_database.dart 不能导入 drift/native.dart
- `lib/data/local/database/app_database.dart` 不 import `package:drift/native.dart`
- CLI 专用的 `NativeDatabase` 调用在 `lib/data/local/database/app_database_file.dart`
- **Why**: `drift/native.dart` 依赖 `dart:ffi`，而 `dart:ffi` 在 web 上不可用。web 构建使用 `drift_flutter` 的 WASM 后端（`DriftWebOptions` + `sqlite3.wasm`），不需要 native SQLite
- **Date**: 2026-05-15

### CLI 复用 Drift DAOs，不手写 SQL
- `bin/dayspark.dart` 使用 `AppDatabase.forFile()` + `NativeDatabase`（纯 Dart，不依赖 Flutter）
- 全部表定义、迁移、类型安全查询共享 Flutter 项目同一套 Drift 注解
- `lib/data/local/database/connect_flutter.dart` 隔离了 Flutter 的 `driftDatabase()` 调用，CLI 不导入该文件
- **Why**: 消除两份 Schema 维护成本；CLI 自动获得全部 9 表 + 迁移支持；`NativeDatabase` 来自 `package:drift/native.dart`，无需 Flutter
- **Date**: 2026-05-15

## Windows Build / Windows 构建

### Windows release AOT 崩溃 (MSB8066 / gen_snapshot exit code -1073740791)
- **现象**: `flutter build windows --release` 在 `gen_snapshot --snapshot_kind=app-aot-elf` 步骤崩溃，报错 `Unexpected object (Class with illegal cid, full-aot): NativeLaunchDetails`，然后 AOT snapshotter crashed with exit code -1073740791
- **影响版本**: Flutter 3.41.5 / 3.41.7 / Dart 3.11.x
- **触发类**: `package:flutter_local_notifications_windows/src/ffi/bindings.dart` 中的 `NativeLaunchDetails` FFI struct
- **已排除的假设**:
  - ❌ 不是 runner image 问题（windows-2022 和 windows-2025 都崩溃）
  - ❌ 不是 tree-shaking 问题
  - ❌ 不是 `final class` vs `base class` 问题（两者都崩溃）
  - ❌ 不是 struct 内的 getter 问题（移除 getter 后仍然崩溃）
- **根因**: Dart VM `gen_snapshot` 对 `NativeLaunchDetails` FFI struct 的 AOT 序列化 bug。该 struct 在回调中按值传递（`ffi.Void Function(NativeLaunchDetails details)`），包含嵌套 struct 和 `Pointer<Utf8>` 字段，触发 VM 内部 class ID 错误
- **最终方案**: 将 `patches/flutter_local_notifications_windows/` 替换为纯 Dart stub 实现，不依赖 FFI、不编译原生 DLL。Windows 通知功能暂时禁用，但 Windows release 构建可以成功
- **Flutter 版本**: release.yml 统一使用 3.41.7（与 CI debug 和 macOS release 一致）
- **CI lint**: `analysis_options.yaml` 排除 `patches/**` 目录，避免第三方补丁包的 pre-existing lint 警告导致 CI 失败
- **Date**: 2026-05-16

## Web 构建 / Web Build

### `dart:io` 的 `Platform.*` 全仓只允许一个读点（web 上是一调用就抛的 stub）
- `Platform.isAndroid` / `isIOS` / `operatingSystem` 在 web 产物里是**无条件抛异常**的 stub；若在 `runApp` **之前**命中，**整页白屏**（v0.25.0 Web 产物实测如此）
- **规则**：`lib/**` 里 `Platform.*` 只允许出现在 `lib/core/utils/platform_target.dart`，且每次读取必须与 `kIsWeb` **同行**（短路在前）；其余代码一律用 `isAndroid` / `isIOS` / `isNativeMobile`。新增平台差异判断时改这个文件，别在调用点新写 `Platform.*`
- **机械守卫**：`test/architecture/web_platform_guard_test.dart` —— 白名单外的 `Platform.*` 即红；白名单文件里没跟 `kIsWeb` 同行也红；扫描器自带违规/合规样本自证 + 受守卫站点计数（增删要在 diff 里被看见）
- **不要**用 `defaultTargetPlatform` 替代 `Platform.isX` —— web 上它按浏览器 UA 返回 `android`/`iOS`，会去调不存在的原生实现；把它当"有没有原生能力"的闸门用时（如设置页「系统闹钟」开关、精确闹钟授权），必须 `!kIsWeb &&` 先行
- **Why**: 2026-09-26 发现 v0.25.0 Web 白屏，根因 `main.dart` 在 `runApp` 前调 `AlarmService.init()` 缺守卫；同类点 `notification_service.dart:116`（被上游 `.catchError` 吞掉 → web 上通知静默不初始化）、`notifications_section.dart:37/53`（Android 手机浏览器会露出「系统闹钟」开关）。完整事故条目与实施决策见 `DECISIONS.md`
- **防复发判据（已接 CI）**：`tool/web_smoke.dart` —— 静态服务 `build/web` + headless Chrome(CDP) 截图 + 手写 PNG 解码（零依赖），断言「**唯一颜色数 > 1** 且与主色差异 > 8 的像素占比 ≥ 0.5%」（纯白 = 1 色），比字节数可靠；**同时挂 `ci.yml` 与 `release.yml` 的 `build-web`**（发布门也挡：v0.25.0 正是从 release 链路发出去的），失败时截图作为 artifact 上传
- **判据是启发式，已知两类误判（据实披露，别当它是"空白探测器"）**：内容稀疏但真实渲染的页面（标题 48px + 一段正文 → 着墨比 0.385%）会被判白屏；纯 CSS 渐变底的空白页（着墨比 89%）会被放行。本 App 首屏余量约 31 倍（≈15.5% vs 0.5% 阈值），且生成的 `index.html` 无 CSS 背景，故 pre-`runApp` 抛错仍落在纯白上。颜色判据管的是"白不白"，管不了"是不是我们的 App"（第 317 行上方那条正身信号专管这个）；白屏事故里宿主元素**已挂载**，所以它不能单独当判据，但缺少它 + 主脚本没加载 = 根本不是 App，必须红
- **判据不止"不白"（2026-09-26 审查补）**：初版只按颜色判，审查当场演示了假绿——把宿主探测降级成诊断后，一张**根本不是 App** 的 502 占位页（非纯白）会 PASS。现在四道正身信号缺一不可：① 产物目录自检（`index.html` + Flutter 引导脚本 + `main.dart.*` 齐件，否则当场拒）；② 主文档（**仅主框架**，按 `frameId` 过滤）状态 2xx/304；③ Flutter 主脚本（`main.dart.js/.mjs/.wasm` 或 `flutter_bootstrap.js`）加载成功；④ 宿主元素存在（换渲染器时用 `--allow-missing-host` 放行，别把闸门整个拆掉）。另：静态服务已改为**拒绝点段**（`.`, `..`, 含 `/` 或 `\` 的段）—— `..%2f` 会被 `pathSegments` 解成段内斜杠，前缀比较挡不住；非法 UTF-8 转义（`/%c0%ae`）答 400，而不是让 handler 抛异常带走整进程（那抛在 HttpServer 自己的 zone 里，`runSmoke` 的 try 接不住）
- **红色控制（2026-09-26 实跑）**：非 Flutter 占位页 → `不是 Flutter web 产物`；产物齐件但引擎没启动（零字节 `main.dart.js`）→ `未探测到 Flutter 宿主元素`；`--allow-missing-host` 放行后仍是 `白屏：唯一颜色数 1 < 2`（真坏页在浏览器里就是纯白，故逃生门不会开成假绿）
- **未关的边界（据实披露）**：**刻意伪造**的产物（真 `index.html` + 真引导脚本 + 假的 `main.dart.js` + 手写一个 `<flt-glass-pane>` div）能通过四道信号 —— 宿主检查是 `querySelector`，主脚本检查只看 HTTP 200。威胁模型是"我们的构建坏了"，不是"有人伪造产物"；真要关就得上 `Network.getResponseBody` 比对字节/哈希（未来项）
- **反证记录（2026-09-26，正-反-正）**：抽掉 `platform_target.dart` 的 `!kIsWeb &&` 后 ① 守卫测试红（`kIsWeb 短路必须先于 Platform.*`）② 重建产物冒烟判「白屏：唯一颜色数 1 < 2」并复现 `main.dart.js` minified 堆栈；恢复后两者皆绿（复跑 ≈400 色 / 着墨比 ≈15.5%，唯一颜色数逐次略有浮动，别把某一跑的数字当常量写进文档）
- **别顺手改它**：web 上通知**不可用**是既有事实（`flutter_local_notifications` 无 web 实现，`_plugin.initialize()` 抛错被 `reminders_provider` 的 `.catchError((_) {})` 吞掉 → 静默不初始化）——这与"因 `Platform.*` 而抛"是两件事，已记 ROADMAP P3 #10
- **Date**: 2026-09-26

## CI/CD / 持续集成与发布

### shell 脚本的字面替换不要用 sed（2026-09-24）
- `\+` 在 BRE 里 **GNU sed 解释为「一个或多个」、BSD sed 解释为字面 `+`** → 同一句 `sed 's/0\.24\.0\+24/…/'` 在 macOS 生效、在 Linux **静默不替换**
- 字面替换一律用 `awk` 的 `index`/`substr`（见 `tool/check_version_consistency.sh` 的 `replace_literal`）；需要字面 `+` 时写 `[+]`
- **本机 macOS 绿 ≠ CI 绿**：shell 脚本改动必须用 Linux 容器验一遍 —— `docker run --rm -v "$PWD:/work:ro" -w /work ubuntu:24.04 bash -c './tool/<script>'`（CI 是 Ubuntu 24.04 + bash 5 + GNU sed + mawk）
- **Why**: 2026-09-24 版本守卫首跑 CI 红（run 35985658477），根因即此；由脚本自身 selftest 抓出，**未静默通过**
- **Date**: 2026-09-24

### web 产物必须有「非白屏」断言（构建成功 ≠ 页面能渲染）
- `ci.yml` **与 `release.yml`** 的 `build-web` job 在 `flutter build web --release` 之后必须跑 `dart run tool/web_smoke.dart --dir build/web --screenshot build/web-smoke.png`；ubuntu runner 自带 Chrome（需要 Chrome ≥112 的 `--headless=new`），脚本按 `CHROME_EXECUTABLE` → PATH（`google-chrome` 等）→ macOS 应用路径的顺序查找
- 默认只把「白屏」判红，页面 JS 报错只打印；要连未捕获异常一起卡门加 `--fail-on-errors`（默认不加以免 CI 抖动），判据阈值可调 `--min-colors` / `--min-ink`
- **Why**: v0.25.0 的 Web 产物白屏能一路发到用户手里，就是因为 CI 只验证了「构建成功」。同一教训在别的平台同样成立：release 构建产物必须有一条"打开来看一眼"的机械断言
- **Date**: 2026-09-26

### CI 必须构建 release 模式
- `ci.yml` 中所有平台的 `flutter build` 命令使用 `--release` 而非 `--debug`
- Web/macOS/Linux/Windows/Android 全部走 release 构建
- **Why**: `--debug` 不会触发 AOT 编译、tree-shaking、R8 混淆等 release-only 阶段， 只测 debug 就放行会导致发版时才暴露构建崩溃
- **验证方法**: CI 绿了等于 release 构建通过了
- **Date**: 2026-05-16

### Release 必须从 Draft 发布
- `release.yml` 使用 `draft: true`，tag 推了只创建草稿 release
- 人工验收产物后，去 GitHub 上手动点 "Publish release"
- **Why**: 防止 bug 通过未经验证的 release 直接暴露给用户；给"打磨"留一道质检关卡
- **例外**: 不影响已有 prerelease 标记（`isPrerelease` 仍然为 true，v0.x 全部是 prerelease）
- **Date**: 2026-05-16

## Android Build / Android 构建

### home_widget 必须 ≥0.9.2（钉住浮动 Android 依赖）
- home_widget 0.9.1 的 `android/build.gradle` 用 `glance-appwidget:1.+` / `work-runtime-ktx:2.+` / `kotlinx-coroutines-android:1.+` 动态坐标，构建日漂移：`glance 1.3.0-alpha02` 要求 compileSdk 37（本项目 AGP 8.11.1 上限 36）、`work-runtime` 新版 JVM-11 字节码与插件 `jvmTarget 1.8` 内联冲突
- 上游 0.9.2 修复（#418 pin deps）；当前 lock 为 **0.9.4**（`^0.9.2` 范围内），升级依赖时禁止回退到 0.9.1
- **Why**: 5 月能过的 APK 构建突然失败，根因是上游浮动坐标，不在本仓库代码
- **Date**: 2026-09-22

### 本地构建 Java：Flutter 必须指向 JDK 17，不能用 Android Studio JBR 25
- `flutter config --jdk-dir=/opt/homebrew/Cellar/openjdk@17/17.0.20.1/libexec/openjdk.jdk/Contents/Home`
- Flutter JDK 探测顺序是 Android Studio JBR → JAVA_HOME → PATH；本机 JBR 为 **25.0.3**，与 Gradle 8.14 不兼容（Gradle 8.14 支持 ≤24），设 `JAVA_HOME` 无效
- `android/gradle.properties` 中 `android.builtInKotlin=false` / `android.newDsl=false` 是 Flutter 3.47 migrator 自动写入，勿删
- **Why**: 不设 jdk-dir 每次本地 APK 构建都在第一步炸，报错指向 Gradle 而非真正原因
- **Date**: 2026-09-22

## Toolchain / 工具链

### 本地 Flutter 版本与 CI pin 不一致（2026-09-22）
- 本地 `flutter --version`（2026-09-22）：
  - **Flutter 3.47.3** • channel stable • https://github.com/flutter/flutter.git
  - Framework • revision e8113bf456 (2 weeks ago) • 2026-09-04 13:20:08 -0700
  - Engine • hash 0e228ec8c8d2abc9fcf1d053e8a40665bb859ec7 (revision 06a2e2a110) (19 days ago) • 2026-09-03 16:07:13.000Z
  - Tools • Dart 3.13.3 • DevTools 2.60.0
- 修复方式：brew cask 卡在 `3.41.7.upgrading`（实际内容为 3.47.3），`brew upgrade flutter --cleanup` 无效（无 `--cleanup` 选项），`brew reinstall --cask flutter` 下载 3.47.5 过慢（>1 小时）放弃；fallback 为 symlink：`/opt/homebrew/bin/{flutter,dart}` → `/opt/homebrew/Caskroom/flutter/3.41.7.upgrading/flutter/bin/{flutter,dart}`
- **CI 对照**：`ci.yml`/`release.yml` 在 macOS/Windows job 固定 `flutter-version: "3.41.7"`，其余 job 用 `channel: stable`（浮动最新）→ **本地 3.47.3 与 CI pin 3.41.7 不一致**，存在版本漂移风险；本任务不改 CI 文件
- **Why**: 记录实际可用工具链版本与 CI 差异，防止后续任务误以为本地=CI
- **Date**: 2026-09-22

## Sync / 同步

### 游标 = 服务器单调水位线，绝不用时间戳
- `GET /sync/pull` 与 push 响应里的 cursor 是 `records.seq` 的**单调不透明水位线**（整数），禁止改用客户端/服务器时间戳当游标；`PushResponse.cursor` = **已投递水位线**（piggyback 封顶时 = 最后一条已投递 seq，未封顶 = head，空 piggyback 保留请求 cursor 不回退）
- **Why**: 时钟漂移与同秒并发改动会让时间戳游标丢变更；水位线语义保证「≤ cursor 的变更已全部见过」，封顶 piggyback 不产生静默缺口（T3 C1 裁定）
- **Date**: 2026-09-23

### LWW 只按服务器到达序对 set 键字段合并
- 冲突解决 = **op set 过的字段**按服务器到达顺序取胜，未 set 的字段保留服务器现值；记录级 delete vs update 用 `server_ts` 比较，同秒用 opId 字典序破平；客户端**只发 dirty 字段**（`SyncSnapshot` + `dirtyFields` 对上次服务端真值求差，空 diff 视为收敛丢弃 op）
- **Why**: 全量 payload 推送会让每个键都被 "set"，字段级 LWW 退化为整条覆写——e2e 矩阵例 ④ 抓到的真实丢更新（并发不相交字段编辑被改回旧值）
- **Date**: 2026-09-23

### Push 逐 op 独立事务，部分失败绝不整批回滚
- 每个 op 单独事务：查 `sync_ops(op_id)` 幂等回放 → 校验 → LWW 写 `records` → `nextSeq` → 存 op 结果；非法 op 只标记自身 `rejected/…`，同批其余 op 照常应用，响应逐条返回 status
- **Why**: 整批回滚会让合法操作被非法邻居拖累，违背协议「逐条结果、绝不整批回滚」契约（SPEC 3.2 规则 2）
- **Date**: 2026-09-23

### Tombstone ≥45 天才 GC；SSE 只发 cursor 信号
- 软删写 tombstone，经 pull 广播，**保留 ≥45 天**后才可 GC；`GET /sync/stream` 的 SSE 帧**只含 `{"cursor":N}`**，不携带记录载荷，收到信号后走 pull 取数
- **Why**: 45 天覆盖长期离线设备的重连窗口，提前 GC 会让离线删除复活/丢失；SSE 无载荷使 pull 成为唯一数据通路，避免流上分叉出第二套应用语义（SPEC 3.2 规则 3/5）
- **Date**: 2026-09-23

### 服务端密码哈希：argon2id（argon2_web）
- 参数 **argon2id, v=19 (0x13), t=3, m=32768 KiB (32 MiB), p=1, 16 字节随机盐, 32 字节 key**；存储串为自描述格式 `argon2id$v=19$m=32768,t=3,p=1$<salt>$<key>`（b64url，非 PHC），verify 从串内读参数；比较用常量时间 XOR
- 选型前已跑 KAT：包自带测试 + pointycastle argon2i v1.0、官方 argon2i v1.3 向量、**RFC 9106 argon2id 全向量** 全部通过；PBKDF2-SHA256 100k 回退预案**未启用**
- **Why**: 纯 Dart（无 FFI，避开 Xcode/CI 原生编译风险）；KAT 先证伪再采用，防止小众包哈希错误静默损坏全部账号
- **Date**: 2026-09-23

### 服务端镜像 glibc 天花板 GLIBC_2.18（server AOT 非静态）
- `dart compile exe` 产物**不是**静态 ELF（构建期 ldd 实证动态链接 libc），符号天花板实测最高 **GLIBC_2.18**；运行时与构建同代（`debian:trixie-slim` ↔ `dart:stable`），Dockerfile 两行 `FROM` 必须保持同代（构建日志 `head /etc/os-release` 可查）
- `tool/check_glibc_version.sh` 面向 Flutter Linux bundle，**不管** server 产物；本地执行若无 readelf 会输出 `SKIP: readelf not found (install binutils)`
- **Why**: 运行镜像比构建镜像旧会启动即 `GLIBC_x.y not found`；记录天花板供换基座时对照
- **Date**: 2026-09-23

### 前台 15s 定时轮询兜底 + resumed 立即触发（ForegroundSyncPoller）
- 仅「前台 && 引擎运行」时 `Timer.periodic(15s)` → `requestRound`（每 tick 一次 push+pull HTTP，引擎 coalesce 控代价，计划内可接受）；`onResume` 立即触发一轮再启表，`onPause` 停表
- **Why**: 部分反代下 SSE 长连接静默滞留不 FIN（T4），监听器既不 error 也不重连、信号断流；前台靠定时拉取兜底，回前台立即一轮覆盖离线期变更（changelog/ROADMAP 的「回前台触发」即此）
- **Date**: 2026-09-23

### 后台同步只走系统调度（WorkManager / BGAppRefreshTask），不接推送（2026-12-09）
- Android 用 **WorkManager 周期任务**（15 分钟最小间隔，要求网络连接），iOS 用 **BGAppRefreshTask**；任务标识 `com.dayspark.app.backgroundSync` 必须在 Dart 常量、`Info.plist` 的 `BGTaskSchedulerPermittedIdentifiers` 与 `AppDelegate` 注册三处一致（守卫测试固定）。不接 FCM/APNs 或第三方推送，不能向用户承诺实时。
- 后台 isolate 直接构造 `BackgroundSyncRunner`，复用 `SyncEngine`（push/pull、游标、快照、LWW、能力回扫）、`AuthSyncApiClient`、`SecureSyncTokenStore`、deviceId 与附件补传；不经过 Riverpod/Widget 生命周期。门控顺序为「已配置服务器 → 已登录 → `feature_sync` 开启」，任一不满足都不得打开数据库或网络；登出/关闭同步由运行期协调器调用 `cancelByUniqueName`。
- 后台 isolate 的远端写入没有前台 `RecordBus` 消费者；提醒重排与小组件刷新依赖回到前台后的既有重算，不得声称后台已实时更新 UI 或通知。
- **Why**: iOS 不为普通 App 提供可靠的定时唤醒，Android Doze 也会推迟任务；系统调度是唯一不经过第三方的路径。把门控放在网络之前，避免未登录设备在后台空转或泄露服务器地址。
- **Date**: 2026-12-09

### 附件本体不在记录平面里：先写行，后写文件（2026-10-21）
- 附件**元数据**是同步记录（`RecordType.attachment`），**文件本体**走 `/attachments` 二进制通道，两者故意分开
- 写入顺序固定为 `AttachmentWriter.add` → 写本地文件 → `AttachmentWriter.update(filePath)` → 尽力上传。理由：`serverFileRef IS NULL` 是**可补偿**状态（下一轮 `uploadPending` 补传），而「有文件没行」是**不可见垃圾**（没行就没人知道它存在，也永远不会被清）
- 上传/删除 blob 都是尽力而为（失败只 `debugPrint`）：离线设备必须还能新建、删除附件；残留 blob 只占磁盘，不会复活数据（tombstone 已先行）
- **Web 没有持久文件系统**：`localFiles=false` 时不落盘，`loadBytes` 直接走服务端下载；因此 Web 上「打开附件」= 浏览器下载，不是本地打开
- **Date**: 2026-10-21

### 附件 blob 必须按用户 namespace 存放（2026-10-21）
- 路径固定为 `<ATTACHMENT_DIR>/<userId>/<serverFileRef>`；`serverFileRef` 仍是不含 userId 的 opaque token
- 下载/删除都只在 `context.userId` 自己的目录里解析 ref：**只校验「已登录」等于没有隔离**——拿到别人 ref 的账号会一路 404（下载）或无声无操作（删除），但绝不能碰到对方的文件
- 用户段与 ref 段共用同一条 `_plainSegment` 校验（拒绝分隔符、`.`/`..`、`%`、`\`）；userId 虽然来自签名 token，文件系统路径也不该依赖这一点
- **Date**: 2026-10-21

### 附件通道有独立体积上限（25MB），不要与 JSON 控制面对齐（2026-10-21）
- `readBodyBytes(request, maxBytes: maxAttachmentBytes)`（25MB）只用于 `/attachments` 上传；其余端点仍走 `maxRequestBodyBytes`（256KB）
- 反代（nginx `client_max_body_size`）若照抄 256KB 会把附件上传打成 413；部署文档 `docs/DEPLOY.md` 已把这两条分开写
- 服务端 blob 目录由 `ATTACHMENT_DIR` 指定（镜像内固定 `/data/attachments`），**必须在持久卷内**——放到容器临时层等于每次重建丢文件；只备份 `dayspark.db` 会恢复出「有行、没文件」的附件
- **Date**: 2026-10-21

### 载荷差分不能拆开发重复规则组（服务端整组校验）（2026-10-21）
- `sync_payload.dart` 的 `dirtyFields` 会把 `recurrenceSpec`/`recurrenceRevision`/`recurrenceLegacyState` 绑成一组：任一字段 dirty 就整组发送
- 原因在服务端：`record_writer.dart` 的 `_mergeTodoPayload` 在只收到组内部分字段时直接抛 `'recurrence updates must include the full group'`
- **Why**: 这条看起来像「legacy 兼容残留」，其实是**服务端契约**。删除它会让只改标题的重复待办推送失败；OE-012 清理时因此保留（见 `DECISIONS.md` 2026-10-21 Ruling B）
- **Date**: 2026-10-21

### 备份是 zip：entry 名必须由同一函数生成（2026-10-21）
- 包内固定 `db.json` + `attachments/<syncId|local<id>>_<sanitizedFileName>`；导出与恢复都调用 `BackupService.attachmentEntryName(...)`，**禁止两处各写一份拼法**——名字一旦漂移，恢复时「找不到文件」会被当成「备份里本来就没有」
- 缺 `db.json` 的包直接 `FormatException`，不做半恢复；恢复后若备份里的 `filePath` 在本机不存在则清空该字段，避免悬空路径让 UI 以为文件还在
- **Date**: 2026-10-21

### 分享附件用 `XFile.fromData`，Linux / 旧 Windows 会降级为提示（2026-10-21）
- `share_plus` 的 MethodChannel 实现会把无 path 的 `XFile` 写成临时文件并**保留 `XFile.name`**，所以 Android/iOS/macOS/Windows(≥RS5) 直接 `XFile.fromData(bytes, name:, mimeType:)` 即可，无需自己落临时文件
- Linux 的 `shareXFiles()` 与旧 Windows 会抛 `UnimplementedError`：UI 捕获后提示「附件已保存」。此时文件确实在应用文档目录的 `attachments/` 下（native 侧 `localFiles=true` 本来就落盘），只是没有系统分享面板可弹
- **Date**: 2026-10-21

## MCP / AI 接口

### MCP 协议壳不要换官方 SDK（2026-09-24 实测）
- `server/lib/src/mcp/endpoint.dart` 的手写壳是**有意选择**，不是待还的债：官方 `dart_mcp` 服务端 Streamable HTTP 未发版、只认 2026-07-28（该修订删了 initialize/session）、无 shelf 适配、无 OAuth 授权服务器
- 动传输层之前先读 DECISIONS [2026-09-24]「MCP 转正手写版」条（复核触发条件 + 换壳测试兜底边界都在那）
- **Why**: 避免后来者看到「手写 JSON-RPC」就想换 SDK，把已完成的 spike 重走一遍
- **Date**: 2026-09-24

### 业务错误必须以工具结果返回，绝不走 JSON-RPC error
- `tools/call` 的校验失败/未找到/无权限 → `{content:[{type:'text',text:{code,message,hint}}], isError:true}`；JSON-RPC error（−32601/−32700/−32600/−32002/−32601）**只**留给协议层（未知 method、解析失败、坏信封、未知资源 URI）
- **Why**: AI 客户端对 `isError` 工具结果会读内容并自行纠错重试，对 JSON-RPC error 则直接中止会话——业务失败走协议层会让 AI 拿不到 hint（SPEC 3.3 规则 4）
- **Date**: 2026-09-23

### 禁止任何永久删除工具（trash = 软删可恢复）
- 工具面只有 `trash_event`/`trash_task`（写 `deletedAt` 进回收站，`destructiveHint:true`）；**不存在** `delete_*`/`purge_*`/`empty_trash` 工具，永久删除与清空回收站只在 App UI
- **Why**: AI 幻觉点错不可撤销是信任一票否决项；软删与 App 回收站语义对齐，用户可全量恢复（SPEC 3.3 规则 5）
- **Date**: 2026-09-23

### Datetime：输出固定 ISO-8601 `…Z`，输入拒 naive、timezone 参数必须 IANA
- 所有工具输出的时间字段经 `isoZ` 规范化为定宽 UTC `Z` 串；输入（`from`/`to`/`due`/`until`…）必须带时区偏移，naive 串直接 `VALIDATION` 拒绝；`timezone` 参数只接受 IANA 名（`Asia/Shanghai`），不收 `UTC+8`/缩写
- **Why**: naive 串按服务器本地时区解析会在部署环境变化时静默漂移（T1 结转 M-2）；定宽 `Z` 串使字典序 = 时间序，窗口过滤 SQL/Dart 双路径一致
- **Date**: 2026-09-23

### RRULE 只收结构化对象，不收原始字符串
- `recurrence` 参数 = 结构化对象（`freq`/`until`/`count`/`interval`/`byday`…），经 `parseRruleStructured` 校验；裸 RRULE 文本串拒绝
- **Why**: 原始 RRULE 字符串方言多（分隔符、参数序），自由文本校验无法给出逐字段 hint；结构化对象可逐键验证并生成 AI 可执行的修正建议
- **Date**: 2026-09-23

### Scope 双门：`mcp:read`/`mcp:write` 同时管工具与资源
- scope 校验覆盖 `tools/call`（按注解 readOnly/destructive 映射）**和** `resources/list`/`resources/read`（read 资源也要 `mcp:read`）；缺 scope → 工具侧 `FORBIDDEN_SCOPE` 工具结果、资源侧 JSON-RPC −32000 `data.code`；缺 scope 声明的 token 一律 fail-closed
- **Why**: 只门工具不门资源 = 只读降权 token 仍可枚举数据快照；T2 缝起初只盖 tools/call，评审结转由 T3 补全 resources——两处必须同进同退
- **Date**: 2026-09-23

### 双轨认证永不交叉：CLI = `/auth/login` token，Agent/connector = OAuth token
- CLI/本地脚本只走 `POST /auth/login`（`track:"cli"`，全 scope，`/oauth/*` 刷新端点拒绝）；Agent/ChatGPT connector 只走 OAuth 2.1（`track:"oauth"`，同意的 scope 子集，**仅**有效于 `/mcp`，`requireAuth` 在 `/sync/*` 与 `/auth/me` 上 401 拒绝）
- **Why**: 无头/CLI 场景没有浏览器会话走不了同意页；反过来 OAuth token 若能打 `/sync/push`，`mcp:read` 同意就变成全量写凭证——同意页上的 scope 列表会成为谎言（T3 裁定）
- **Date**: 2026-09-23

### Open DCR 必须落在反代限流 + body 上限之后
- 规则：Open DCR must sit behind rate limiting (nginx `limit_req`) + body cap; in-app limiter = P4（模板见 `docs/DEPLOY.md` §3：`limit_req_zone … 5r/m` + `client_max_body_size 256k`，作用域 `/oauth/register`）
- **Why**: `/oauth/register` 匿名可达且每次注册跑 argon2（CPU 密集），应用层限流 P3 未做——没有反代闸门就是匿名算力放大入口；body cap 另挡内存
- **Date**: 2026-09-23

## Toolchain / 工具链 (continued)

### `flutter analyze` 在中文路径下必崩，用 `dart analyze` 替代（2026-09-27）
- 现象：仓库放在 `…/日历待办 app 项目/calendar_todo_app` 时，`flutter analyze` 在 analysis_server LSP 建连阶段 `FormatException: Unterminated string`（exit 255），堆栈止于 `LspByteStreamServerChannel._readMessage` 的 `jsonDecode`——workspace 路径含 CJK（`%E7%9B%AE` = "目"）进 capabilities JSON 即炸，与被分析文件内容无关；symlink 到 ASCII 路径无效（server 端 canonicalize 回真实路径）
- 对策：静态分析统一用 `dart analyze <files>`（同 server 不同传输，不崩，2026-09-27 实测改动文件 `No issues found`）；`flutter test` / `flutter build` 不受影响
- **Why**: 误会成"我的改动把分析搞挂了"会浪费一轮 RCA；这是工具链对非 ASCII 路径的硬伤，不是代码问题
- **Date**: 2026-09-27

## Localization / 本地化

### rrule_generator 的 RRuleTextDelegate 接不进 ARB 字典（2026-10-01）
- 现象：`RRuleTextDelegate` 暴露的是 `String get repeat` 这类裸 getter，没有 locale 参数也没有 key，无法把文案交给 l10n 字典
- 对策：`LocaleAwareRRuleTextDelegate` 内联中英两套，用 `_isChinese` 选取；**代价是加第三种语言必须改代码**
- **Why**: 这是第三方接口限制，不是本项目疏忽。若将来要支持第三语言，正确做法是 fork 该包或换用支持 locale 的 recurrence 文本库，而不是在实现里继续堆分支
- **Date**: 2026-10-01

### 通知文案排期时烘焙进 OS，切语言不会自动刷新（2026-10-01）
- 现象：用户切到英文后，切换之前已排期的提醒仍弹中文
- 根因：`ReminderReconciler._schedule` 以 `_applied`（上次交给 OS 的时刻）做短路——时刻没变就 early return，而 title/body 早已写死在已排期的通知里
- 对策：`ReminderReconciler.onLocaleChanged()` 清空 `_applied` 后重算，由 `reminderReconcilerProvider` 监听 `localeProvider` 触发
- **Why**: 通知属于「字典之外的出口」，任何 UI 层的 i18n 检查都看不见它；出口清单见 `docs/l10n-outlets.md`
- **Date**: 2026-10-01

### CorrectChineseTextDelegate 曾是纯中文死代码（2026-10-01）
- 现象：`lib/core/l10n/rrule_text_delegate.dart` 是纯中文 delegate，且无任何引用，被 `LocaleAwareRRuleTextDelegate` 完全取代
- 对策：删除；由 `test/architecture/no_raw_text_guard_test.dart` 保证同类不再回流
- **Why**: 死代码留在仓库里会被后来者当成「现成的中文方案」再次接上，等于把 i18n 缺口重新打开
- **Date**: 2026-10-01

### 月视图在月初会显示上一个月（2026-10-01 定位；**已拍板：接受现状**）
- 现象：今天 = 10-01，点"月"后月视图渲染的是 **9 月**（实测文本序列 `31, 1..30, 1..4` + 白露/秋分）。`test/ui/widgets/calendar/marked_month_day_header_test.dart` 的 `month view grid shows current-month solar terms` 因此变红，**在 HEAD(v0.26.0) 上就红，且是日期相关——每月约有 4 天会红**
- 根因链：① `_anchorDate` 初值是"今天"(10-01)；② 首屏周视图上报 `visibleDateTimeRange.start` = 本周周一 = **09-28**；③ `_anchorFromRange`（week 分支）= `range.start` → anchor 被改成 09-28；④ 切月视图时 `singleMonth(initialDateTime: _anchorDate=09-28)` → 渲染 9 月。测试的期望值却按 `DateTime.now().month`(10) 算，故对不上
- **已做（2026-10-01）**：测试改为按 anchor 规则（本周周一的月份）算期望值，不再假设"今天所在月"，**未改变任何产品行为**。这样它不再每月假红，也就不会掩盖真实回归
- **✅ 已拍板（2026-10-01）**：**接受现状**。锚点跟随"当前可见周的第一天"是设计意图——用户切换视图时保持的是**所在周**，不是"今天所在月"。所以月初头几天看到上个月是正确行为，不是 bug
- **因此的连带约定**：`_anchorFromRange` 的 month/week 分支语义（week=range.start）不得为了"看起来更符合直觉"而单独改动；要改就得连同本测试一起改，并在此处更新裁定
- **为什么记在这里**：它同时是"日期相关测试"的典型坑——**测试用了真实时钟又假设时钟落在某个区间**，会在特定日期假红并掩盖真实回归
- **Date**: 2026-10-01

### 源码扫描守卫必须扫「git 跟踪的文件」，不能扫文件系统（2026-10-01，同日犯了两次）
- 现象：`no_raw_text_guard_test.dart` 本地全绿，**CI 红**——报 `白名单无死豁免: ['lib/oss_licenses.dart']`
- 根因：`lib/oss_licenses.dart` 是 `.gitignore` 的**生成文件**（`dart run flutter_oss_licenses:generate`），CI 的干净检出里根本不存在。守卫用 `Directory('lib').listSync()` 扫文件系统 → 本地看得见它、CI 看不见 → 白名单条目在 CI 侧被判成"死豁免"
- **同一个陷阱在本次会话里出现了两次**：`tool/scan_hardcoded_paths.py` 原实现用 `os.walk`，把 `ios/Pods` 里 sqlite 源码的 `/home/fred/data.db` 示例判为违规。两处的正解相同：**用 `git ls-files` 取扫描面**
- **Why**: 「这个项目自己写的文件」这个集合，git 的答案才是权威。文件系统里混着构建产物、依赖源码、本机临时件——它们的生命周期与仓库不同，**判据建立在它们之上必然出现"本地绿 CI 红"或反之**
- **推论**：任何"扫描源码文本"的守卫（规范即测试三件套）都适用本条；同时这也说明**变异/边界验证必须在干净检出上进行**，本地绿不构成证据
- **Date**: 2026-10-01

## Server / 服务端

### 服务端 schema 迁移此前完全没有测试覆盖（2026-10-01 补齐）
- 现象：`server/lib/src/db.dart` 从 v2 起就有 `onUpgrade` 分支，但 `server/test/` 下**没有任何迁移测试**——客户端 `test/data/local/database/migration/migration_test.dart` 早就有了
- **Why 这条特别要紧**：服务端跑在用户自己的 NAS 上，那个 SQLite 文件里是他们全部的日程与待办，**没有备份可回**。迁移写错不是"功能不好用"，是数据没了
- 对策：新增 `server/test/migration_test.dart`，用**裸 `sqlite3`** 把库倒回旧形状（删列 + `PRAGMA user_version` 回拨）再用当前代码打开，走真实升级路径
- **做法上的讲究**：降级那一步刻意不借 drift 内部 API——借了就等于**用被测对象去搭被测环境**，测出来的是自证
- **Date**: 2026-10-01

## Contracts / 契约

### 契约解析函数遇到缺失字段会抛 `_TypeError` 而不是 `FormatException`（2026-10-01）
- 现象：`DeviceDto.fromJson({'lastSeen': ...})`（缺 `deviceId`）抛 `_TypeError: type 'Null' is not a subtype of type 'Object'`，而不是该包承诺的 `FormatException`
- 根因：`_parseUtcDateTime(Object value, String field)` 的参数是**非空** `Object`，把 `json['lastSeen']`（可能为 null）直接传进去，在调用边界就炸了，`is! String` 那道判断根本没机会跑
- 对策：先过 `_requireField<T>` 再进解析函数。`record_dto.dart` / `sync_api.dart` 里是同样写法但目前调用方都先 `_requireField` 过，所以没暴露——**新增字段时容易踩**
- **Why**: 调用方按契约写 `try { ... } on FormatException` 会把 `_TypeError` 漏出去，变成"未捕获异常"而不是"这条数据格式不对"
- **Date**: 2026-10-01

## Operations & Tooling / 运维与环境

### 调查沟通直接报告事实、行动与结果
- 禁止使用“没有证据表明”“不能证明”等用于辩解或预防质疑的否定性防御表述；待查事项写成具体检查并继续执行。
- **Why**: 用户要求把沟通和精力集中在实际排查、解决问题与可用结果。
- **Date**: 2026-11-10

### 严禁未经授权擅自启动外部系统应用或代理（如 Clash/Surge）
- **现象**：当命令行网络调用（如 `gh api`）遇到 GitHub API 偶发超时或 EOF 时，AI 擅自执行 `open -a "Clash Verge"` 尝试绕过网络问题。
- **对策**：严禁自行启动宿主机非任务范围的外部 GUI 软件、代理服务或常驻进程；若出现外部网络阻断，应向用户报告真实网络状态或在受控命令内重试，不得擅自修改机器运行环境。
- **Why**: 擅自启动外部代理应用破坏了机器基准环境的一致性，违背了部署 Worker 的最小权限与非破坏性原则。
- **Date**: 2026-10-16

### 已授权整段实施不得在无阻塞时提前收尾
- 用户授权完整实施及交付后，应持续执行到请求的验收和 PR 完成；不能以仅核对仓库或尚未实施作为停工理由。
- **Why**: D Final 实施首轮在未发现外部阻塞时提前返回，未完成用户授权目标。
- **Date**: 2026-10-23

### `testWidgets` 里跑真实磁盘 IO 会永久挂起（2026-10-25）
- 现象：一个 widget 测试给表单塞了两个草稿附件、把第二次行写入改成抛错，然后点 Save——测试挂在 10 分钟超时上，表单的 catch 从未执行（没有 "save error" 日志），事务之后的第一次 `db.select` 也再没返回
- 根因：`testWidgets` 的函数体跑在 fake-async zone 里。`AttachmentFileStore.write/delete` 走的是真实 `dart:io`，它的完成依赖真实事件循环，而 fake clock 不会去推它——于是 `await files.write(...)` 永远不完成，`db.transaction` 的身体永远不结束，看起来就像"保存卡住了"而不是"文件写入卡住了"
- 对策：widget 测试要注入**内存**文件存储。`AttachmentFileStore` 的 `write`/`delete` 是可覆写的实例方法，子类化后用 Map 存字节即可（见 `test/ui/pages/form_save_atomicity_test.dart` 的 `_MemoryFileStore`）。顺带一个好处：把 `written`（永不清理）和 `live`（随 delete 清理）分成两个集合，测试就能区分"从没写进去过"和"写进去又清掉了"，不会变成空转断言
- **Why**: 挂起没有任何错误信息，只有 10 分钟后的 TimeoutException，根因离现场隔了两层 await；不知道这条的人会先去怀疑事务或 Riverpod
- **Date**: 2026-10-25

## Android 签名 / Android signing

### `com.dayspark.app` 的 release 只认一把证书（2026-11-14）
- **规则**：正式 APK 必须由生产 keystore 在 Gradle 构建阶段签名；证书 SHA-256 钉在 `android/expected-signer.sha256`，`tool/check_apk_signer.sh` 比对身份，`ci.yml`（main push）与 `release.yml` 都在构建后执行它
- **fail-closed**：`android/app/build.gradle.kts` 在请求 `assembleRelease` / `bundleRelease` / `packageRelease` 而 `android/app/key.properties` 缺失时直接抛 `GradleException`，不再产出 unsigned release
- **禁止事后补签**：不得用 `apksigner` 给已生成的 release APK 补签名（尤其是 debug.keystore）。`apksigner verify` 只证明「签名有效」，debug key 同样有效；身份不对的包在已装正式版的设备上必然 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`，卸载重装会清空本地数据库
- **密钥不进 Git**：`.gitignore` 忽略 `/android/app/key.properties`、`/android/app/*.jks`、`/android/app/*.keystore`；CI 从 Secrets 注入（`ANDROID_KEYSTORE` / `ANDROID_KEYSTORE_PASSWORD` / `ANDROID_KEY_ALIAS`）
- **本地出正式包的前提**：本机必须有与 CI 同一把 keystore 的 `android/app/key.properties`。要它缺失时 agent 的正确动作是**停下并报告缺正式签名**，不是自己找一把 key 签上去
- **Why**: 2026-11-14 出现过 unsigned release 被当成成品发出，补签 debug key 后又在真机签名冲突的连锁事故；根因是「缺 key 也照常出包」这条静默路径
- **Date**: 2026-11-14

## Widgets / 小组件

### RemoteViews 只接受标注 `@RemoteView` 的类（2026-11-07）
- 现象：Realme UI 添加旧小组件后显示“载入窗口小组件时出现问题”，桌面只留一块错误占位
- 根因：旧布局 `calendar_todo_widget.xml` 用裸 `<View>` 画分隔线。`RemoteViews` 的 inflater 会按
  `clazz.isAnnotationPresent(RemoteViews.RemoteView.class)` 过滤，裸 `View` 不在白名单，inflate 直接抛异常；
  `CheckBox` 也只有 API 31+ 可用
- 对策：布局只用 `LinearLayout` / `FrameLayout` / `ImageView` / `TextView`；分隔线用高度 1dp 的
  `FrameLayout`，勾选用 `ImageView` + selector；每个 provider 的 `render` 捕获异常并回退到
  “打开 DaySpark” 卡片，避免 launcher 错误占位
- **Why**: 这类错误在 Flutter 侧完全不可见，`flutter analyze` / 单测都不会报，只有 launcher inflate 时才炸
- **Date**: 2026-11-07

### 多模型并发：OpenCode 上游（2026-11-11）
- NAS OpenCode 与本机 OpenCode 使用同一上游；禁止按两个独立吞吐或计费池安排任务。
- **Why**: 用户明确指出二者是同一个东西；不同入口名称不能证明上游独立。
- **Date**: 2026-11-11

### 多模型并发：模型选择（2026-11-11）
- 不使用 StepFun；优先用户指定的 Command Code、OpenCode Go 和可用的免费 DeepSeek Flash。
- **Why**: 用户明确反馈 StepFun 的 token 速度过慢并要求停止使用。
- **Date**: 2026-11-11

### Magpie 路由设计（2026-11-11）
- 整理本机和 NAS 路由时先明确上游归属、NAS 离线回退与独立并发，不以隐藏别名代替整体设计；委派任务只包含必要步骤。
- **Why**: 用户指出此前未设计 NAS 离线场景，任务提示词过长且执行缓慢。
- **Date**: 2026-11-11

### Widget deep link 的冷启动路径只剩 path+query（2026-11-07）
- 现象：`dayspark://open/todo?id=1` 冷启动会落到首页或错误页
- 根因：Flutter Android embedding 的 `getInitialRoute()` 对 `ACTION_VIEW` 只返回 `path + query`，
  scheme/host 被丢掉；iOS 自定义 scheme 也不会自动进 go_router
- 对策：`widgetDeepLinkLocation` 同时接受完整 scheme URI 与 path-only 形式（仅单段 widget 路径，
  避免劫持 `/todo/new`、`/event/detail` 等真实路由）；iOS `SceneDelegate` 把 URL 转进
  `flutter/navigation` 的 `pushRouteInformation`；Android quick-add 改用带路径的 `dayspark://open/new-todo`
- **Date**: 2026-11-07

## CI / 工具链

### CI 工具链钉版本，不跟 runner 镜像漂移（2026-11-13）
- `ci.yml` / `release.yml` 的 flutter-action 一律 `flutter-version: "3.47.3"`（禁止 `channel: "stable"`）；`build-android` 加 `actions/setup-java@v4` + temurin 17
- **Why**: 2026-11-12 runner 侧静默变了两个值，代码一字未改而所有 PR 全红：stable 浮动到 Flutter 3.50.0，`package:flutter/material.dart` 被标 deprecated，`flutter analyze` 在 info 级 `deprecated_member_use` 上失败；`ubuntu-latest` 默认 JDK 变成 25.0.5，Gradle 8.14 拒绝，`build-android` 21 秒失败。根因在 runner，改业务代码解决不了
- 升级 Flutter / Gradle / JDK 是显式改动：`pubspec` 环境、`gradle/wrapper`、两个 workflow 一起改，先普通 push 验证再打 tag
- **Date**: 2026-11-13

## 规范治理

- 不得把旧规格整体降级而未先提取仍有效的数据与集成契约。先核对现行规格、源码及共享协议，再为有效规则指定唯一权威来源。
  - **Why**：基线重建时旧 SPEC 同时包含过时视觉和仍承重的同步、数据安全等契约，整体降级会使后续开发遗漏约束。
  - **Date**：2026-12-05
