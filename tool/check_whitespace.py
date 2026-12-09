"""Check tracked text files for trailing whitespace and mixed line endings."""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

NUL = b"\x00"
CRLF = b"\r\n"
TRAILING_WHITESPACE = (b" ", b"\t")


def tracked_files() -> list[Path]:
    result = subprocess.run(
        ["git", "ls-files", "-z"],
        check=True,
        capture_output=True,
        encoding="utf-8",
        errors="replace",
    )
    return [Path(item) for item in result.stdout.split("\0") if item]


def sniff_violations(path: Path, data: bytes) -> list[str]:
    if NUL in data:
        return []
    issues: list[str] = []
    if path.name == "pubspec.lock" and b"\r" in data:
        issues.append(f"{path}: CRLF line endings found (LF required)")
    if CRLF in data and b"\n" in data.replace(CRLF, b""):
        issues.append(f"{path}: mixed CRLF/LF line endings")
    for number, line in enumerate(data.splitlines(), 1):
        if line.endswith(TRAILING_WHITESPACE):
            issues.append(f"{path}:{number}: trailing whitespace")
    return issues


def violations(path: Path) -> list[str]:
    try:
        data = path.read_bytes()
    except OSError as exc:
        return [f"{path}: cannot read: {exc}"]
    return sniff_violations(path, data)


CASES: list[tuple[str, Path, bytes, list[str]]] = [
    ("trailing space line", Path("trailing.txt"), b"key: value \nnext: ok\n", ["trailing.txt:1: trailing whitespace"]),
    ("trailing tab line", Path("trailing.txt"), b"key: value\t\nnext: ok\n", ["trailing.txt:1: trailing whitespace"]),
    ("trailing space before CRLF", Path("trailing.txt"), b"crlf: value \r\nnext: ok\r\n", ["trailing.txt:1: trailing whitespace"]),
    ("mixed CRLF/LF file", Path("mixed.txt"), b"crlf line\r\nlf line\n", ["mixed.txt: mixed CRLF/LF line endings"]),
    ("pubspec.lock with CRLF", Path("pubspec.lock"), b"version: 1\r\n", ["pubspec.lock: CRLF line endings found (LF required)"]),
    (
        "pubspec.lock with mixed CRLF/LF",
        Path("pubspec.lock"),
        b"version: 1\r\nother: 2\n",
        ["pubspec.lock: CRLF line endings found (LF required)", "pubspec.lock: mixed CRLF/LF line endings"],
    ),
    ("clean file", Path("clean.txt"), b"first: ok\nsecond: ok\n", []),
    ("NUL bytes are skipped", Path("binary.bin"), b"header\x00trailing \x00\n", []),
]


def check_case(case: tuple[str, Path, bytes, list[str]]) -> list[str]:
    desc, path, data, expected = case
    actual = sniff_violations(path, data)
    if actual == expected:
        return []
    return [f"{desc}: expected {expected!r}, got {actual!r}"]


NEGATIVE_CONTROL: tuple[str, Path, bytes, list[str]] = (
    "negative control: expectation deliberately wrong",
    Path("clean.txt"),
    b"first: ok\n",
    ["clean.txt:1: trailing whitespace"],
)


def run_selftest() -> int:
    print("whitespace checker selftest")
    failures: list[str] = []
    passed = 0
    for case in CASES:
        problems = check_case(case)
        if problems:
            failures.extend(problems)
        else:
            passed += 1
            print(f"  [ok]   {case[0]}")

    if check_case(NEGATIVE_CONTROL):
        passed += 1
        print(f"  [ok]   {NEGATIVE_CONTROL[0]}")
    else:
        failures.append(f"{NEGATIVE_CONTROL[0]}: a mismatch was not reported, the compare is dead code")

    for problem in failures:
        print(f"  [FAIL] {problem}")
    total = len(CASES) + 1
    if failures:
        print(f"SELFTEST FAIL: {passed} of {total} cases agreed with their expectations")
        return 1
    print(f"SELFTEST OK: {total} cases checked ({len(CASES)} fixtures + 1 negative control)")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("paths", nargs="*", type=Path)
    parser.add_argument(
        "--selftest",
        action="store_true",
        help="run the checker against in-memory fixtures and prove it can fail",
    )
    args = parser.parse_args()
    if args.selftest:
        return run_selftest()
    paths = args.paths or tracked_files()
    problems = [problem for path in paths for problem in violations(path)]
    if problems:
        print("\n".join(problems))
        return 1
    print(f"Checked {len(paths)} text candidates: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
