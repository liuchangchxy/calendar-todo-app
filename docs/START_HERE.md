# START HERE — DaySpark 接续工作唯一入口

> **给 AI 的指令**：当用户说"看看从哪里开始 / 继续项目"时，先读完本文档，再按「优先队列」行动。本文档是**未做事项的唯一清单索引**；状态类信息一律引用专业文档，不在此重复（防漂移）。

**最后更新：2026-11-14 · 当前版本以 `pubspec.yaml` 为准（全景见 `docs/ROADMAP.md`，发布记录见 https://github.com/liuchangchxy/dayspark/releases ）**

---

## 1. 我们在哪（一句话）

四阶段主计划全部完成；**行动闭环（Action Loop）Phase 1–3 已交付进入主干，Phase 4（小组件 Action 投影与命令闭环，PR #10）implementation complete in PR #10, pending independent review and merge**。全套测试全绿。每任务经独立审查+终审，过程裁定见各 DECISIONS 条目与规范文档。

## 2. 下一步优先队列（按序）

| # | 事项 | 一句话说明 | 详情来源 |
|---|------|-----------|---------|
| **0** | ~~**⚠️ P1：Web 端白屏 — v0.25.0 已发布产物在浏览器里不可用**~~ ✅ 2026-09-26 | 交付：`lib/core/utils/platform_target.dart` 成为 `Platform.*` 全仓唯一读点（`alarm_service.dart` 5 处 + `notification_service.dart` 3 处收敛，设置页补 `!kIsWeb` 守卫）；静态守卫 `test/architecture/web_platform_guard_test.dart`；CI 冒烟断言 `tool/web_smoke.dart`（零依赖 headless 截图，纯白即红，`ci.yml` 与 `release.yml` 的 `build-web` 都挂）。反证已跑通（抽掉守卫 → 守卫红 + 产物冒烟判白屏，复现 `main.dart.js` minified 堆栈）；本地实测约 400 色 / 着墨比约 15.5%（多次复跑 402–405 色，唯一颜色数有浮动；实测截图见项目根 `web-shots-2026-09-26/` desktop/mobile）。已随 **v0.25.1** 发布（tag 已打、远端已同步） | 已实现 / DECISIONS 事故条目 + ROADMAP v0.25.1 |
| 1 | ~~**债务2：统一事件缝**~~ ✅ 2026-09-24 | 派生态失效已收敛为 post-commit 领域事件（`record-applied`/`record-removed`）：三条临时通道 → 一条缝；远端改期重挂本机提醒（关 P2.5#1）、远端删除撤销已排队通知（幽灵响铃）、事件回收站恢复重挂；守卫 + 棘轮基线（已收敛为空）落地。文档与版本 0.25.0+25 已同步 | 已实现 / `docs/ROADMAP.md` v0.25.0 + `docs/CONSTRAINTS.md` 架构章节 |
| 2b | ~~**视觉重设计（taste + impeccable）**~~ ✅ 2026-09-30 | 方向：从 Linear 式冷淡高密度转向 **Apple 日历式温和清晰**。交付：`DESIGN.md` 重写（iOS 系统色板 / 6 级字阶含 1.7 倍层次硬规矩 / 圆角 8-10-12-16 / 分层阴影 / 锁死的 5 套预设主题色）+ 全项目 token 清剿（36 处硬编码字号、10 处隐形输入框边框、越界圆角）+ 设置页分组卡片 + **四个空状态差异化**（`DESIGN.md` 09-27 立规矩、代码未落地 = 假完成，本次补齐）+ 拖拽闪屏与深色对比度修复。随 **v0.26.0** 发布。遗留 5 项见 ROADMAP Pending #12 | 已实现 / `DESIGN.md` + `docs/changelog.md` v0.26.0 |
| 2 | ~~**前端设计走查**~~ ✅ 2026-09-27 | 交付：DESIGN.md 三条新规（页面布局/Kalender 接管/自定义主题色）+ `AppSpacing` 全量收敛 + 输入框 filled/surface、按钮圆角 6/12、seed 只换 accent 系 + 日历接线（24h 时间轴/App 语言星期/now-indicator=error/网格线收淡）+ 表单设置页 640 居中卡片化。实测截图见项目根 `web-shots-2026-09-27*/`。kalender 换装见 §3C2 | 已实现 / DESIGN.md + §5 |
| 3 | ~~**MCP 换官方 SDK**~~ ✅ 2026-09-24 | spike 实测**不能承载** → 手写版转正。0.5.2 服务端 Streamable HTTP 未发版；main 只认 2026-07-28（该修订已删 initialize/session）；无 shelf 适配；无 OAuth AS。测试兜底精确边界：壳测试 16 例随壳重写 / 行为守卫 = 工具 47 + CLI 13 + e2e 5 / OAuth 54 应原地绿 | DECISIONS [2026-09-24] MCP 转正手写版 |
| 4 | ~~**CI 防漂移 grep**~~ ✅ 2026-09-24 | 版本号散布四处靠人同步 → 已落 `tool/check_version_consistency.sh`：ci.yml `test` 首步（含 `--selftest`）+ release.yml `version-gate`（tag 必须 = `v<pubspec semver>`）。README 徽章已改 shields.io 动态徽章（读 GitHub Releases，无手同步点），本文件也不再复制当前版本 | 已实现 / `tool/check_version_consistency.sh` |
| 5 | **债务1：载荷 schema 版本化** | 同一实体三份表示（Drift/payload/contracts）；payload 加 schemaVersion + 字段清单进 contracts | §4 |
| 6 | **债务4：应用内限流** | DCR/登录限流目前只靠 DEPLOY.md 的 nginx，裸部署裸奔；加令牌桶中间件 | §4 |
| 7 | **P5 主菜：后台同步 + 设备注册** | 同步目前前台协作式（App 关闭收不到远端变更）；devices 表/deviceId 半出生从未写入 | §4 + ROADMAP |
| 8 | 用户决策项：TestFlight time-sensitive keep/remove（上架前）；~~v下一版 release notes 补 iOS15/macOS12 地板抬升~~ ✅ 2026-09-25（v0.25.0 release notes 已写明「最低系统要求 iOS 17+ / macOS 12+」） | 见 ROADMAP P4 follow-ups + docs/qa/p4-manual-qa.md | ROADMAP/QA |
| 9 | **云盘同步 P6（六 Provider + WebDAV + 自托管 Server）** | **阻塞，非代码可解**：除 WebDAV 外每个 Provider 都需先注册应用拿 client ID（夸克无官方第三方文件 API → 判定不可用；百度需实名+审核；115 各约 7 工作日；Google/OneDrive/Dropbox 需 client ID，且「普通用户不得填 Client ID」要求内置）；两真机+真实账号 E2E 亦无法在本环境完成。可先做的不依赖账号部分见条目标注 | `docs/cloud-sync-providers.md` + ROADMAP Phase P6 |

