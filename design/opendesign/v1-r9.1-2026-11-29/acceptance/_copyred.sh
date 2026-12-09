#!/usr/bin/env bash
# copy the RED driver + the shared cases into a baseline tree and run them
set -euo pipefail
BASE="${1:?baseline dir}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$BASE/acceptance"
cp "$HERE/cdp.js" "$HERE/_redR8.js" "$HERE/runR8.js" "$BASE/acceptance/"
cd "$BASE/acceptance"
node cdp.js _redR8.js
