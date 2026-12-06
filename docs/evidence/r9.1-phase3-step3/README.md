# R9.1 Phase 3 · 真实运行对照证据（2026-12-07）

## 环境与构建

- 仓库：`/Users/chang/Desktop/Code/dayspark`，分支 `feat/r9.1-frontend-rebuild`。
- Flutter 3.47.3 / Dart 3.13.3，macOS 27.2（Apple Silicon）。
- Flutter 端为真实 `DaySparkApp`：`tool/ui_acceptance/main.dart`，隔离 Drift 数据库，真实 Provider、Router 与 Home。
- 构建：`flutter build macos --debug --target tool/ui_acceptance/main.dart`；
  运行 `build/macos/Build/Products/Debug/DaySpark.app/Contents/MacOS/DaySpark`。
- 主题浅色、语言中文。桌面窗口 1280×820（屏幕 1440×900），手机窗口 390×844。
- HTML 基准：`design/opendesign/v1-r9.1-2026-11-29/index.html`（冻结原型，未修改）；
  Chrome headless，强制浅色，1440×900 与 390×844，DPR 2。

## 文件

| 文件 | 内容 |
| --- | --- |
| `prototype-desktop-today-light.png` | HTML 原型 · 桌面 Today（1440×900） |
| `prototype-desktop-composer-light.png` | HTML 原型 · 桌面 Composer |
| `prototype-mobile-today.png` | HTML 原型 · 手机 Today（390×844） |
| `prototype-mobile-composer.png` | HTML 原型 · 手机 Composer Sheet |
| `acceptance-desktop-today.png` | Flutter 真实 App · 桌面 Today（1280×820，仅窗口） |
| `acceptance-desktop-composer.png` | Flutter 真实 App · 桌面统一 Composer |
| `mobile-today.png` | Flutter 真实 App · 手机 Today（390×844） |
| `mobile-composer.png` | Flutter 真实 App · 手机 Composer Sheet |

## 本轮可直接看到的对照结果

- Composer：桌面为底部居中的 680px 草稿卡，待办/日程分段、标题、字段芯片、底部操作同原型；
  收起条文案为「记一件事……」，与原型一致。手机只渲染一个底部 Sheet，头部为
  分段 / 更多 / 收起 / 关闭，不再出现额外的类型标签。
- Today 时间轴：计划块为虚线边框 + 空方框标记（`计划`）；截止与逾期为时间点行，
  文案「截止 · 不占时间轴」「逾期 · 不占时间轴」，不生成 30 分钟块，也不进入「正在进行」。
- 重复实例：Today、日历与详情显示实例自己的日期/时刻；完成、跳过写入实例状态，
  编辑未改动的重复规则时系列规则原样保留。
- 手机 Today：底栏四项完整可见；到期计数与原型同为「9 项今天截止 / 3 项逾期」。

## 仍存在的差异与限制

- **今日列表的排序与首屏项不同**：计数已一致，但 App 折叠时先显示「每周复盘」，
  原型按截止时间先显示 17:00 的「写论文第三章 / 提交报告」。展开后的完整集合尚未逐项核对。
- **顶栏右侧工具区不同**：原型有 AI 入口与日期徽标，App 当前为搜索、时钟、帮助、设置、主题。
- **时间轴截止行的排版不同**：原型把「截止 · 不占时间轴」放在标题后的内联胶囊，
  App 放在行尾；语义一致，位置不同。
- **手机待办行沿用桌面行布局**：App 为右侧截止时间 + 更多，原型为标题/元信息/截止行叠加、
  右侧复选框。本轮未重做该响应式行。
- **Now 卡细节**：原型有「接下来」图标与「接下来 10:00」，App 为「接下来 · 10:00–11:00」。
- 未覆盖：深色主题、英文界面、iOS/Android 真机、通知与 Widget 冷启动。
- 以上材料用于人工视觉验收，不宣告验收通过。