## 3. 完整"说了但没做"清单（散落在会话、未进任何任务的全部条目）

**A. 架构债务（2026-09-24 架构评审产出，仅存在于会话）**
- ~~D2 统一事件缝（=队列1，最高 ROI）~~ ✅ 2026-09-24 完成（实施计划 `docs/superpowers/plans/2026-09-24-d2-event-seam.md`，T1–T4 全交付 + 2026-09-25 收尾小改动「事件软删保留提醒行」按用户裁定实施），遗留登记见 ROADMAP Pending Items P3（`triggerTime` 派生态存表 / ICS 接 outbox / CLI 跨进程写）
- D1 payload schemaVersion + contracts 字段清单（=队列5）
- D3 后台同步重建 + device 注册补全（=队列7）
- D4 应用内令牌桶限流（=队列6）
- D5 时间三约定（UTC串/墙钟/本地tz）类型化收敛到单一 TimeCodec（靠 CONSTRAINTS 文档约束着，未类型强制）

**B. 用户直接指令（已执行）**
- ~~MCP → 官方 SDK 迁移（=队列3）~~ ✅ 2026-09-24 spike 实测不能承载，已按预案写 DECISIONS 转正手写版（含复核触发条件）

**C. 前端设计（=队列2）** ✅ 2026-09-27 走查完成（流程见 §5）

