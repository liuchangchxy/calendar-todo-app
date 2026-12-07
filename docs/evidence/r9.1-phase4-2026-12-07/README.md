# R9.1 Phase 4 · 全产品对照与质量收口证据（2026-12-07）

本目录是冻结的 R9.1 HTML 原型与新版 Flutter 产品在同一视口、同一份数据下的
逐屏对照。两侧都真实运行：原型通过 Chrome CDP 打开并驱动 `DS.render()`，
Flutter 端是真实的 `DaySparkApp`（`tool/ui_acceptance/main.dart`），使用真实的
Provider、Router、Drift 数据库与业务写入路径，没有画面级 mock。

## 环境与构建

- 分支：`feat/r9.1-frontend-rebuild`；起始提交 `06a496c`。
- Flutter 3.47.3 / Dart 3.13.3，macOS 27.2（Apple Silicon）。
- Flutter 验收构建：
  `flutter build web --release --no-tree-shake-icons --target=tool/ui_acceptance/main.dart`，
  本地 `http.server`（带 COOP/COEP 与 `Cache-Control: no-store`）在
  `127.0.0.1:8765` 提供。
- 原型：`design/opendesign/v1-r9.1-2026-11-29/dayspark-r9.1-prototype/`
  （冻结，本轮未修改），`127.0.0.1:8766`。
- 采集：Chrome headless，CDP `9223`，`Network.setCacheDisabled`，桌面
  1440×900（DPR 1）、手机 390×844（DPR 2）；两侧都强制浅色主题、简体中文。
  深色与英文两组的构建只差 QA 开关：
  `--dart-define=QA_THEME=dark`、`--dart-define=QA_LOCALE=en`（见
  `test/support/ui_acceptance_preferences.dart`），原型侧对应
  `S.theme='dark'`；原型没有英文界面，因此英文组只拍产品。
- 数据：Flutter 端 seed 与原型 `core.js` 的 t1–t22、e1–e11、日历与标签逐条对齐，
  并按原型自己的创建顺序写入（见 `tool/ui_acceptance/main.dart` 的注释）；
  原型侧使用其默认数据集。

## 文件

`app-*` 为 Flutter 真实产品截图，`prototype-*` 为冻结原型截图，同后缀即同一屏。
详情两屏（`*-desktop-detail-todo`、`*-mobile-detail-todo`）、重复系列的系列/本次
两种详情（`*-detail-{todo,event}-{series,occurrence}`）、Composer 两组与
账号 / AI 的原型侧是按原型自身状态机（`S.detail` / `S.mobStack` /
`DS.openComposer` / `S.aux`）打开同一对象后补拍的；`*-composer-more` 的原型侧
是真实点开「展开更多字段」后的状态。

| 组 | 覆盖 |
| --- | --- |
| `*-desktop-today` | Today：左栏「需要处理」四组 + 时间轴 + Now 卡 |
| `*-desktop-todo-{all,inbox}` | 待办：全部 / 未安排两种模式 |
| `*-desktop-calendar-{week,month,day}` | 日历：周（含待安排栏）/ 月（含右侧摘要）/ 日 |
| `*-desktop-settings-*` | 设置：通用 / 外观 / 待办 / 日历 / 标签 / 数据 / 通知 / 回收站 / 关于 |
| `*-desktop-search` | 搜索遮罩（查询「论文」） |
| `*-desktop-composer-todo` | 统一 Composer（待办，就近字段收起） |
| `*-desktop-composer-more` | Composer 展开「更多字段」：日历 / 优先级 / 备注三行 |
| `*-desktop-detail-{todo,event}` | 详情：待办（计划执行、标签、优先级）、日程（重复系列） |
| `*-{desktop,mobile}-detail-todo-{series,occurrence}` | 重复待办「服药记录」的系列态与本次态（12/6 实例，本次派生截止与逾期） |
| `*-{desktop,mobile}-detail-event-{series,occurrence}` | 重复日程「设计冲刺」的系列态与本次态（本次只读、删除本次、页脚跨度） |
| `app-desktop-detail-todo-occurrence-{en,dark}` | 本次详情的英文与深色构建 |
| `*-desktop-{account,ai}` | 账号与同步 / AI 遮罩 |
| `*-mobile-{account,ai}` | 手机账号与同步 / AI |
| `prototype-*-account-out` | 原型未登录态的账号页（`S.account.loggedIn=false`），用于核对表单卡与动作行 |
| `*-mobile-today` | 手机 Today |
| `*-mobile-todo-{all,inbox,due}` | 手机待办三种模式 |
| `*-mobile-calendar-{month,week,day}` | 手机日历三种视图 |
| `*-mobile-{me,settings,settings-appearance}` | 手机我的、设置·通用、设置·外观：手机没有设置索引页，`open=settings` 直接落到通用分区，页头写分区名 |
| `*-mobile-detail-todo` | 手机待办详情 |
| `*-mobile-composer` | 手机 Composer Sheet（就近字段收起） |
| `*-mobile-composer-more` | 手机 Composer 展开「更多字段」 |
| `prototype-desktop-settings` | 原型设置·通用（App 侧对应 `app-desktop-settings-general`） |
| `*-{desktop,mobile}-*-dark` | 深色主题：Today（桌面/手机）、周视图、搜索遮罩（与原型同条件并排） |
| `app-*-en` | 英文界面：Today / 待办 / 日历周 / 设置·通用 / 待办详情（桌面），Today / 待办 / 我的（手机） |

