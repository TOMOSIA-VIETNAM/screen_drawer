---
name: build-check
description: Build Screen Draw with xcodebuild (scheme ScreenDrawer-Debug) and summarize errors/warnings as file:line. Use this skill after any change to Swift, xib, storyboard, project.pbxproj, entitlements or Copy.strings to prove the app still builds, and whenever the user says "build it", "check the build", "compile", "any errors?", "run xcodebuild", or before committing or opening a PR. A clean build is the minimum proof for a change; run the unit tests too (write-unit-tests) once a test target exists.
---

# Build check for Screen Draw

A clean Debug build is the smallest proof that a change did not break the app. The goal of this skill is to build, then report only the lines that matter, without dumping thousands of log lines into the conversation.

## Steps

1. **Build Debug**, saving the log to the scratchpad (or `/tmp` when there is none):
   ```bash
   xcodebuild -project ScreenDrawer.xcodeproj -scheme ScreenDrawer-Debug \
     -configuration Debug -derivedDataPath build/DerivedData \
     build > "$LOG" 2>&1; echo "exit=$?"
   ```
   `build/DerivedData` is the folder the repo already uses (it holds the HotKey checkout), so reusing it avoids downloading the SwiftPM package again. If package resolution fails, run once with `-resolvePackageDependencies` and build again.

2. **Filter the result** instead of reading the whole log:
   ```bash
   grep -E "error:|warning:|\*\* BUILD (SUCCEEDED|FAILED) \*\*" "$LOG" \
     | grep -v "/SourcePackages/" | sort -u | head -60
   ```
   Warnings under `SourcePackages/` come from HotKey, not from this project, so drop them.

3. **If there are errors**: read the exact file:line, fix the root cause, build again. Common ones in this repo:
   - A new Swift file is not in the target. The project uses `objectVersion = 54` with manual file references, not synchronized folders. A new file needs a `PBXFileReference`, a `PBXBuildFile`, an entry in its `PBXGroup` and in the target's `PBXSourcesBuildPhase` in `project.pbxproj`. Adding it through Xcode is easiest; otherwise copy the entries of an existing file in the same folder.
   - An API newer than the deployment target (macOS 10.14) must be wrapped in `if #available(macOS 1x, *)`.
   - A renamed class or outlet still referenced by `customClass`/`customModule="Screen_Draw"` in a xib/storyboard: the build passes, but the app crashes at runtime. Grep the old name in `*.xib` and `*.storyboard`.

4. **If Copy.strings changed**, also run `.claude/skills/add-localized-string/scripts/check_strings.sh`. Syntax errors in `.strings` only show up in the resource copy step and are easy to miss.

5. **Report** briefly: `BUILD SUCCEEDED` or `FAILED`, the number of new errors and warnings, one line per error as `file:line: message`. Compare with warnings that already existed so old warnings are not blamed on the new change (`git stash` and rebuild if you need a baseline).

## Release builds

The App Store scheme is `ScreenDrawer-AppStore`. `build.sh` still calls the old `QuickDraw-AppStore` scheme, which no longer exists, so do not use it. Archiving and releasing are covered by the `release-app` skill.
