#!/usr/bin/env bash
# DaySpark R9.1 第二轮验收：逐组跑真实浏览器脚本并把输出写进 results/logs。
# 用法：./run-all.sh            （全部）
#       ./run-all.sh runB.js    （单组）
set -euo pipefail
cd "$(dirname "$0")"
command -v node >/dev/null || { echo "需要 node"; exit 1; }
CHROME_BIN="${CHROME_BIN:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
test -x "$CHROME_BIN" || { echo "需要 Google Chrome（可用 CHROME_BIN 指定路径）"; exit 1; }
mkdir -p results/logs
if [ $# -gt 0 ]; then
  # single-group mode uses the same gate as a full run: real exit status and ERRORS []
  node cdp.js "$1" | tee "results/logs/$(basename "$1" .js).log"
  test "${PIPESTATUS[0]}" = "0" || { echo "[FAIL] $1 exited non-zero" >&2; exit 1; }
  grep -q 'ERRORS \[\]' "results/logs/$(basename "$1" .js).log" || { echo "[FAIL] $1 reported page errors" >&2; exit 1; }
  exit 0
fi
# runReg is the smoke floor (ERRORS [] only); runR3 carries this round's real assertions,
# so it is part of the gate rather than an optional extra.
for f in runA2b.js runB.js runC.js runD.js runE.js runF.js runG.js runH.js runR3.js runR5.js runR6.js runR7.js runReg.js runStop.js; do
  echo "=== $f"
  # tee hides node's status; assert each script really exited 0 instead of pretending
  node cdp.js "$f" | tee "results/logs/$(basename "$f" .js).log"
  if [ "${PIPESTATUS[0]}" != "0" ]; then
    echo "[FAIL] $f exited non-zero" >&2
    exit 1
  fi
  grep -q 'ERRORS \[\]' "results/logs/$(basename "$f" .js).log" || { echo "[FAIL] $f reported page errors" >&2; exit 1; }
done