## 本轮核对通过的项目

以下都基于本目录截图逐项比对（像素位置取自两侧 PNG，DPR 归一后为 CSS px）。

- **Composer 字段布局**：`composer.js draftChips()` 的芯片行从不画日历；日历只
  出现在「更多字段」面板（`moreRows()`），解剖为 `日历 · [环状色点 名称 默认
  chevron]`，值是强调色链接。展开面板的另外两行是 `优先级`（`seg-mini`：24px
  分段、11px 字、无投影）与 `备注`（`.mrow.col textarea`：带边框书写面、
  12.5px、占位符在框内）。两侧展开态见 `*-composer-more`。
- **Composer 动作行**：桌面按 `.cd-foot .btn.sm`（28px、11.5px 字、9px 内边距）；
  手机按 `.m-cdraft .cd-foot .btn`（40px，主按钮 `min-width:84px`）。提示文字
  `.cd-foot .hint` 为 10.5px 灰字。
- **Today 时间轴顺序**：同一分钟按「日程 → 计划执行 → 截止」排序，且同级保持
  数据插入顺序（JS `sort` 稳定）。17:00 的两条截止行为「写论文第三章（p3）」在
  「提交报告（p2）」之上。Dart 的 `List.sort` 不稳定，因此用带原始下标的装饰排序
  复现原型；这是此前 17:00 两条顺序颠倒的根因。
- **Today 左栏**：今天截止 9 / 遗漏的重复待办 4 / 已逾期 3 / 已完成 2，与原型计数
  一致；遗漏组按发生时间倒序（12/6 21:00 → 11/30 → 11/23）。
- **待办·全部**：逾期 3、今天截止 9，组内按「当日时钟（无时间视为 23:59）→ 优先级」
  排序；「服药记录」排在 17:00 两条之前，与原型一致。
- **待办·未安排**：有截止 12 / 无截止 6，日期只按「天」比较，同日按优先级。
- **待安排栏**：分组为 逾期未安排 → 今天截止未安排 → 重复系列 → 之后有截止 →
  无截止；组内只按优先级排序，同优先级保持创建顺序（服药记录在每周复盘之上）。
  行内 meta 为 `家事 · 逾期 12/4` / `工作 · 12/7 截止` 的日期形式，而不是天数的
  「逾期 N 天」；且该行始终是灰字——`base.css` 的 `.plan-row .m .p1` 在原型任何
  JS 中都不输出，红色会把「服药记录」误读成逾期。
- **周视图表头**：`周一…周日` + 日期，只有选中的列有底色，今天只用强调色数字标记
  （`calendar.js` `.g-col`：`.sel` 才上底色，`.today .d` 只改颜色）；表头不再写
  「今天」。
- **月视图**：单元格内事件为 2px 实心竖条 + 标题、计划执行为虚线左缘 + 空心方块 +
  `10:00 标题`，最多 3 条后接 `+N`；右侧摘要当天顺序与时间轴一致。
- **搜索遮罩**：`.search-ov{position:fixed;inset:0}` 覆盖顶栏并按视口 12%
  下移，Flutter 端把遮罩挂到根 Stack 后两者完全重合（面板 y=109、x=392–1047、
  宽 656）。结果行 meta 为 `学习 · 12/7 截止`（短日期，无时钟），与
  `search-ai.js` 的 `U.mdShort` 一致；空查询/无结果时面板收缩到内容高度
  （`.search-panel` 只有 `max-height:74vh`，无固定高度）。
