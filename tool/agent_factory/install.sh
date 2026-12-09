#!/usr/bin/env bash
# Install the DaySpark Agent Factory into the local T3 Code installation.
#
#   tool/agent_factory/install.sh            # install (symlink into ~/.t3/workflows)
#   tool/agent_factory/install.sh --check    # verify prerequisites only, change nothing
#
# The workflow source lives in this repository so it is reviewed and versioned
# like any other code. T3 Code loads it from the workflows folder of its T3 home
# (default ~/.t3, override with T3CODE_HOME). A symlink keeps the two in sync:
# editing the file here reloads the workflow on the running server.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
T3_HOME="${T3CODE_HOME:-$HOME/.t3}"
WORKFLOWS_DIR="$T3_HOME/workflows"
SOURCE="$REPO_ROOT/tool/agent_factory/workflows/factory.ts"
TARGET="$WORKFLOWS_DIR/factory.ts"
CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

fail() { echo "FAIL: $*" >&2; exit 1; }
note() { echo "  $*"; }

echo "Agent Factory install"
echo "  repo:       $REPO_ROOT"
echo "  T3 home:    $T3_HOME"

# 1. T3 Code desktop app and its CLI.
APP="/Applications/T3 Code (Beta).app/Contents/MacOS/T3 Code (Beta)"
[ -x "$APP" ] || fail "T3 Code (Beta) is not installed at $APP"
CLI="$T3_HOME/bin/t3"
[ -x "$CLI" ] || fail "t3 CLI wrapper missing at $CLI (open T3 Code once)"
note "T3 Code:   $("$CLI" --version 2>/dev/null || echo unknown)"

# 2. Workflows are a Labs feature and must be enabled on the running server.
SETTINGS="$T3_HOME/userdata/settings.json"
enable_workflows() {
  echo "Workflows are off. Turning them on is a Labs setting you can flip yourself"
  echo "in T3 Code → Settings → Labs → Workflows."
  if [ "${FACTORY_ENABLE_WORKFLOWS:-0}" = "1" ]; then
    echo "FACTORY_ENABLE_WORKFLOWS=1: setting workflowsEnabled=true in $SETTINGS"
    python3 - "$SETTINGS" <<'PY'
import json, os, sys
p = sys.argv[1]
d = json.load(open(p))
d["workflowsEnabled"] = True
tmp = p + ".factory-tmp"
json.dump(d, open(tmp, "w"), indent=1, ensure_ascii=False)
os.replace(tmp, p)
PY
    echo "  restart T3 Code for the server to pick it up, then re-run this script."
    exit 1
  fi
  fail "workflows are off. Enable Settings → Labs → Workflows (or re-run with FACTORY_ENABLE_WORKFLOWS=1)."
}
if ! "$CLI" workflow list >/dev/null 2>&1; then
  enable_workflows
fi
note "workflows: enabled"

# 3. The project must be registered in T3 Code (needed for issues/pullRequests).
#    INSTALL_PROJECT points at the registered checkout (defaults to FACTORY_PROJECT
#    or the repository root); it is not the worktree this script is run from.
# The first entry of `git worktree list` is the main checkout, which is what
# T3 Code registers; a worktree path is ambiguous when several projects share it.
MAIN_CHECKOUT="$(git -C "$REPO_ROOT" worktree list --porcelain | sed -n '1s/^worktree //p')"
INSTALL_PROJECT="${FACTORY_PROJECT:-${MAIN_CHECKOUT:-$REPO_ROOT}}"
if ! "$CLI" thread list --project "$INSTALL_PROJECT" >/dev/null 2>&1; then
  echo "FAIL: not a T3 Code project: $INSTALL_PROJECT" >&2
  echo "      Add it: t3 project add \"$INSTALL_PROJECT\"" >&2
  exit 1
fi
note "project:   $INSTALL_PROJECT"

# 4. Repository tools the workflows call.
command -v gh >/dev/null || fail "gh CLI not found"
gh auth status >/dev/null 2>&1 || fail "gh is not authenticated (run gh auth login)"
note "gh:        $(gh auth status 2>&1 | sed -n 's/.*account \([^ ]*\).*/\1/p' | head -1)"
command -v flutter >/dev/null || fail "flutter not found on PATH"
command -v dart >/dev/null || note "WARN: dart not found on PATH"

if [ "$CHECK_ONLY" = "1" ]; then
  echo "OK (check only; nothing changed)"
  exit 0