**C2. 新发现缺陷（2026-09-26 会话发现）**
- ~~**Web 白屏 P1**（=队列第 0 项）~~ ✅ 2026-09-26 修复并随 v0.25.1 交付（唯一读点 + 静态守卫 + CI 冒烟断言）
- **kalender 外观可换、引擎归库**（2026-09-27 走查结论）✅ 换装完成：定位/拖拽/虚拟滚动引擎是库的，但每个零件（dayHeader/timeline/hourLines/事件块/月网格）都有 builder 钩子可整体替换；已换：自画表头（大数字+星期+today accent pill）/自画整点网格线/标尺整点标签+次级色+防切边/空态一句提示。新文件 `calendar_day_header.dart` + `calendar_hour_lines.dart` + 测试 `calendar_parts_test.dart`，DESIGN 接管条款已补，截图见项目根 `web-shots-2026-09-27-c/`。fork/换库不到万不得已不碰
- **Web 端 ICS 导出不可用**（同批勘察发现，**未修**，P2/P3 级）：`ics_service.saveIcsToFile` 走 `getApplicationDocumentsDirectory()`（path_provider 无 web 实现）→ 抛异常被 try/catch 兜住弹「导出失败」，用户实际拿不到导出。**不属白屏同类**（不阻断启动），故未纳入 v0.25.1；导入侧已有 `kIsWeb` 分支，正常

**G. 以 vibe-coding-starter 为蓝本吸收（2026-10-01 会话）**

已完成（详见 `DECISIONS.md` 同日 ADR）：
- ~~i18n 三道门禁~~ ✅ 键对齐守卫 + 裸文案守卫（`test/architecture/`，均带违规/合规自证）+ 出口清单 `docs/l10n-outlets.md`
- ~~通知切语言不刷新~~ ✅ `ReminderReconciler.onLocaleChanged()` + `force` 旁路（真 bug，非改进）
- ~~门禁总账~~ ✅ `docs/GATES.md`：19 条门禁，**其中 12 条"红过没"标为未记录**
- ~~`docs/process/` 补课~~ ✅ 四件更新到 `0cae2f4` + 新增第五件 `LOCALIZATION.md`
- ~~pre-commit 扩门~~ ✅ analyze + 防篡改 + 硬编码路径；`check_whitespace.py` 进 CI
- ~~`docs/qa/TEST_EVIDENCE_TEMPLATE.md`~~ ✅ 已建

**H. P5 后台同步 + 设备注册（2026-10-01 起）**

方案文件：`docs/superpowers/plans/2026-10-01-p5-background-sync.md`

- ~~**P5-a 设备注册**~~ ✅ 2026-10-01 交付：
  - 服务端 `POST /devices/register`（幂等 upsert，跨账号 deviceId 冲突 → 409）+ `GET /devices`
  - `SyncOps` 加 `deviceId` 列（**schemaVersion 3 → 4 + 迁移**），`x-device-id` 头优先、body 回退
  - 客户端 `x-device-id` 真的发出去了；登录后与每次冷启动各上报一次（**升级前已登录的设备也会被补登记**）
  - 设置页「已连接设备」：名称 + 最后活跃
  - **顺带补了服务端从没有过的迁移测试**（客户端早就有）——它跑在用户 NAS 上，那个库是全部数据
- **P5-b仍未做**，已定方向：**C（后台拉取）+ D（回前台补同步）为主，A（FCM/APNs）做可选开关默认关**
  - A 一旦启用，元数据（何时、哪台设备有变更）会经过 Google/Apple —— 开关文案必须先与用户确认
  - C 是"尽力而为"：iOS 配额可能数小时一次，**不能向用户承诺"实时"**

