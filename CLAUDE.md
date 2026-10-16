# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Screen Draw (fork of "QuickDraw" by Max Chuquimia, bundle id `com.tomosia.ScreenDraw`) is a sandboxed macOS menu-bar app (AppKit, Swift 5, deployment target 10.14) for drawing arrows, lines, rectangles, circles and text over the screen, plus taking screenshots and screen recordings. The Swift module name is `Screen_Draw` (used as `customModule` in the storyboard/xibs).

## Build & run

- Open `ScreenDrawer.xcodeproj` in Xcode. Schemes: `ScreenDrawer-Debug` (uses `ScreenDrawerDebug.entitlements`) and `ScreenDrawer-AppStore` (uses `ScreenDrawer.entitlements`).
- CLI build: `xcodebuild -project ScreenDrawer.xcodeproj -scheme ScreenDrawer-Debug build`
- `build.sh` archives with scheme `QuickDraw-AppStore`, which no longer exists — use `-scheme ScreenDrawer-AppStore` instead.
- Only dependency: SwiftPM package `HotKey` (soffes/HotKey) for global hotkeys.
- There is no test target and no linter configured.

## Architecture

**App lifecycle.** `Info.plist` sets `LSUIElement` (no Dock icon) and `NSPrincipalClass = CustomApplication` (`Application.swift`), which intercepts ⌘C/⌘H/⌘Q/⌘, in `sendEvent` before the responder chain. `AppDelegate` builds the status-bar menu and registers global hotkeys: ⌥Tab toggles the app (show/hide), ⌥R toggles screen recording. The UI comes from `Resources/Base.lproj/Main.storyboard`: `MainWindowController` (floating, stationary window) → `TransparentWindow` → `DrawingViewController`; the settings sidebar (`MenuSplitViewController`, `SidebarViewController`) is instantiated from the storyboard by identifier and embedded in the canvas.

**MVVM with a custom, dependency-free binding system** (`Dependencies/`):
- `Handler<T>`: event stream; watchers are held weakly keyed by a `deallocator` object.
- `Watchable<T>`: `Handler` with a current `value`; emits on set and immediately on subscribe. Call `.update()` after mutating a reference-type value in place (e.g. `drawings.update()`).
- `Watcher` protocol + `weak(Function.method)` + `+=` operator bind methods without retain cycles: `model.drawings += canvas.weak(DrawingView.redraw(renderables:))`. `+=` delivers on the subscribing thread's queue.
- `Delegate<Args, Return>`: single-closure callback with a default return value.
- App-wide events are static `Handler<Void>`s on `NotificationCenter` (`NotificationCenter+Extension.swift`), e.g. `saveButtonPressed`, `recordButtonPressed` — not real `NSNotification`s.
- `create { ... }` builds and configures `NSObject` subclasses inline; `die()` is `fatalError` with location; `Log`/`LogError` are print wrappers.

**Drawing pipeline** (`Views/DrawingView/`):
- `DrawingViewController` forwards mouse/key events to `DrawingViewModel` and wires model `Watchable`s/`Handler`s to `DrawingView` methods in `viewDidLoad`.
- `DrawingViewModel` owns state (selected color/shape/action, brush width, `drawings: Watchable<[Renderable]>`, undo manager, per-screen `Cache`), handles keyboard shortcuts via `Constants/KeyCodes.swift`, and triggers screenshot/record.
- `Renderables/Renderable` is an `NSView` subclass wrapping an `NSBezierPath`; subclasses (`RenderableLine` also does arrows, `RenderableRect`, `RenderableCircle`, `RenderableText`) override `mouseMoved(to:)`/`pathToRender()`/`resize(rect:)`. `isModified` means "Shift held" (straight lines/squares). Rects and circles become resizable on double-click via the built-in `ResizeView` + `DotView` handles.
- Geometry helpers live in `Math/`.

**Screens.** `ScreenDaemon.shared` polls the mouse position every 0.3s while the app is active and publishes `currentScreen`; the window moves to that screen, and drawings are cached per `NSScreen`.

**Screenshots & recording** (`Helpers/`):
- `Screenshotter.shared` captures the screen (or a selected area via `ScreenshotAreaView`) to file or clipboard; it sends `configureForScreenshotHandler(true/false)` so the canvas hides its chrome during capture.
- `ScreenRecorder` uses `AVCaptureScreenInput` + `AVCaptureMovieFileOutput` and requests screen-capture permission (`CGPreflightScreenCaptureAccess`).
- The app is sandboxed: the save folder is chosen with `NSOpenPanel` and persisted as a security-scoped bookmark (`Persistence.screenshotBookmark`). Any file write into that folder must be wrapped in `startAccessingSecurityScopedResource()` / `stopAccessingSecurityScopedResource()` (the last two bug-fix PRs were about this).

**Persistence.** `Persistence` holds typed `Storable<T>` UserDefaults keys (prefix `qd.`), declared via string literal.

**Resources.** `Resources/Colors.swift`, `Images.swift`, `Copy/Copy.swift` (+ `Copy.strings`) wrap asset catalogs and strings; custom fonts in `Resources/Fonts` are used by the text tool (`Text/`, `Views/Components/Font/`).

`AppStore/` holds App Store screenshots, privacy policy, and past review rejections with responses (useful context before changing permissions or entitlements).
