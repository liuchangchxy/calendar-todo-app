---
name: release-prep
description: 根据明确授权准备 DaySpark 发布，核实版本、签名、构建和发布证据。
argument-hint: none
allowed-tools: [Read, Write, Edit, Bash, Glob, Grep]
---

# 发布准备

仅在用户请求发布准备时使用。先读 `AGENTS.md`、`docs/START_HERE.md`、`CLAUDE.md` 和实际 `.github/workflows/release.yml`；核实分支、版本、变更、测试与目标平台的当前状态。检查签名身份、凭据和产物，不读取或覆盖密钥。按风险验证并披露未验证项。版本修改、推送标签、发布和合并均须有对应用户授权；准备完成不等于已经发布。不要把历史阶段清单或 CI 通过当作真实产品验收。
