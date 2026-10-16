#!/bin/bash
# Run the Screen Draw unit tests with code coverage, then enforce the coverage threshold.
# Usage (from the repo root): run_tests.sh [extra xcodebuild args, e.g. -only-testing:ScreenDrawerTests/LineTests]
# Env: MIN_COVERAGE (default 100), RESULT (default build/TestResults.xcresult)
set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
RESULT="${RESULT:-build/TestResults.xcresult}"
LOG="${LOG:-build/test.log}"
MIN_COVERAGE="${MIN_COVERAGE:-100}"

mkdir -p build
rm -rf "$RESULT"

xcodebuild test \
    -project ScreenDrawer.xcodeproj \
    -scheme ScreenDrawer-Debug \
    -destination 'platform=macOS' \
    -derivedDataPath build/DerivedData \
    -enableCodeCoverage YES \
    -resultBundlePath "$RESULT" \
    "$@" > "$LOG" 2>&1
test_status=$?

# Failing tests and compile errors, without the rest of the log
grep -E "error:|Test Case .* failed|\*\* TEST (SUCCEEDED|FAILED) \*\*|Executed [0-9]+ test" "$LOG" \
    | grep -v "/SourcePackages/" | sort -u | tail -40

if [ $test_status -ne 0 ]; then
    echo "xcodebuild test failed (exit $test_status). Full log: $LOG"
    exit $test_status
fi

if [ $# -gt 0 ]; then
    echo "Subset run ($*): skipping the coverage gate, run without arguments for the full check."
    exit 0
fi

python3 "$HERE/coverage_check.py" --xcresult "$RESULT" --min "$MIN_COVERAGE" \
    --exclusions ScreenDrawerTests/coverage-exclusions.txt --source-root .
