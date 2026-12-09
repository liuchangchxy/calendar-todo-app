#!/bin/bash
# Checks that Linux build bundle doesn't require GLIBC > 2.35.
#
#   tool/check_glibc_version.sh [--require] [path/to/bundle]
#   tool/check_glibc_version.sh --selftest
#
# Without --require, a missing readelf or bundle directory prints SKIP and exits 0,
# so local runs on machines without binutils stay friendly. CI passes --require,
# where "the environment cannot check anything" must fail instead of passing green.
# Default bundle path: build/linux/x64/debug/bundle/

set -euo pipefail

max_ver="2.35"
bundle_dir=""
require=0
selftest=0

usage() {
  cat <<'USAGE'
Usage:
  tool/check_glibc_version.sh [--require] [path/to/bundle]
  tool/check_glibc_version.sh --selftest

  --require   fail (exit 1) if readelf or the bundle directory is missing
  --selftest  prove --require fails closed and the default still skips
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --require) require=1; shift ;;
    --selftest) selftest=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; break ;;
    -*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) bundle_dir="$1"; shift ;;
  esac
done
bundle_dir="${bundle_dir:-build/linux/x64/debug/bundle}"

run_selftest() {
  local script bash_bin tmp nobin missing fail=0 rc
  script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  bash_bin="${BASH:-/bin/bash}"
  tmp="$(mktemp -d)"
  trap "rm -rf '$tmp'" EXIT
  nobin="$tmp/no-bin"
  missing="$tmp/does-not-exist"
  mkdir -p "$nobin"
  # A stub readelf so the missing-bundle cases reach the bundle check even on a
  # machine without binutils; its presence is all those cases depend on.
  printf '#!/bin/sh\nexit 0\n' > "$tmp/readelf"
  chmod +x "$tmp/readelf"

  # --require + missing bundle -> non-zero
  rc=0
  PATH="$tmp:$PATH" "$bash_bin" "$script" --require "$missing" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "SELFTEST FAIL: --require with a missing bundle dir exited 0"
    fail=1
  fi

  # --require + missing readelf -> non-zero
  rc=0
  PATH="$nobin" "$bash_bin" "$script" --require "$missing" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    echo "SELFTEST FAIL: --require with readelf missing exited 0"
    fail=1
  fi

  # no flag + missing bundle -> zero (local friendliness preserved)
  rc=0
  PATH="$tmp:$PATH" "$bash_bin" "$script" "$missing" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "SELFTEST FAIL: default mode with a missing bundle dir exited $rc, want 0"
    fail=1
  fi

  if [ "$fail" -eq 1 ]; then
    exit 1
  fi
  echo "SELFTEST OK: --require fails closed, default still skips"
}

if [ "$selftest" -eq 1 ]; then
  run_selftest
  exit 0
fi

if ! command -v readelf &>/dev/null; then
  if [ "$require" -eq 1 ]; then
    echo "FAIL: readelf not found (install binutils); --require demands a real check" >&2
    exit 1
  fi
  echo "SKIP: readelf not found (install binutils)"
  exit 0
fi

if [ ! -d "$bundle_dir" ]; then
  if [ "$require" -eq 1 ]; then
    echo "FAIL: bundle dir not found: $bundle_dir; --require demands a real check" >&2
    exit 1
  fi
  echo "SKIP: bundle dir not found: $bundle_dir"
  exit 0
fi

echo "::group::GLIBC version check"
echo "Bundle:  $bundle_dir"
echo "Max GLIBC: $max_ver"
echo ""

fail=0
while IFS= read -r -d '' f; do
  readelf -h "$f" &>/dev/null || continue
  while IFS= read -r ver; do
    higher=$(printf '%s\n' "$ver" "$max_ver" | sort -V | tail -n1)
    if [ "$higher" = "$ver" ] && [ "$ver" != "$max_ver" ]; then
      echo "FAIL: $(basename "$f") requires GLIBC_$ver (max: $max_ver)"
      fail=1
    fi
  done < <(readelf -V "$f" 2>/dev/null | grep -oP 'GLIBC_\K[0-9]+\.[0-9]+' | sort -Vu)
done < <(find "$bundle_dir" -type f \( -name '*.so' -o -executable \) -print0 2>/dev/null)

echo ""
if [ "$fail" -eq 1 ]; then
  echo "❌ FAILED — some files exceed GLIBC_$max_ver"
  echo "::endgroup::"
  exit 1
fi
echo "✅ All GLIBC requirements ≤ $max_ver"
echo "::endgroup::"
