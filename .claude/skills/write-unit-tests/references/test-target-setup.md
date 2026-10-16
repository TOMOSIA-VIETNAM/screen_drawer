# Setting up the ScreenDrawerTests target

Read this only when `ScreenDrawerTests/` or the `ScreenDrawerTests` target does not exist yet
(`xcodebuild -list -project ScreenDrawer.xcodeproj` shows no test target). Do it once, build it,
commit it on its own, and then go back to writing tests.

## Facts about this project

| Thing | Value |
| --- | --- |
| App target (blueprint) | `ScreenDrawer` |
| Product | `Screen Draw.app` (this is also the coverage target name) |
| Swift module | `Screen_Draw`, so tests use `@testable import Screen_Draw` |
| Bundle id | `com.tomosia.ScreenDraw` |
| Scheme to test with | `ScreenDrawer-Debug` (its `<Testables>` is empty today) |
| `ENABLE_TESTABILITY` | already `YES` in Debug |
| Project format | `objectVersion = 54`, manual file references (no synchronized folders) |
| Tooling available | Xcode 16, Python 3. No `xcodeproj` gem, no XcodeGen. |

## Option A: let the user add it in Xcode (preferred)

Adding a target by hand-editing `project.pbxproj` is long and easy to get subtly wrong, so first
ask the user to do these steps in Xcode, then verify the result yourself:

1. File > New > Target… > macOS > **Unit Testing Bundle**.
2. Product Name `ScreenDrawerTests`, Language Swift, Project `ScreenDrawer`,
   **Target to be Tested: `ScreenDrawer`**. This sets `TEST_HOST` and `BUNDLE_LOADER` to the app.
3. In the new target's Build Settings set `MACOSX_DEPLOYMENT_TARGET` to the same value as the app
   target and `SWIFT_VERSION = 5.0`.
4. Product > Scheme > Edit Scheme… > `ScreenDrawer-Debug` > Test:
   - the `ScreenDrawerTests` testable is listed and enabled;
   - Options > **Code Coverage: on**, "Gather coverage for: some targets" > only `ScreenDrawer`.
     This keeps HotKey and the test files themselves out of the numbers.
   - Make sure the scheme stays **Shared** so the change lands in `xcshareddata/xcschemes/`.
5. Delete the template test file Xcode generates, or replace it with a real test.

## Option B: edit the project yourself

Only when the user asks you to. Copy the shape of an existing Xcode 16 unit-test target: you need
a `PBXNativeTarget` with `productType = "com.apple.product-type.bundle.unit-test"`, its
`PBXSourcesBuildPhase`, `PBXFrameworksBuildPhase`, `PBXResourcesBuildPhase`, an
`XCConfigurationList` with Debug and Release `XCBuildConfiguration`s containing
`TEST_HOST = "$(BUILT_PRODUCTS_DIR)/Screen Draw.app/Contents/MacOS/Screen Draw"`,
`BUNDLE_LOADER = "$(TEST_HOST)"`, `PRODUCT_BUNDLE_IDENTIFIER = com.tomosia.ScreenDrawTests`,
`GENERATE_INFOPLIST_FILE = YES`, a `PBXTargetDependency` + `PBXContainerItemProxy` on the app
target, a `PBXFileReference` for `ScreenDrawerTests.xctest` in the Products group, and a group for
`ScreenDrawerTests/`. Use fresh 24-hex-character ids that do not already occur in the file. Then add
a `<TestableReference>` to the Debug scheme's `<Testables>` and `codeCoverageEnabled = "YES"` plus
`onlyGenerateCoverageForSpecifiedTargets = "YES"` with a `<CodeCoverageTargets>` entry for
`ScreenDrawer` in `<TestAction>`.

Afterwards `xcodebuild -list` must show the target, and `run_tests.sh` must build and run.

## Every new test file

The project does not pick up files from disk on its own. Each new `ScreenDrawerTests/*.swift` file
needs a `PBXFileReference`, a `PBXBuildFile`, an entry in the `ScreenDrawerTests` group, and an entry
in the **test target's** `PBXSourcesBuildPhase` (never the app's). Copy the four entries of an
existing test file and give them new unique ids. A test file that is on disk but not in the
project simply never runs, and nothing warns you, so check `Executed N tests` goes up.

## Side effects of the test host

Tests run inside the real app process, so `AppDelegate.applicationDidFinishLaunching` runs first:
it hides the app, registers the global hotkeys ⌥Tab and ⌥R, and builds the status-bar menu.
`UserDefaults.standard` is the app's real defaults domain. Consequences:

- Tests that touch `Persistence`/`Storable` must save and restore the `qd.*` keys they change (see
  `testing-patterns.md`), or running tests overwrites the developer's own settings.
- If launch side effects get in the way, propose to the user a guard at the top of
  `applicationDidFinishLaunching` such as
  `if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }`.
  It changes production code, so ask first.

## Shared files to create with the target

- `ScreenDrawerTests/coverage-exclusions.txt`: copy `assets/coverage-exclusions.txt` from this
  skill and trim it to the files that are really not unit-testable (see the coverage policy in
  `SKILL.md`).
- `ScreenDrawerTests/Support/`: shared helpers (`PersistenceSandbox`, event factories). See
  `testing-patterns.md`.
