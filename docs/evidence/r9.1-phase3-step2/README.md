# R9.1 Phase 3 · Step 2 对照证据

本目录记录代表页面（Today、统一 Composer）在真实 Flutter 产品与冻结 R9.1
原型之间的同条件对照。它是 Phase 3 的第二轮证据，取代
`docs/evidence/r9.1-phase3-step1/` 中样例数据不一致的那一组；不构成最终视觉验收。

## 基准

- 原型：`design/opendesign/v1-r9.1-2026-11-29/`（提交
  `591c765874dd7595a7fd881f6d43dcf0eb32fca4`，本轮未修改）
- Flutter：`tool/ui_acceptance/main.dart`，同源 seed（R9.1 `core.js` 默认日历与
  Today 事项）、真实产品页面、真实交互打开 Composer
- 视口：1440×900（DPR 2）、390×844（DPR 2）
- 语言：简体中文。冻结原型只有中文界面，英文不与原型对照。
- 主题：light / dark
- 时间：两端都读真实墙钟；Composer 由同一点击位置打开（桌面 720,864；
  手机 195,748）

Flutter 的验收偏好由 `test/support/ui_acceptance_preferences.dart` 固定：

- light：默认构建（`QA_THEME=light`、`QA_LOCALE=zh`）
- dark：`flutter build web --target tool/ui_acceptance/main.dart
  --no-tree-shake-icons --dart-define=QA_THEME=dark`
- 原型：CDP `prefers-color-scheme` = light / dark，默认 `S.theme = system`

截图命令使用本机 Chrome 的 headless + CDP，先设置
`Emulation.setEmulatedMedia` 与 `Emulation.setDeviceMetricsOverride`，
再导航、等待首帧、按坐标打开 Composer、截图。

## 文件

| 文件 | 内容 |
| --- | --- |
| `flutter-today-{1440,390}-{light,dark}.png` | 真实 Flutter Today |
| `prototype-today-{1440,390}-{light,dark}.png` | 冻结原型 Today |
| `flutter-composer-{1440,390}-{light,dark}.png` | 真实 Flutter Composer |
| `prototype-composer-{1440,390}-{light,dark}.png` | 冻结原型 Composer |

## 已对齐的共享几何（light，CSS px）

| 项 | Flutter | 原型 |
| --- | --- | --- |
| 桌面 Today 分栏线 x | 833 | 835 |
| 桌面日期头分隔线 y | 106 | 106 |
| 手机 Now 卡高 | 89 | 90.8 |
| 手机组头 | 38 高 + 12 间距 | `.m-h` 38 + 12 |
| 手机行最小高 | 58 | `.m-row` 58 |
| Composer 宽 | 680 | `.cdraft` 680 |
| 桌面 Composer 顶 / 底 | ≈760 / 880.5 | 765 / 882.5 |
| 手机 Composer sheet 顶 | 631 | 636 |
| 纸面 light / dark | `#FCFCFA` / `#191917` | 同值 |
| 六类日历色 | 个人 #5F7183、工作 #8A7B5F、家事 #A8481E、健康 #5E7A64、生活 #7D6E86、学习 #7D5416 | 同值 |

本轮同时修正了：手机组头的 36/6 → 38/12、组头统一 `ink2`（去掉 warn/danger
着色）、手机行把截止日放到 meta 下方的独立行、补回 44px 安排入口、把
“已完成”移到手机时间轴之后（与 `.m-sec` 顺序一致）、桌面上英文日期组
在 440px 列内缩放而不溢出。

## 仍未对齐（不得当作已验收）

1. **数据量与分组**：原型默认数据相对墙钟生成，Today 显示今天截止 5、
   遗漏 4、逾期 6、未安排 20；验收 seed 是精选子集，显示 4、2、3、6。
   原型的时间轴还会重复展开全天事件。两端的页面总高因此不同，逐行
   像素对照只能比较同一分组内的行，不能比较页面总高。
2. **截止归组语义**：22:00 时，17:00 的有时间截止在原型已移入“已逾期”，
   Flutter 仍留在“今天截止”。这是业务规则差异，不是排版差异。
3. **手机行高**：Flutter 带截止行的行高约 82；原型 `.m-row` 同样内容平均
   约 71（原型各行的 meta/截止行并不总是同时出现）。需要统一行内元素
   后再做逐行像素断言。
4. **英文**：冻结原型没有英文界面，不能用它验收英文排版；英文只做了
   溢出回归（`home_detail_navigation_test`）。
5. 交互仍需人工过一遍：Composer 草稿关闭/收起、安排入口、已完成折叠、
   深浅主题下 hover 与选中态。

结论：共享组件与代表页面的骨架、token、Composer 宽度和两端断点已对齐；
数据/时间归组和手机行密度仍未收口，代表页面尚不能标记为视觉验收通过。