fi

# 5. Symlink the workflow source.
mkdir -p "$WORKFLOWS_DIR"
if [ -L "$TARGET" ] || [ -e "$TARGET" ]; then
  current="$(readlink "$TARGET" 2>/dev/null || echo "(regular file)")"
  if [ "$current" = "$SOURCE" ]; then
    note "already linked: $TARGET"
  else
    backup="$TARGET.bak-$(date +%Y%m%d%H%M%S)"
    mv "$TARGET" "$backup"
    note "moved existing $TARGET to $backup"
    ln -s "$SOURCE" "$TARGET"
    note "linked: $TARGET -> $SOURCE"
  fi
else
  ln -s "$SOURCE" "$TARGET"
  note "linked: $TARGET -> $SOURCE"
fi

# 6. Reload and confirm every workflow is registered. `workflow start` with an
#    empty payload either starts (and we cancel it) or reports a payload mismatch;
#    an unregistered name reports "No workflow named ... is registered."
touch "$TARGET"
sleep 4
missing=""
for name in factory-dispatch factory-issue factory-stats factory-selftest; do
  if [ "$name" = "factory-selftest" ]; then
    smoke_input='{"scheduledAt":"2000-01-01T00:00:00Z"}'
  else
    smoke_input='{}'
  fi
  out="$("$CLI" workflow start "$name" --key "install/smoke-$(date +%s)-$name" --input "$smoke_input" 2>&1 || true)"
  case "$out" in
    *"is not registered"*|*"No workflow named"*) missing="$missing $name" ;;
  esac
  # If it actually started, stop the smoke run so it does not sit in the lists.
  run="$(printf '%s\n' "$out" | sed -n 's/^\([0-9a-f]\{32\}\).*/\1/p' | head -1)"
  [ -n "$run" ] && "$CLI" workflow cancel "$run" --reason "install smoke test" >/dev/null 2>&1
done
if [ -n "$missing" ]; then
  fail "these workflows are not registered:$missing (see $T3_HOME/userdata/logs/server.trace.ndjson for loader errors)"
fi
note "registered: factory-dispatch factory-issue factory-stats factory-selftest"

# 7. The parsing selftest must pass; it needs no GitHub call.
sleep 2
selftest_run="$("$CLI" workflow list --json 2>/dev/null \
  | python3 -c 'import json,sys
runs=[r for r in json.load(sys.stdin) if r.get("workflow")=="factory-selftest"]
runs.sort(key=lambda r:r.get("startedAt") or "", reverse=True)
print(runs[0]["runId"] if runs else "")' 2>/dev/null || true)"
if [ -z "$selftest_run" ]; then
  fail "factory-selftest did not produce a run"
fi
# Give the run a moment to finish, then read its status.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  status="$("$CLI" workflow show "$selftest_run" --json 2>/dev/null \
    | python3 -c 'import json,sys;print(json.load(sys.stdin)["run"]["status"])' 2>/dev/null || echo unknown)"
  case "$status" in
    completed) break ;;
    paused|stopped|cancelled|failed) fail "factory-selftest ended as $status (run $selftest_run)" ;;
  esac
  sleep 1
done
[ "$status" = "completed" ] || fail "factory-selftest did not complete (last status: $status)"
note "selftest:  passed"

cat <<'EOF'

Installed. The factory runs on its own:
  - factory-dispatch  every 5 minutes, claims `agent-ready` issues
  - factory-issue     per issue, implement -> verify -> PR -> CI -> human review
  - factory-stats     daily at 09:00, prints the effectiveness ledger

Operate it:
  t3 workflow list                                  # runs
  t3 workflow show <run>                            # steps, agent threads, failures
  t3 workflow questions                             # anything waiting on a human
  t3 workflow resume <run>                          # after fixing a paused step

Environment overrides (set before the server starts):
  FACTORY_PROJECT      repository path (default ~/Desktop/Code/dayspark)
  FACTORY_REPO         owner/name        (default liuchangchxy/dayspark)
  FACTORY_BASE_REF     base ref          (default origin/main)
  FACTORY_BASE_BRANCH  PR target branch  (default main)
  FACTORY_MODEL        model id          (default group/nas-deepseek[1m])
  FACTORY_DEV_LIMIT    concurrent dev agents (default 2)
  FACTORY_MAX_ATTEMPTS retries per issue (default 3)
  FACTORY_LEDGER_ISSUE issue number for the daily stats comment (default off)
EOF
