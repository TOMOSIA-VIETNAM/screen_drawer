#!/usr/bin/env python3
"""Enforce line coverage for the Screen Draw app target from an Xcode .xcresult bundle.

Every Swift file of the app target that has executable lines must reach --min percent
line coverage, unless it matches an entry in the exclusions file. Each exclusion must
carry a reason, and exclusions that match no file are reported as stale.
A single line that can never run in a test process (an abstract member's `die()` trap that every
subclass overrides, `fatalError`) may end with `// unreachable: <reason>`; uncovered lines carrying
that marker are not counted. Markers without a reason fail the gate.

Usage:
  coverage_check.py --xcresult build/TestResults.xcresult \
      [--exclusions ScreenDrawerTests/coverage-exclusions.txt] [--min 100] \
      [--target "Screen Draw.app"] [--source-root .]
  coverage_check.py --report-json report.json ...   # use a saved `xccov --report --json`

Exit code 0 = every in-scope file meets the threshold, 1 = coverage gap, 2 = usage/tool error.
"""

import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys


def load_exclusions(path):
    """Read `<glob>  # reason` lines. Returns (list of (glob, reason), list of problems)."""
    entries, problems = [], []
    if not path or not os.path.exists(path):
        return entries, problems
    with open(path, encoding="utf-8") as f:
        for number, raw in enumerate(f, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            glob, _, reason = line.partition("#")
            glob, reason = glob.strip(), reason.strip()
            if not reason:
                problems.append(f"{path}:{number}: exclusion '{glob}' has no reason")
            entries.append((glob, reason))
    return entries, problems


def xccov(*args):
    result = subprocess.run(["xcrun", "xccov", "view", *args], capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit(f"xccov failed: {result.stderr.strip()}")
    return result.stdout


def uncovered_ranges(xcresult, path):
    """Line numbers executed 0 times, collapsed into 'a-b' ranges. Empty if unavailable."""
    if not xcresult:
        return ""
    output = subprocess.run(
        ["xcrun", "xccov", "view", "--archive", "--file", path, xcresult],
        capture_output=True, text=True,
    ).stdout
    lines = [int(m.group(1)) for m in re.finditer(r"^\s*(\d+):\s*0\b", output, re.MULTILINE)]
    ranges, start, prev = [], None, None
    for n in lines:
        if start is None:
            start = prev = n
        elif n == prev + 1:
            prev = n
        else:
            ranges.append((start, prev))
            start = prev = n
    if start is not None:
        ranges.append((start, prev))
    return ", ".join(str(a) if a == b else f"{a}-{b}" for a, b in ranges)


UNREACHABLE = re.compile(r"//\s*unreachable:\s*(\S.*)$")


def unreachable_lines(file, path):
    """Executable lines xccov counts on source lines that end with `// unreachable: <reason>` (e.g. an
    abstract `die()` that every subclass overrides) and that never ran. xccov counts one line per
    function or implicit closure starting on a line, so this drops every never-run single-line function
    entry that starts on a marked line. Returns (count, problems)."""
    if not os.path.exists(path):
        return 0, []
    with open(path, encoding="utf-8") as f:
        source = f.read().splitlines()
    count, problems = 0, []
    for number, text in enumerate(source, 1):
        if "// unreachable:" in text and not UNREACHABLE.search(text):
            problems.append(f"{path}:{number}: '// unreachable:' marker has no reason")
    for function in file.get("functions", []):
        number = function.get("lineNumber", 0)
        if (function.get("coveredLines", 0) == 0 and function.get("executableLines", 0) == 1
                and 0 < number <= len(source) and UNREACHABLE.search(source[number - 1])):
            count += 1
    return count, problems


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--xcresult", help="result bundle from `xcodebuild test -enableCodeCoverage YES`")
    source.add_argument("--report-json", help="saved output of `xcrun xccov view --report --json`")
    parser.add_argument("--exclusions", default="ScreenDrawerTests/coverage-exclusions.txt")
    parser.add_argument("--min", type=float, default=100.0, help="required line coverage percent per file")
    parser.add_argument("--target", default="Screen Draw.app", help="coverage target name to check")
    parser.add_argument("--source-root", default=".", help="repo root, used to make paths relative")
    args = parser.parse_args()

    if args.xcresult:
        report = json.loads(xccov("--report", "--json", args.xcresult))
    else:
        with open(args.report_json, encoding="utf-8") as f:
            report = json.load(f)

    targets = [t for t in report.get("targets", []) if t.get("name") == args.target]
    if not targets:
        names = ", ".join(t.get("name", "?") for t in report.get("targets", []))
        print(f"Target '{args.target}' not in coverage report (found: {names or 'none'}).", file=sys.stderr)
        print("Is code coverage enabled for the app target in the scheme's Test action?", file=sys.stderr)
        return 2

    exclusions, problems = load_exclusions(args.exclusions)
    used = set()
    root = os.path.realpath(args.source_root)
    gaps, checked, excluded, unreachable_total = [], 0, 0, 0
    total_covered = total_lines = 0

    for file in targets[0].get("files", []):
        executable = file.get("executableLines", 0)
        if executable == 0:
            continue
        path = file["path"]
        rel = os.path.relpath(os.path.realpath(path), root) if os.path.isabs(path) else path
        match = next((g for g, _ in exclusions if fnmatch.fnmatch(rel, g)), None)
        if match:
            used.add(match)
            excluded += 1
            continue
        checked += 1
        covered = file.get("coveredLines", 0)
        if covered < executable:
            marked, marker_problems = unreachable_lines(file, os.path.realpath(path))
            executable -= marked
            unreachable_total += marked
            problems.extend(marker_problems)
        total_covered += covered
        total_lines += executable
        percent = 100.0 * covered / executable if executable else 100.0
        if percent + 1e-9 < args.min:
            gaps.append((rel, path, covered, executable, percent))

    for glob, _ in exclusions:
        if glob not in used:
            problems.append(f"stale exclusion (matches no file with executable lines): {glob}")

    overall = 100.0 * total_covered / total_lines if total_lines else 100.0
    print(f"In scope: {checked} files, {total_covered}/{total_lines} lines ({overall:.2f}%). "
          f"Excluded: {excluded} files, {unreachable_total} '// unreachable:' lines. Required per file: {args.min:g}%.")

    for rel, path, covered, executable, percent in sorted(gaps, key=lambda g: g[4]):
        missing = uncovered_ranges(args.xcresult, path)
        print(f"  GAP {percent:6.2f}%  {covered}/{executable}  {rel}" + (f"  uncovered lines: {missing}" if missing else ""))
    for problem in problems:
        print(f"  WARN {problem}")

    unjustified = [p for p in problems if "has no reason" in p]
    if gaps or unjustified:
        print(f"FAIL: {len(gaps)} file(s) below {args.min:g}% line coverage, "
              f"{len(unjustified)} exclusion(s) without a reason.")
        return 1
    print("PASS: every in-scope file meets the coverage threshold.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
