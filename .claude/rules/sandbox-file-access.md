---
paths:
  - "ScreenDrawer/Helpers/**/*.swift"
  - "ScreenDrawer/**/*.entitlements"
  - "ScreenDrawer/Resources/Info.plist"
  - "ScreenDrawer/Dependencies/Persistence/**"
---

# Sandbox and file access

The app runs in the App Sandbox. The folder for screenshots and recordings is chosen by the user through `NSOpenPanel` and kept as a security-scoped bookmark (`Persistence.screenshotBookmark`, resolved in `Screenshotter`). Outside that folder the app can only write into its own container.

- Every write into the save folder must happen between `startAccessingSecurityScopedResource()` and `stopAccessingSecurityScopedResource()` on the same URL resolved from the bookmark. Without it the first run still works (right after the folder is chosen), but writes fail after the app restarts. The two most recent bug-fix PRs (#33, #34) were both this mistake.
- Synchronous work: put `defer { directory.stopAccessingSecurityScopedResource() }` right after `start…`, as `Screenshotter.capture(screen:to:named:rect:)` does.
- Asynchronous work (screen recording): keep access until the file is fully written (`stop()` or the finishing delegate callback) and call `stop…` on the same URL that `start…` was called on, as `ScreenRecorder` does.
- Always get the folder through `Screenshotter.shared.screenshotDirectory`; do not resolve the bookmark anywhere else. Today, a stale bookmark makes that getter return `nil` and the user has to choose the folder again. To improve that, change it inside the getter: recreate the bookmark from the URL just resolved and save it over `Persistence.screenshotBookmark`.
- Do not change `.entitlements` files, usage descriptions in `Info.plist`, or how screen-recording permission is requested (`CGPreflightScreenCaptureAccess`/`CGRequestScreenCaptureAccess`) without first reading `AppStore/Rejections/`. Every added entitlement has to be justified to App Review. If a change is needed, tell the user before making it.
- `ScreenDrawer.entitlements` (App Store) and `ScreenDrawerDebug.entitlements` (Debug) must grant the same permissions unless there is a clear debugging reason.
