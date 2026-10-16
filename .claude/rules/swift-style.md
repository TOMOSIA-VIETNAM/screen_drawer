---
paths:
  - "ScreenDrawer/**/*.swift"
  - "ScreenDrawer.xcodeproj/project.pbxproj"
---

# Swift style for Screen Draw

- **The deployment target is macOS 10.14.** Newer APIs (SF Symbols `NSImage(systemSymbolName:)` needs 11.0, `CGPreflightScreenCaptureAccess` needs 10.15, ...) must be wrapped in `if #available(macOS 1x, *)` with a fallback branch, as `InfoView` and `ScreenRecorder` do. No SwiftUI, Combine or Swift concurrency (async/await needs 10.15+).
- **Do not add dependencies** beyond HotKey without asking the user. The project deliberately avoids third-party libraries, tests included (plain XCTest).
- **Existing helpers**: build and configure views inline with `create { (v: NSTextField) in ... }`; use `die()` (fatalError with location) for impossible states; log with `Log(...)` and `LogError(...)` instead of `print`.
- **Header for new files**, following the recent ones:
  ```swift
  //
  //  FileName.swift
  //  ScreenDrawer
  //
  //  Copyright © <year> TOMOSIA. All rights reserved.
  //
  ```
  Do not rewrite the headers of existing files (original author Max Chuquimia).
- **New files must be added to `project.pbxproj`**: the project uses manual file references (`objectVersion = 54`), not synchronized folders. A new `.swift` file needs a `PBXFileReference`, a `PBXBuildFile`, an entry in the right `PBXGroup` and in the right target's `PBXSourcesBuildPhase`. If it is missing, the file is silently not compiled until something fails with "cannot find type".
- **Xib/storyboard**: `customModule="Screen_Draw"` on every custom class. When renaming a class or outlet, grep and update `.xib`/`.storyboard` too; otherwise the app crashes at runtime even though it builds.
- **Comments**: few, explaining why (`///` on properties and functions whose meaning is not obvious), as in `Persistence.swift`.
- **Testability**: keep decisions in internal functions or types that a unit test can call, and keep system calls (screen capture, panels, hotkeys) in thin wrappers around them.
- After changing code, build with the `build-check` skill, and run the unit tests with the `write-unit-tests` skill once the test target exists. Changed or new code is expected to stay at 100% line coverage.
