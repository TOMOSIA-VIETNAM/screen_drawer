---
name: release-app
description: Prepare a Screen Draw release for the Mac App Store: bump the version (MARKETING_VERSION) and build number (CURRENT_PROJECT_VERSION), update the README and shortcut tables, review entitlements/permissions against past App Review rejections, run the tests, and archive with the ScreenDrawer-AppStore scheme. Use this skill whenever the user says "bump the version", "release", "ship 2.x", "prepare a new version", "submit to the App Store", "archive", or "nâng version", even if they only want the version number changed.
---

# Releasing Screen Draw

## 1. Bump the version

The version lives in the target's build settings, not in `Info.plist` (the plist uses `$(MARKETING_VERSION)` and `$(CURRENT_PROJECT_VERSION)`). There are two configurations, Debug and Release, in `ScreenDrawer.xcodeproj/project.pbxproj`, and both must change:

```bash
grep -n "MARKETING_VERSION\|CURRENT_PROJECT_VERSION" ScreenDrawer.xcodeproj/project.pbxproj
sed -i '' 's/MARKETING_VERSION = <old>;/MARKETING_VERSION = <new>;/' ScreenDrawer.xcodeproj/project.pbxproj
```

- `MARKETING_VERSION`: the version users see (`2.0`, `2.1.0`). Ask the user if it is unclear whether this is a major, minor or patch release.
- `CURRENT_PROJECT_VERSION`: the build number. App Store Connect rejects a duplicate build number within the same version, so increase it every time the same version is uploaded again. For a new version it may stay, but increasing it is still the safer choice. Ask if unsure.
- The About pane shows `Version %@ (%@)` from these two values, so no strings need to change.

Grep again afterwards to confirm both lines changed.

## 2. Update the docs

- `README.md` (written in Vietnamese): the Features section and the shortcut table must match the code. The sources of truth are `ScreenDrawer/Constants/KeyCodes.swift`, `DrawingViewModel.keyDown`, `Application.swift` (⌘C/⌘H/⌘Q/⌘,), `AppDelegate` (global hotkeys ⌥⇥, ⌥R) and the `info.shortcut.*` keys in `Copy.strings`.
- The in-app shortcut panel (`InfoView`) uses `info.shortcut.*`. A new shortcut needs strings in all four languages (`add-localized-string` skill).

## 3. Review permissions and entitlements

The app is sandboxed. Before changing entitlements, `Info.plist` usage descriptions, or how permissions are requested (screen recording, choosing a folder), read `AppStore/Rejections/*.txt` and their `_response.txt` files: they record why Apple rejected earlier builds and how the team answered. Do not add an entitlement "just in case"; each one has to be justified to App Review.

Current entitlements (`ScreenDrawer/ScreenDrawer.entitlements`): `app-sandbox`, `files.bookmarks.app-scope`, `files.user-selected.read-write`.

## 4. Test, build and archive

Run the unit tests with the coverage gate (`write-unit-tests` skill, `scripts/run_tests.sh`) if the test target exists, build Debug (`build-check` skill), then archive:

```bash
xcodebuild -project ScreenDrawer.xcodeproj -scheme ScreenDrawer-AppStore \
  -configuration Release -archivePath build/ScreenDrawer.xcarchive archive
```

Do not use `build.sh`: it calls the `QuickDraw-AppStore` scheme, which no longer exists. Signing, exporting and uploading to App Store Connect are done by the user in Xcode Organizer, since they need the developer account and certificates. Do not upload yourself.

## 5. Commit

Make a separate commit for the version bump, e.g. `Bump version to 2.0`. Only commit, tag or push when the user asks.

## Checklist to report back

- [ ] `MARKETING_VERSION` changed in both Debug and Release
- [ ] `CURRENT_PROJECT_VERSION` (kept or increased, and why)
- [ ] README and shortcut tables match the code
- [ ] `check_strings.sh` OK
- [ ] Unit tests pass and the coverage gate is green (or the test target does not exist yet)
- [ ] Debug build clean, AppStore archive succeeded (or say which step was not run)
- [ ] Permission/entitlement changes (if any) checked against `AppStore/Rejections`