- **设置**：
  - 通用页在 `.set-head` 之后直接是六行总览，不再重复一个「通用」分区标题；
    账号入口只在「我的」，与 `settings.js general()` 一致。
  - 外观页的 27px 药丸（手机上 40px）、34px 强强调色芯片（手机上 48px）与选中
    芯片的 2px 墨色环，与 `.quick` / `.ac-grid button.on` 逐像素一致。
  - 日历与标签列表改为 `.set-row` 单行解剖：环状 22px 色点 · 名称（默认胶囊
    内联）· 右侧计数 · 箭头。
  - 数据页只有四个工作流卡片 + 当前数据 + 备份说明，不再多出一张「打开回收站」
    卡片（回收站本身就是左侧导航的分区）。
  - 账号页（未登录）按 `me.js accountInner()` 的顺序排版：服务器/邮箱/密码收进
    一张 `.form` 卡片（小标签 + 无边框输入、发丝分隔线），下面是等宽的
    注册 · 登录（`.form-acts` 的 36px flex:1 按钮），最后才是 `ok-note`
    「本地优先：…」。原型未登录态截图见 `prototype-*-account-out`。
  - AI 页：`一句话` + 生成提案/配置收在 `.ai-box` 卡里，两个按钮等宽 36px；
    `提案记录` 是 `.section-h` 的 11px 字距标题（右上计数），说明文字在其下，
    与 `me.js aiInner()` 一致。
  - 手机设置没有索引页：`settings.js settingsMobile()` 里没有「设置」列表，
    「我的」里每个入口直接进各自分区，页头 `.m-sub-top` 写的是该分区名
    （`通用` / `外观` ……）；返回键一步回到「我的」。桌面设置按 `settingsView`
    没有自己的页头带，左侧 `设置` 栏 + `返回工作区` 收尾。
  - 手机子页头：设置 / 账号 / AI 都按 `.m-sub-top`（52px、44px 返回键、
    居中标题、右侧 40px 占位）排版；账号与 AI 的桌面页头按 `.aux-top`（50px、
    12.5px 灰字标题贴在返回键旁），不再悬一条与顶栏重复的 54px 带。
  - 详情页页头：桌面按 `.dp-head`（`min-height:52px`、左「待办/日程」小字、
    右端 30px 关闭键）；手机在详情上方叠 `.m-sub-top`（返回键 + 居中「待办」）
    再接 `.dp-head` 的 kind 行，与 `mobile.js mobileSubPage` + `detail.js` 的
    组合一致。AI 页不再在页头放「本地规则解析」注记——原型 `aux-top` 只有标题，
    来源说明由正文首段承担。
  - 设置正文的边距取 `.set-body`（桌面 24/30/28）与 `.set-inner-m`（手机
    14/16/24）；账号页共用同一容器，因此两侧留白一致。
  - 通用页：六行总览是 `.ovw-row` 解剖——76px 键列、左对齐值、右端箭头；
    「AI 配置与审核」的 `打开` 按钮贴右端，不再被居中；数据概览后不再追加
    备份说明（那是「数据」分区自己的 `.ok-note`）。
- **手机**：Today 的 Now 卡、三组折叠列表、截止徽标；待办三种模式；日历月点阵、
  周条 + 当日时间轴 + 「打开待安排」；我的目录；设置从「我的」直接进分区
  （通用 / 外观），没有索引页。
- **详情页**：标题下为对象自己的日期（`12 月 7 日`），时间/整理两段字段行与原型
  一致——截止显示绝对日期 `12 月 7 日 17:00`，计划执行为 `1 段`，提醒为
  `1 条 · 今天 16:45`；日历与优先级各自有行，标题区不再重复成徽标。分区顺序按
  `detail.js`：时间 → 整理（含标签）→ 计划执行 → 内容 → 子任务 → 附件；内容区是
  `base.css .notes` 的带边框书写面（最小 64px、占位符 `写点什么…` 在框内），
  而不是一行空文本。字段行的图标按 `.field .fk` 排在键名**之前**（
  `I('calendar', 12) 截止`，间距 6px），此前排在键名之后、间距 10px。
