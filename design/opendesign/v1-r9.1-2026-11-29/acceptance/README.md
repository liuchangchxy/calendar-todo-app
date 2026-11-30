# R9.1 第二轮验收脚本（可复验）

真实无头 Chrome（CDP）操作 `../index.html`：真实点击、真实输入、真实文件选择器、真实拖拽/缩放、刷新后的 localStorage。

## 运行

```bash
cd design/opendesign/v1-r9.1-2026-11-29/acceptance
./run-all.sh              # 全部（约 3–5 分钟），日志写入 results/logs/*.log
./run-all.sh runB.js      # 单组
node cdp.js runShots.js   # 只重拍视觉回归截图到 results/*.png
```

- 需要 Node ≥ 22（脚本用内置 `fetch` / `WebSocket`，无需 npm 安装）与 Google Chrome。
- Chrome 不在默认位置时：`CHROME_BIN=/path/to/chrome ./run-all.sh`。
- 每组脚本最后输出 `ERRORS []`（无未捕获异常、无 console error）；`run-all.sh` 会检查退出码与该行，任一组失败即返回非 0。
- 临时浏览器 profile 与下载目录都放在系统临时目录，运行结束即删除；`results/` 只保留日志与截图。

## 脚本与编号

| 脚本 | 覆盖编号 |
|---|---|
| `runA2b.js` | A 组：B01 B02 B11 B16 B17 R09 R10 R11 R12 R13 R20 R24 R25 R26 R29 R30 |
| `runB.js` | B 组：B03 B04 B05 B06 B12 B14 R05 R06 R07 R22 R23 R31 R32（含 Today/Calendar/Mobile 各入口、已完成实例禁止安排、撤销按新增 ID） |
| `runC.js` | C 组：B07 B08 B09 R16 R19 R28 R50（草稿、写入失败、23:00 跨午夜、NLP 只开 Picker） |
| `runD.js` | D 组：R01 R02 R03 R04 R08 B15（删除/回收站/撤销、Tag 清理、本次只读、默认日历替换） |
| `runE.js` | E 组：B13 R14 R15 R17 R18 R21 R27 R33 R34 R35 + 7 档视口 |
| `runF.js` | F 组：R48 R49 + 无 Due 绝对提醒 + 全天切换暂存 |
| `runG.js` | G 组：B10 B18 B10a R36–R42（真实 ICS 文件、五份非法备份、写入失败不谎报） |
| `runH.js` | H 组：R43 R44 R45 R46 R47 + 失败项单独反馈 + AI 撤销隔离 |
| `runReg.js` | V01–V20 回归 |
| `runStop.js` | 停止条件复核：创建→完成→撤销→移回收站→恢复→刷新，无重复 ID / 孤儿 / 非法日历归属 |
| `runR5.js` | 第五轮：U48 U58 U59–U74（搜索清空/IME、周边界、跨午夜、重复整数、跨断点、浮层优先级、转义） |
| `runR6.js` | 第六轮集中返修：U43–U47 U49–U57 U75–U109（AI 审核/部分成功/撤销、草稿光标与 IME、列表偏好、账号与 AI 配置持久化、跨夜 Now、午夜延迟重绘、计划写入结果、日历/标签/回收站关系、备份校验、ICS 往返） |
| `runR7.js` | 第八至十轮：R8-A–H + U110–U134（规则变更的计划归属、完成/撤销写入失败回滚、对象作用域撤销、拖动/缩放结果、回收站与永久删除、AI 历史、手机原位保留、单次/系列字段边界、重叠实例与 EXDATE、标签归一化、逾期与实例选择、定时器打断编辑） |
| `runR7-red.js` | RED–GREEN 证据脚本（第八至十轮）：同一操作在基线 `e15488c3` 上 25/25 复现、在修复后 0/25 复现。`run-all.sh` 在全量绿灯之后显式运行它，并检查 `reproduced:0` |
| `runR8.js` | 第十一至十四轮：R11-A–F + U135–U174（日历删除回滚、规则快照与冲突、单次删除撤销、原位完成反馈、跨日系列首日、全部/截止页与 Today 的完成行、跨日拖动、连动撤销、计划恢复、远跳/长间隔、标签与回收站撤销、备份归一化、ICS 往返、AI 审核严格解析与手机 Composer）。49 个断言（46 条修复项 + U163 两端编辑 / 空白截止 + AI 多日计划三条回归/加固）全部走真实 UI 入口 |
| `_redR8.js` | 上述 R11/U 用例的 RED 观察驱动（无断言、只打印）：在基线 `9e7ba941` 的副本目录中运行同一脚本得到 49 组 `OBS` 观察值。用法见 `_copyred.sh` |
| `runR9.js` | 第十五至十八轮：U161、U175–U200（AI 远期实例、原位完成与系列行、计划/日程撤销冲突、跨日空槽与 Agenda、Composer 最终校验、待安排分组、Month 全天、回收站/标签/附件写入结果、备份与 ICS 畸形输入、搜索分页、手机字段返回）。72 个断言全部从真实 UI 入口进入；§8 证据缺口（U161 完整路径、U162 应用落盘、U168 手机字段、U147 同规则不变量）在脚本内以真实操作复核 |
| `runShots.js` | 视觉回归截图（Today/Todo/Calendar × 1440 / 1100 / 390） |

`fixtures/` 内是脚本使用的真实文件：`g-r91.ics`（支持/不支持的 ICS 对象）、`u99.ics`/`u101.ics`/`u102.ics`（第六轮 ICS 往返）与八份非法备份（含 `u93-bad-types.json`、`u94-self.json`、`u94-cycle.json`）。

## RED 对照（第十一至十四轮）

`runR8-red.log` 是同一批操作在**基线副本**上的观察值，只打印不断言。复现方法：

```bash
mkdir -p /tmp/r91-base && cd /path/to/dayspark
git archive 9e7ba941b47339cb28bc25ee2e81770f3b80cbc3 design/opendesign/v1-r9.1-2026-11-29 \
  | tar -x -C /tmp/r91-base
./design/opendesign/v1-r9.1-2026-11-29/acceptance/_copyred.sh \
  /tmp/r91-base/design/opendesign/v1-r9.1-2026-11-29 \
  > design/opendesign/v1-r9.1-2026-11-29/acceptance/results/logs/runR8-red.log
```

- 基线副本没有本轮新增的公共函数（如 `DS.nearestOccFor`/`DS.validateBackup`），对应观察值以 `err` 记录；这不是“测试中止”或人工预置，而是同一入口在基线上的真实结果。
- 修复树运行 `node cdp.js runR8.js` 得到 49/49 PASS（`results/logs/runR8.log`），与 RED 日志逐条对应。
- 其中 `U163 审核里把结构化截止改成空白（回归项）` 是回归保护：基线同样拒绝空白值，不是本轮的 RED 缺陷；U163 的真实缺陷由「不改直接确认 / 同时改起止」两条断言覆盖（基线把 2026-12-10 丢回今天）。