**尚未做（下一批候选）**：
- ~~**`docs/GATES.md` 的变异实证**~~ ✅ 2026-10-01：补齐 8 条；剩 glibc 一条查出"环境缺失即静默放行"，已登记待修
- ~~**AI 输出语言约束是启发式**~~ ✅ 2026-10-01：两处 prompt 抽成纯函数并显式透传语言（对话用硬约束、解析器额外要求不翻译用户的 summary），由 `ai_provider_test.dart` 断言；`resolveAppLocale` 收敛进 `locale_provider.dart` 供通知与 AI 共用
- **原生通知渠道名/动作按钮不随 App 内语言切换**（出口清单 #4）；Android 渠道创建后不可改名，改语言需新建渠道 id
- **伪语言冒烟**：出口清单要求"新增出口必须被冒烟覆盖"，但目前**没有伪语言机制**，出口 2/3 只靠单测覆盖，未做过整机冒烟
- `tool/checkpoint.py` 微快照已复制进 `tool/`，但**尚未在流程里用起来**（AGENTS 引擎 1.4 未接）
- `tool/scan_hardcoded_paths.py` 改成 `git ls-files` 的修正**尚未回流到 starter**（上游有同样问题）
- ~~[待拍板] 月视图月初显示上个月~~ ✅ 2026-10-01 **已拍板：接受现状**（锚点跟随当前可见周第一天，是设计意图）。测试已按此规则修，CI 转绿。见 `docs/CONSTRAINTS.md` 同日条目

**D. 终审 triage 出的 (b) 类小项（部分只在会话）**
- quick-add PendingIntent 加 `setPackage(context.packageName)`（防 scheme 抢注）
- iOS widget 扩展 IPHONEOS_DEPLOYMENT_TARGET 26.4 → 15/17（否则老 iOS 无小组件）
- AppIntent/gallery 硬编码英文 l10n（widget 运行时文案已预本地化，仅 gallery 元数据）
- Apple 端无 legacy 三键回退（升级窗口期的优雅度）
- 月视图空白槽补 Semantics(button)（日/周已有）
- 六件事 FutureProvider 冷启动 1 帧闪烁；拖拽测试 600ms 防抖；DateStrip 360dp 真机检查（docs/qa/p4-manual-qa.md §二）
- ROADMAP "Current Features" 区块未随 P4 刷新（i18n 计数已改264）
- P2 期 two_device_sync_test 观察到过 1 秒边界 flake ×1（未复现）

**E. 已在档、只需知其位置的（不在本文重复）**
- P2.5 同步遗留5条（远程改期重挂提醒为第1条）→ `docs/ROADMAP.md` Phase P2.5 表
- lunar 2026+ 法定数据、Windows 通知 stub 上游复查 → ROADMAP P4 follow-ups
- P1–P3 各终审 deferred (b)/(c) → 各阶段会话已交付，凡承重者均已入 ROADMAP/CONSTRAINTS

**F. 过程记录（豁免类，防止下次被当成"没做的流程"）**
- 人工 QA 豁免：P2（2026-09-23）、P4（2026-09-24 用户明示"不想做任何人工事"）、**D2 债务2（2026-09-25 用户裁定记账豁免，3 项抽查未执行，清单留存 `docs/qa/d2-manual-qa.md`）**；P3 四客户端走查未做。清单留存 `docs/qa/p{2,3,4}-*.md` 供有需要时补
- 发布自动化链已跑通一次：push→CI 8格→tag→五平台产物冒烟→publish（含 secret 二进制雷修复）

## 4. 架构债务详情

见会话归档要点：诊断依据=架构评审七步法对照；每笔债务有处方与工作量估计（D2≈半天，D5≈轻，D3≈数天）。若需完整论证，让 AI 重读 `docs/DECISIONS.md` + `docs/CONSTRAINTS.md` 即可重建上下文（评审原文明细未入库，此为索引）。