- **详情页排版（按原型量得的尺寸）**：
  - `.dp-title{padding-top:14px}` 的 14px 上留白、标题行**没有复选框**（原型
    `.dp-title .ck` 规则没有 JS 输出，完成动作只在页脚主按钮）；`.dp-sub` 在
    桌面缩进 32px 与标题文字左缘对齐，手机上 `.padl0` 去掉缩进。
  - 优先级是 `.field` 行本身（48px / 手机 52px、2px 横向内边距、底发丝线），
    左端 `I('alert', 12) 优先级`，右端 `.prio-inline`（2px 轨道内边距、26px
    分段、10px 横向内边距、11px 字）。
  - 标签、计划执行、子任务、附件的头部动作都是 `.section-h button` 的 11.5px
    文字链接；子任务头带 `.ct` 的裸计数 `0/1`，不再单独一行进度。
  - 计划执行行按 `.alloc-row` 两行解剖（`12 月 7 日` + `10:00–11:30`，右侧时长、
    行尾取消），桌面 44px、手机 52px；子任务 `.sub-row` 42/48px；附件 `.att`
    50/56px。
  - 页脚 `.dp-foot .btn` 桌面 32px、手机 `.m-scroll>.dp-foot .btn` 44px，主按钮
    只写 `完成` / `取消完成`（无对勾图标）。
  - 系列/本次说明是 `.dp-note` 的**固定条**，位于滚动区与页脚之间（原型
    `body + note + foot`，`flex:none`），不在正文里随内容滚走：待办「本次」用
    `.dp-note.info`（surface2/灰字）并带 `切到系列` 链接，其余用暖色
    `--warn-soft` / `--warn`。
  - 截止值颜色按 `dueLine`：有截止即暖色 `.tx-warn`，只有逾期才转红 `.tx-err`。
- **重复系列的「系列 / 本次」两种详情**（`*-detail-{todo,event}-{series,occurrence}`，
  桌面与手机各一套）：按 `detail.js` 的 `scopeThis` 分支逐项对照。
  - 页头：`待办` / `日程` 之后是 `.badge.series`（重复图标 + `系列`；本次为
    `本次 · 12/6`），间距 8px，桌面右端另有 `.iconbtn` 关闭键。
  - 标题区：本次视图显示 `.lockhint`（待办 `标题属于整个系列`、日程 `本次只读`），
    标题只读；`.dp-sub` 在系列态写 `整个系列` / 相对日 + 时长，本次态写
    `本次 · 12 月 6 日`。
  - 时间区 `.scopeline`：左边 `.badge.series` + 重复规则（`每天` / `每天 · 至
    12 月 7 日`），本次态再追加 `本次日期 12 月 7 日`；待办本次的截止行带
    `本次派生` 值标签，逾期时追加 `· 已逾期`。
  - 本次态字段全部锁定：开始/结束/全天/重复/日历/地点/标签/备注/附件点击弹出
    带字段名的说明（`seriesFieldLockedFor`），不再静默失败；计划执行字段改成本次
    计数 `本次未安排 · 系列共 0 段`，分区头写 `仅 12/6 这一次`，空态用
    `noPlansThisOccurrence` 的本次文案。
  - 系列态没有单一完成状态：页脚主按钮是中性色 `选择实例`（`showR9OccurrencePicker`
    之后才对选中的那一次完成）；本次态才是 `完成` / `取消完成`，右侧 `.scope`
    药丸写 `完成只作用于 12/6`。
  - 日程页脚 `.scope` 写实例真实跨度 `12 月 7 日 · 全天`；本次态多一个
    `删除本次`，`改时间` 置灰。
  - `.dp-note` 说明条按原型分两种色调：待办本次是 `.info`（surface2 / 灰字）+
    `切到系列`，日程两种都是暖色 `--warn-soft` + `切到系列设置` / `回到本次`；
    点击后换作用域并记住上次看的那一天（`toggleEventSeries(..., fallbackOccurrence:)`）。
  - 本轮实测发现并修掉的缺陷：`eventFootScope` 的 `bool allDay` 参数遮蔽了同名
    `allDay` getter，页脚把布尔值直接印成 `12 月 4 日 · true`；参数改名后正确输出
    `全天`，并补了 `r9_localization_test.dart` 的回归用例。
- **深色主题**：产品与原型都切到深色后并排核对（Today 桌面/手机、周视图、搜索
  遮罩）。底色 `#131311`、卡片 `#1A1B18`、描边 `#2C2D28`、强调色 `#E0703C`、
  错误色 `#D97B52`、深色滚动条与阴影、搜索遮罩 55% 黑幕均与 `base.css`
  `html[data-theme="dark"]` 一致；深色下没有沿用浅色的半透明叠色。
