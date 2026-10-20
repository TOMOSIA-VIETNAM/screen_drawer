---
name: write-unit-tests
description: Write XCTest unit tests for the Screen Draw macOS app and drive line coverage of the app target to 100%, enforced per file by a bundled coverage gate. Use this skill whenever the user asks to add, write, generate or fix unit tests, raise or check test coverage, "make coverage 100%", test a specific Swift file/class/function (Math, bindings, Persistence, Renderables, DrawingViewModel, Screenshotter...), set up the ScreenDrawerTests target, or wants proof that a change is covered by tests, even if they only say "test this" or "viết test".
---

# Writing unit tests for Screen Draw

The goal is not "some tests". It is **100% line coverage of every in-scope Swift file of the app
target**, where each covered line is executed by a test that asserts on behavior. The gate is
`scripts/coverage_check.py`, which fails if any in-scope file is below 100%.

Paths below are relative to this skill's directory (`.claude/skills/write-unit-tests/`) unless they
start with `ScreenDrawer`, `ScreenDrawerTests` or `build/`, which are relative to the repo root.

## 0. Make sure there is a test target

Run `xcodebuild -list -project ScreenDrawer.xcodeproj`. If there is no `ScreenDrawerTests` target,
read `references/test-target-setup.md` and set it up first. Nothing else in this skill works
without it, and the setup has project-specific traps (test host side effects, manual file
references, coverage limited to the app target).

## 1. Measure before writing

```bash
.claude/skills/write-unit-tests/scripts/run_tests.sh
```

It runs `xcodebuild test` with coverage on scheme `ScreenDrawer-Debug`, prints failing tests, then
runs the coverage gate, which lists every in-scope file below the threshold with its uncovered line
numbers. That list is your work queue. Start from it rather than from guesses. A file at 0% that
does not appear at all usually means it is not compiled into the app target.

When the user names one file or feature, still finish that file to 100%, then report the overall
number so they know where the project stands.

## 2. Write tests file by file

For each file in the queue:

1. **Read the source and list its behaviors and branches**: every `if`/`guard`/`switch` case,
   `??`, `&&`/`||` short-circuit, early `return`, `throw`, `catch`, optional chain and loop that can
   run zero times. xccov measures lines, not branches, so a line like `a ?? b` counts as covered
   when only one side ran. Covering both sides is still required. Write the matrix down first
   (inputs, then expected outcome), so the tests come from the code's decisions, not from the
   happy path.
2. **Pick the pattern for the layer** from `references/testing-patterns.md` (pure logic, bindings,
   Persistence, Renderables, `DrawingViewModel`, view controllers, async code, system helpers).
3. **Write the tests** in `ScreenDrawerTests/<same folder as source>/<File>Tests.swift` and
   register it by running `scripts/sync_test_files.py` from the repo root (it regenerates the test
   target's file entries in `project.pbxproj` from `ScreenDrawerTests/**/*.swift`). A file that is
   not registered silently never runs.
4. **Run just that class** while iterating:
   `scripts/run_tests.sh -only-testing:ScreenDrawerTests/LineTests` (subset runs skip the gate).
5. **Re-run the full gate** and repeat until the file reports no gap.

## 3. What counts as a good covered line

Coverage only proves a line ran. These rules make it also prove the line works:

- Every test asserts on an observable outcome (return value, state, emitted value, thrown error,
  file written). A test that calls code without asserting anything is padding: do not write it.
- Assert the specific value, not just non-nil or "did not crash".
- Exercise boundaries (0, 1, equal points, empty arrays, exactly-at-the-edge values) as well as
  typical values.
- Keep tests deterministic and isolated: no reliance on attached screens, real save folder, wall
  clock (inject or fix dates), test order, or the developer's preferences. Restore any
  `UserDefaults` keys you change (`PersistenceSandbox` in the patterns reference).
- Tests must pass on any machine and locale. Compare UI text against `Copy("key")`.

## 4. When a test exposes a bug

Write the test for the **correct** behavior, not for what the code does today. Encoding a bug
into a test makes the bug permanent. Then either fix it when the fix is small and clearly
intended (and say so), or ask the user and mark the test with
`XCTExpectFailure("<bug description>")` so the suite stays green and the bug stays visible.
Example already in the codebase: `Math.Line.midpoint` returns `(a - b) / 2`, which is half the
delta, not the midpoint between `a` and `b`. It currently has no callers, so ask whether to fix
it or delete it. Deleting dead code is a legitimate way to reach 100%, but only with the user's
agreement.

## 5. Coverage policy: what is in scope

In scope: **every Swift file compiled into `Screen Draw.app`**, minus the entries in
`ScreenDrawerTests/coverage-exclusions.txt`. The starting list is
`assets/coverage-exclusions.txt`.

The exclusions file is the pressure valve, so keep it honest:

- An exclusion is only for code that **cannot** run in a unit-test process: the
  `@NSApplicationMain` entry point, `NSApplication.sendEvent` routing, real screen capture or
  recording (needs TCC permission and hardware), modal panels (`NSOpenPanel.runModal`).
- "Hard to test" is not a reason. First try a seam: extract the decision logic into a pure
  internal function, or inject the dependency with a default argument
  (`references/testing-patterns.md` section 10). Exclude only the thin wrapper that is left, and
  prefer excluding a small extracted file over a big mixed one.
- Each line is `<repo-relative glob>  # <reason>`. The gate fails on entries without a reason and
  warns about stale entries that match no file.
- For a single line that can never run in a test process (an abstract member's `die()` that every
  subclass overrides, the `fatalError` inside `die()`, a private constant nothing reads), end the
  line with `// unreachable: <reason>` instead of excluding the whole file. Only never-run
  single-line functions/closures starting on that line are dropped; keep the marker rare and report
  every new one to the user.
- Never add to the exclusions file, or lower `MIN_COVERAGE`, just to get the gate green without
  telling the user. Any change to the exclusions file goes in your report with its reason.

## 6. Finish

Done means:

1. `scripts/run_tests.sh` ends with `PASS` and all tests succeed.
2. `build-check` (the app still builds, in case you added seams to production code).
3. Report to the user:
   - tests added (files, count) and the coverage numbers before and after;
   - any production-code changes made for testability, each one behavior-preserving;
   - bugs found (fixed, or marked `XCTExpectFailure`);
   - exclusions added or removed, with reasons;
   - anything not finished, stated plainly.

Do not commit unless the user asks.
