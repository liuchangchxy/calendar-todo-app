# DaySpark R9.1 可交互原型

按冻结的《DaySpark R9.1 最终产品交互规格》重建的桌面 + 移动交互原型。无构建步骤、无远程依赖，直接打开 `index.html` 即可。

## 入口

- `index.html` — 原型入口（桌面与移动共用，按窗口宽度切换）
- `R9.1_SPEC.md` — 本次实现依据的冻结规格
- `brand-spec.md` — 从现有 R9 代码提炼的视觉 token 记录
- `dayspark-r9.1-prototype/` — 分模块源码（core / pickers / composer / detail / today / todo / calendar / settings / data / search-ai / me / mobile / app）

## 已覆盖

- 桌面 Today、Todo（未安排 / 全部 / 截止）、Calendar（月 / 周 / 日）、Master-detail、统一 Composer
- 四类 Picker：Browse（点击即应用）、Due / Schedule / EventTime（草稿 + Apply）、Repeat / Reminder / Calendar / Tag
- Todo 与 Event Detail：Due 与 Allocation 分离、重复待办按 occurrence 完成/安排、重复日程「删除本次」+ Undo
- 搜索：150ms 防抖、相关性分组、滚动增量加载、打开详情后返回保留查询与滚动
- Settings 固定 9 项；Calendar / Tag CRUD；默认日历；Trash 恢复（原日历缺失时强制重选）
- ICS 导入预览 / UID 去重 / 结果明细；JSON 备份导出与恢复；通知权限
- 移动四 Tab 与「我的」10 个入口，全部进入独立子页并可返回原位置
- 主题 / 7 个强调色 / 启动页；Completion Undo 恢复本次释放的未来 Allocation

## 操作

- `⌘K` / `Ctrl+K` 搜索，`N` 新建待办，`E` 新建日程，`Esc` 关闭浮层
- 点击底部「记一件事…」打开创建器；移动端为底部抽屉

## 已知边界

- Widget、系统通知排程属于 Flutter 原生表面，Web 原型不模拟；通知只做到权限请求。
- 账号与同步是本地演示状态，没有真实后端。
- 语言偏好会保存，但原型界面固定简体中文。
- 数据保存在浏览器 `localStorage`（键 `dayspark.r9.1`）；附件记录可持久化，原文件仅在本次会话内可打开。
- 视觉沿用 R9：暖纸底、墨色文字、单一朱砂、低卡片化；不加载远程字体或 CDN。