## 5. 前端设计走查流程（固定套路，勿改成"直接改好看"）

1. 主输入 = `docs/design-token-gap.md`（DESIGN.md vs 代码的逐条差距表）；可选补充：用户觉得丑的 3–5 张截图
2. AI 按五维度逐条产出“具体哪、为什么、怎么改”：**间距节奏(4/8倍数)/字阶(固定层级)/视觉层级(重点是否跳出来)/主题一致性(kalender 未驯化处)/状态设计(空/加载/错误)**
3. 清单 → 用户只做 改/不改 选择题
4. AI 批量执行 + 测试收口
- 设计语言权威：`DESIGN.md` UI 令牌（CLAUDE.md UI 原则为行为补充）

## 6. 关键文档地图（状态类信息永远看这里，别信本文复述）

| 要查什么 | 去哪 |
|---------|------|
| **前端设计诊断工具** | **`Impeccable` 已装**在 `.claude/skills/impeccable/`（**已 gitignore，不入公开仓库**；重装：`npx impeccable install --providers=claude --scope=project --no-hooks`）。诊断流程见其 `reference/critique.md`（A/B 两个隔离子代理）；**严禁运行 `/document`**——它会覆盖 `DESIGN.md`，那是本项目的设计令牌 SSOT。**已备好 5 张真实渲染截图**（`/`·`/settings`·`/trash`·`/search`·`/todo/new`）+ 零依赖 CDP 截图器 ；**该工作区目录已被清理**——其中的「零依赖 CDP 截图器 + 白屏判据」已在队列第 0 项任务里重写并提升为 `tool/web_smoke.dart`（`ci.yml` 的 `build-web` job 调用，纯白即红）|
| 冻结需求8条 / 规则契约 / 架构实例(§2) | `SPEC.md`（**状态一律看 ROADMAP**） |
| 版本 / 工作流红线 / 架构分层 / 文档地图 | `CLAUDE.md` |
| 流程五件：执行工序·Rulings / 审查六配方 / 测试DoD / 架构七步 / 本地化三层强制 | `docs/process/{EXECUTION,REVIEWING,TESTING,ARCHITECTURE,LOCALIZATION}.md`（vendored 自 vibe-coding-starter@0cae2f4，定制规则见 CLAUDE 工作流开头） |
| **门禁总账**：每条门禁守什么、挂在哪、红过没 | `docs/GATES.md` |
| **用户可见文案出口清单** | `docs/l10n-outlets.md` |
| 踩坑防回归（签名、同步、小组件、时区…） | `docs/CONSTRAINTS.md` |
| 为什么这样决定 | `DECISIONS.md` |
| 进度全景 / P2.5 / follow-ups（**状态唯一源**） | `docs/ROADMAP.md` |
| 用户可见变更史 | `docs/changelog.md` |
| 设计令牌（颜色/字阶/间距/圆角） | `DESIGN.md`；**规范 vs 代码差距表** `docs/design-token-gap.md`（设计走查任务的输入） |
| 各Phase实施计划（含主计划） | `docs/superpowers/plans/` |
| 手工验收清单 | `docs/qa/` |
| AI 跨工具入口（Codex 等） | `AGENTS.md` |
| 由 GitHub Issue 驱动的自动开发工厂 | `docs/factory/README.md` + `tool/agent_factory/` |
| 归档（CalDAV 旧文档、旧外部评审） | `docs/archive/` |

## 7. 开工方式

用户说"继续/看从哪开始"→ 按 §2 队列**序号最小的未完成项**行动（当前是第 **5** 项债务1 载荷 schema 版本化；下表编号为保持交叉引用而原样保留）；改动前照 `CLAUDE.md` 完整工作流（SDD：计划→子代理实现→独立审查→终审→Rulings 披露）；功能代码用户确认后才 push/tag，需在线审阅的交付文档完成即推当前分支。**未在本文档与 ROADMAP 出现的"会话中提到但未做"的事项 = 不存在，以本清单为准。**
