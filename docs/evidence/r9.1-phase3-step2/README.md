# R9.1 Phase 3 · Step 2 对照证据

本目录记录代表页面（Today、统一 Composer）在真实 Flutter 产品与冻结 R9.1
原型之间的同条件对照。它取代 `docs/evidence/r9.1-phase3-step1/` 中样例数据
不一致的那一组，并记录本轮把 Today 的数据、分组、文案与时间轴块补齐后的状态。

## 基准

- 原型：`design/opendesign/v1-r9.1-2026-11-29/`（提交
  `591c765874dd7595a7fd881f6d43dcf0eb32fca4`，本轮未修改）
- Flutter：`tool/ui_acceptance/main.dart`，同源 seed（R9.1 `core.js` 默认日历与
  Today 事项，含 2 条今日完成），真实产品页面、真实交互打开 Composer
- 视口：1440×900、390×844（截图 DPR 2）
- 语言：简体中文。冻结原型只有中文界面，英文不与原型对照。
- 主题：light / dark
- 时间：两端都读真实墙钟，验收机时区固定为 `America/Los_Angeles`，截图时约为
  当地上午 08:xx；Composer 由同一点击位置打开（桌面 720,864；手机 195,748）

Flutter 的验收偏好由 `test/support/ui_acceptance_preferences.dart` 固定：

- light：默认构建（`QA_THEME=light`、`QA_LOCALE=zh`）
- dark：`flutter build web --target tool/ui_acceptance/main.dart
  --no-tree-shake-icons --dart-define=QA_THEME=dark`
- 原型：CDP `prefers-emulated-media` = light / dark，默认 `S.theme = system`

截图命令使用本机 Chrome 的 headless + CDP，先设置
`Emulation.setEmulatedMedia` 与 `Emulation.setDeviceMetricsOverride`，再导航、
等待首帧、按坐标打开 Composer、截图。

## 文件

| 文件 | 内容 |
| --- | --- |
| `flutter-today-{1440,390}-{light,dark}.png` | 真实 Flutter Today |
| `prototype-today-{1440,390}-{light,dark}.png` | 冻结原型 Today |
| `flutter-composer-{1440,390}-{light,dark}.png` | 真实 Flutter Composer |
| `prototype-composer-{1440,390}-{light,dark}.png` | 冻结原型 Composer |

## 已对齐（light，CSS px）

| 项 | Flutter | 原型 |
| --- | --- | --- |
| 桌面分栏线 x | 833 | 835 |
| 桌面日期头分隔线 y | 106 | 106 |
| 桌面 `.zone` “需要处理” | y132，高 34 | y132，高 34 |
| 桌面四组头/行 | 今天截止 y172/行 208；遗漏 y400/行 436；逾期 y628/行 664；已完成 y856 | 同 |
| 桌面 Today 计数 | 今天截止 8、遗漏 4、逾期 3、已完成 2、未安排 18 | 同 |
| 桌面时间轴行 | y249 / 314 / 443 / 507 / 572 / 608 / 644 / 709 / 774 | 249 / 313 / 443 / 507 / 571.8 / 607.6 / 643 / 708 / 772.8 |
| 桌面 `.weak` 未安排入口 | y908，高 44；文案/右侧 CTA 同原型 | `.weak` y908，44 |
| 手机 Now 卡 | y64，高 90 | y64，90.8 |
| 手机组头 | 今天截止 y169/38；遗漏 y432/38；逾期 y695/38 | 同 |
| 手机行高 | 71 | `.m-row-wrap` 71 |
| 手机遗漏行 | 469.8 / 540.8 / 611.8 | 469.84 / 540.84 / 611.84 |
| Composer 宽 | 680 | `.cdraft` 680 |
| 桌面 Composer 条 `.cbar-in` | y842，高 42 | y842，42 |
| 桌面芯片 | 高 25，宽 78/55 | `.chip` 25，77/55 |
| 手机 Composer 条 | y724，高 46 | `.m-cbar-in` y724，48 |
| 纸面 light / dark | `#FCFCFA` / `#191917` | 同值 |
| 六类日历色 | 个人 #5F7183、工作 #8A7B5F、家事 #A8481E、健康 #5E7A64、生活 #7D6E86、学习 #7D5416 | 同值 |

本轮修正的实质差异：

- **遗漏实例顺序**：按发生日期倒序，`服药记录 12/4` 在 `每周复盘 11/30、
  11/23` 之前，展开后隐藏的是更早的 11/16，与 `.tasks` 一致。
- **截止文案**：Today 截止行与遗漏行改为原型后缀式 `17:00 截止` /
  `12/4 21:00 截止`；桌面遗漏 meta 用 `已遗漏 N`，手机用 `遗漏 N 次`。
- **时间轴块 meta**：事件为 `时间 · 日历 · 地点`（手机 `时间 · 日历`），
  计划为 `时间 · 计划 · 日历`（手机 `时间 · 计划执行`）；计划块不再重复截止。
- **时间列**：只留开始时刻，去掉原型没有的时长副行。
- **今日完成**：验收 seed 写入 `completedAt`，`.grp` 已完成 2 与原型一致，
  未安排 `.weak` 因此落到原型同一位置。
- **Composer 芯片**：桌面 27→25 高、字号 11.5→11、内边距 9→8，宽度贴近原型。
- **Composer 条上缘**：桌面补 6px 上留白，页面内容与原型一样在 y836 被裁。

## 仍未对齐（不得当作已验收）

1. **Composer 草稿内部纵向多 5px**：桌面类型切换 y734（原型 729）、芯片
   y806（原型 801）、底部按钮 y851（原型 846）；手机 sheet 顶 630（原型
   636）。宽度、芯片高度、条位置均已对上，剩余为草稿内部 padding/行高。
2. **计划块仍保留完成控件**：原型 `.tl-block.alloc` 只有空方块，Flutter 为
   保留“计划实例原地完成/撤销”的既有纵向验收契约，在块内保留了环形完成
   目标。文字与空方块已对齐，但多一个可点击圆环。
3. **截止归组语义**：22:00 时，17:00 的有时间截止在原型移入“已逾期”，
   Flutter 仍留在“今天截止”。这是既有业务规则差异，不是排版差异。
4. **英文**：冻结原型没有英文界面，英文只做溢出回归
   （`home_detail_navigation_test`）。
5. 交互仍需人工过一遍：Composer 草稿关闭/收起、安排入口、已完成折叠、
   深浅主题下 hover 与选中态。

结论：Today 的数据、分组顺序、文案、桌面/手机几何与时间轴块已与冻结原型
对齐；Composer 的宽度、条位置与芯片尺寸已对齐，草稿内部仍有 ≤5px 的纵向
偏差。代表页面已可进入真实应用亲验，但不应把上述 1–2 项写作完全验收通过。
