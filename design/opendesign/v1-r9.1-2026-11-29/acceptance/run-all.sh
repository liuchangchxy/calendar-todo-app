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
# runR8 carries R11-A–F / U135–U174 on real entries, and runR9 carries U161/U175–U200
# through the same real entry points, so both are part of the gate.
for f in runA2b.js runB.js runC.js runD.js runE.js runF.js runG.js runH.js runR3.js runR5.js runR6.js runR7.js runR8.js runR9.js runReg.js runStop.js; do
  echo "=== $f"
  # tee hides node's status; assert each script really exited 0 instead of pretending
  node cdp.js "$f" | tee "results/logs/$(basename "$f" .js).log"
  if [ "${PIPESTATUS[0]}" != "0" ]; then
    echo "[FAIL] $f exited non-zero" >&2
    exit 1
  fi
  grep -q 'ERRORS \[\]' "results/logs/$(basename "$f" .js).log" || { echo "[FAIL] $f reported page errors" >&2; exit 1; }
done
# RED driver: runR7-red.js is a diagnostic, not a green gate — it exits non-zero by
# design when the baseline reproduces a defect. In the fixed tree it must report 0.
# It prints "RED SUMMARY{...}" instead of the ERRORS marker, so run it explicitly here
# and check both its exit status and its reproduced count.
echo "=== runR7-red.js"
node cdp.js runR7-red.js | tee "results/logs/runR7-red.log"
if [ "${PIPESTATUS[0]}" != "0" ]; then
  echo "[FAIL] runR7-red.js exited non-zero" >&2
  exit 1
fi
grep -q '"reproduced":0' "results/logs/runR7-red.log" || { echo "[FAIL] runR7-red.js still reproduces on the fixed tree" >&2; exit 1; }