- **英文界面**：`QA_LOCALE=en` 构建的真实产品逐屏检查——外壳 Today/To-dos/
  Calendar、待办三种模式、日历周视图、设置·通用、待办详情（`Due 17:00`、
  `1 block`、`1 · Today at 16:45`）、手机 Today/待办/我的。页面文案、分组标题、
  日期与相对时间全部走 `R9*Strings`，行内数据（标题、日历名）按设计保留中文；
  没有出现中英混排的控件标签。
- **业务完整性**：回收站恢复时原日历缺失会先要求选择有效日历；重复实例的完成/
  跳过只作用于该次；详情页直接编辑标题、日期、优先级、标签。这些在手工操作中逐项
  走过（`flutter test` 中亦有对应回归）。

## 仍然存在的差异与限制

- **原型夹具的重复事件渲染**：`core.js` 的 e1「设计冲刺」是 4 天每日重复系列，
  原型在 Today 的全天条与手机时间轴上把它展开成 4 条同名行、月视图 12/7 格子显示
  `+8`；Flutter 端按「一次出现一行」建模，因此对应位置是 1 条全天条、格子 `+5`。
  这是夹具建模口径不同（不是丢数据：事件总数两侧都是 11）。产品行为以「一次出现
  一行」为准。
- **未安排计数 20 vs 原型截图的 21**：原型把「晨间拉伸」建模为每日系列且今天的
  实例已完成，仍算作一个活跃系列；Flutter 端是普通待办且已完成，因此不计入
  「未完成」。今天截止 9 / 逾期 3 / 遗漏 4 / 已完成 2 四项完全一致。
- **手机月历网格**：原型 `.m-month` 是 `display:grid;grid-template-columns:repeat(7,1fr)`，
  把 `.mh` 与 `.mg` 两个块各压进 1/7 列，渲染出「一 二 三…」挤在左上、日期整体
  左偏的观感——这是原型的 CSS 缺陷。Flutter 端保留完整宽度的点阵月历，属有意偏离。
- **待办·全部的重复行排序**：`todo.js` 的 `sortDue` 用 `t.due.date` 排序，而每日系列
  「服药记录」的 `due.date` 是系列起点（12/6），于是它在「今天截止」组里排在最前；
  原型的行文案却写着 `21:00 截止`（按今天计算）。Flutter 端按「今天的实例」给出
  `21:00` 并排到 17:00 两条之后，即按同一行上显示的截止时间排序。这是原型把
  系列锚点当排序键的瑕疵，产品不复刻。
- **本轮未覆盖**：iOS/Android 真机、系统通知与 Widget 冷启动、AI 联网链路（需要
  外部端点）、账号登录后的同步（需要真实服务器）。这些在 `flutter test` 与
  `tool/test_ui.sh` 中有对应的流程覆盖，但不在本目录的截图证据内。
- **本次详情里曾暴露的差异**（已在同一轮收口提交中修复）：
  - 英文构建下 `.section-h` 的「计划执行」标题在窄详情面板里被截断成
    `PLANNED EXECUTI…`（`app-desktop-detail-todo-occurrence-en` 可见）。英文标题
    `Planned execution` 比中文长，头部动作 `Suggest times` / `Schedule time`
    挤占同一行，需要像中文那样允许标题收缩或换行。
  - 英文构建下同一行的两个动作在视觉上贴得太近（`Suggest times` 与
    `Schedule time` 之间只有默认间距），中文 `建议时间` / `安排时间` 时没有这个
    观感问题。
  - 待办「本次」在原型里提醒是 `1 条 · 今天 21:00`，验收夹具的服药记录没有提醒
    （`还没有提醒。`），因为夹具只对齐了截止与重复规则。这只影响该屏的对照，
    不影响提醒功能本身（编辑器中可添加，`flutter test` 覆盖）。
  - 收口：详情节标题允许两行（`R9SectionHead`），头部两个动作间距增至 16px，
    验收夹具的服药记录补上今天 21:00 的提醒。
- 本目录用于人工视觉验收，不宣告整体验收通过。

## 复现

```sh
flutter build web --release --no-tree-shake-icons \
  --target=tool/ui_acceptance/main.dart
# 8765 提供 build/web，8766 提供冻结原型，Chrome CDP 9223 打开页面后：
# 桌面 1440×900 / 手机 390×844，依次导航到上表各路由并截图
```

原生 UI 流程（macOS 集成测试，真实 Drift 数据库）：

```sh
tool/test_ui.sh   # flutter test integration_test/app_test.dart -d macos
```
