---
paths:
  - "ScreenDrawerTests/**"
---

# Unit tests

Full workflow, patterns and the coverage gate are in the `write-unit-tests` skill. The essentials while editing test files:

- Plain XCTest only, `@testable import Screen_Draw`. One `<SourceFile>Tests.swift` per source file, in the folder that mirrors the source path.
- Every test asserts on an observable outcome. No tests that only execute lines to raise coverage.
- Tests are deterministic and isolated: restore any `qd.*` `UserDefaults` keys they change (the test host uses the app's real defaults), use temporary directories for files, and do not depend on attached screens, the chosen save folder, the clock or the locale (compare UI text with `Copy("key")`).
- A test describes correct behavior. If the code is wrong, fix it or mark the test with `XCTExpectFailure("<bug>")` and tell the user; never assert the buggy result.
- Register every new test file in the `ScreenDrawerTests` target with `.claude/skills/write-unit-tests/scripts/sync_test_files.py`, or it never runs.
- `ScreenDrawerTests/coverage-exclusions.txt` changes only with a reason on the same line and a mention to the user. Lowering the 100% threshold is not an option without the user's agreement.
