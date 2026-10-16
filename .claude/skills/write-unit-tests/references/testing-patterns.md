# Testing patterns for Screen Draw

How to test each layer of this codebase with plain XCTest (no third-party test libraries; the
project deliberately has no dependencies beyond HotKey). Read the section for the layer you are
testing.

## Contents
1. Conventions
2. Pure logic: `Math/`, `Extensions/`, `Constants/`
3. Bindings: `Handler`, `Watchable`, `Delegate`, `Watcher.weak`
4. Persistence: `Storable` and `Persistence`
5. Renderables (`NSView` subclasses)
6. `DrawingViewModel`
7. View controllers, xib and storyboard views
8. Async code (`AsyncFunctions`, `DispatchQueue.background`)
9. Helpers that touch the system (`Screenshotter`, `ScreenDaemon`, notifications)
10. Making code testable without changing behavior

## 1. Conventions

- One test file per source file: `ScreenDrawer/Math/Line.swift` is tested by
  `ScreenDrawerTests/Math/LineTests.swift` with `final class LineTests: XCTestCase`. Mirroring the
  folders makes it obvious which files have no tests yet.
- Name tests `test_<unit>_<condition>_<expectedResult>`, e.g.
  `test_intersectionPoint_parallelLines_throws`.
- Arrange / act / assert, one behavior per test. Several assertions are fine when they describe
  one outcome.
- Header like the app's newer files:
  ```swift
  //
  //  LineTests.swift
  //  ScreenDrawerTests
  //
  //  Copyright © 2026 TOMOSIA. All rights reserved.
  //

  import XCTest
  @testable import Screen_Draw
  ```
- Geometry uses `CGFloat`; compare with `XCTAssertEqual(a, b, accuracy: 0.0001)`, and for points
  compare `x` and `y` separately (or add a small `assertEqual(_ p: CGPoint, _ q: CGPoint)` helper
  in `ScreenDrawerTests/Support/`).
- Tests must not depend on order, on the developer's settings, on the number of screens attached,
  or on a save folder having been chosen.

## 2. Pure logic

Easiest 100%: call the function, assert the result. Enumerate every branch from the source, not
from the happy path. Example for `Math.Line.intersectionPoint(with:)`:

| Case | Expected |
| --- | --- |
| crossing segments | the crossing point |
| parallel (`distance == 0`) | throws |
| `u < 0`, `u > 1` | throws |
| `v < 0`, `v > 1` | throws |
| touching exactly at an end (`u == 0` / `u == 1`) | the end point (boundary) |

Do the same for `NSRect.from(start:diagonallyOpposite:)` with the end point in each of the four
quadrants relative to the start, and for formatters (`Date.as(_:)`) with a fixed `Date` and locale.

## 3. Bindings

`Handler.send` calls watchers synchronously on the sending thread, so no expectations are needed.

```swift
func test_watchable_subscribe_deliversCurrentValueImmediately() {
    let watchable = Watchable(1)
    let owner = NSObject()
    var received: [Int] = []
    watchable.value(owner) { received.append($0) }
    watchable.value = 2
    XCTAssertEqual(received, [1, 2])
}

func test_handler_deallocatedOwner_stopsReceiving() {
    let handler = Handler<Int>()
    var owner: NSObject? = NSObject()
    var count = 0
    handler.value(owner) { _ in count += 1 }
    owner = nil
    handler.send(1)
    XCTAssertEqual(count, 0)
}
```

Also cover: `value(nil, …)` is ignored; `Watchable.update()` re-sends the same value;
`Watchable.send(_:)` sets `value`; `Handler<Void>.send()`; `Delegate.execute` returns the closure's
value, and returns the default when the closure throws (use `Watcher.weak` on a deallocated object
to produce `WatcherError.nilSelf`). For `+=` and `weak(...)`, define a tiny
`final class Probe: Watcher { var calls = 0; func hit() { calls += 1 } }` in the test file.

## 4. Persistence

`Storable` writes to `UserDefaults.standard`, which in the test host is the app's real defaults.
Wrap every test that touches it so the developer's settings survive the run:

```swift
/// Saves the given `qd.*` keys before a test and restores them afterwards.
final class PersistenceSandbox {
    private let defaults = UserDefaults.standard
    private var saved: [String: Any?] = [:]

    init(keys: [String]) {
        keys.forEach { saved[$0] = defaults.object(forKey: $0) }
        keys.forEach { defaults.removeObject(forKey: $0) }
    }

    func restore() {
        for (key, value) in saved {
            if let value = value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
    }
}
```

Create it in `setUp()` with the keys the test touches and call `restore()` in `tearDown()`.
Use test-only keys such as `"qd.test.string"` for generic `Storable<T>` tests (String, Bool, Int,
CGFloat, Data, Array round-trips, wrong stored type returns `nil`, setting `nil` removes).
For the computed preferences (`preferredFilenamePrefix`, `preferredTextSize`,
`preferredFontFamily`) cover: no value → default, valid value, and the sanitising branches
(`/` and `:` replaced, whitespace-only → default, unknown font family → default).

## 5. Renderables

`Renderable` subclasses are `NSView`s and work without a window. Construct them directly
(`RenderableLine(origin:isArrow:)`, …), drive them with `mouseMoved(to:)`, `translate(by:)`,
`resize(rect:)`, and assert on observable results: `frame`, `pathToRender().bounds`,
`intersects(point:)`, `isModified` (Shift) behaviour giving straight lines / squares / circles.
Do not assert on private layout constants; assert on what the user would see (bounds, hit
testing, resize handles hidden or shown via `hiddenResizeView`).

## 6. DrawingViewModel

`DrawingViewModel(undoManager:cache:)` already takes its collaborators, so inject a fresh
`UndoManager` and `Cache`. Mouse handlers return early while `view` is `nil`, which is one branch;
for the others you need a real `DrawingView`. It only has `init(coder:)`, so load it from the
storyboard:

```swift
let storyboard = NSStoryboard(name: "Main", bundle: Bundle(for: DrawingViewModel.self))
let controller = storyboard.instantiateController(withIdentifier: "<DrawingViewController id>") as! DrawingViewController
_ = controller.view   // triggers viewDidLoad and the bindings
```

Look up the identifier in `ScreenDrawer/Resources/Base.lproj/Main.storyboard` (add a storyboard
identifier if there is none, which is a harmless change). Build events with AppKit factories:

```swift
func key(_ code: Int, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0,
                     windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
                     isARepeat: false, keyCode: UInt16(code))!
}

func mouse(_ type: NSEvent.EventType, at point: CGPoint, clicks: Int = 1) -> NSEvent {
    NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: 0,
                       windowNumber: 0, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1)!
}
```

Cover every `KeyCodes` case in `keyDown` (colors 1–5, L/A/R/C/T, Escape twice, Backspace, Space
down/up, `/` with and without ⌥, an unhandled key, a repeated key that is ignored), mouse
down/drag/up creating, translating and resizing drawings, double-click on rect/circle vs line,
undo/redo through the injected `UndoManager`, and `canHandle(key:)`.

The view model subscribes to app-wide handlers (`NotificationCenter.saveButtonPressed`, …) and
`ScreenDaemon.shared`. Sending those handlers in a test reaches every live view model, including
the one in the host app's own window. Prefer calling the view model's method directly, and only
send the global handler when the binding itself is what you are testing.

## 7. View controllers and views from xib/storyboard

Instantiate from the nib/storyboard (`NSViewController(nibName:bundle:)` subclasses, or
`NSStoryboard.instantiateController`), access `.view` to run `viewDidLoad`, then call the action
methods (`@IBAction`s, target/action selectors) directly and assert on model or label state.
Localised text: assert against `Copy("key")`, never against a hard-coded English string, so the
test passes in every locale.

## 8. Async code

`AsyncFunctions.async` hops to `DispatchQueue.background` and `main` to the main queue, each
unless already there. Cover both branches: call from the main thread and wait with an
`XCTestExpectation`; then call again from inside `DispatchQueue.background.async { … }` to hit
the "already on that queue" branch. Keep timeouts short (1 s).

## 9. Helpers that touch the system

- `Screenshotter`: test file naming (`Persistence.preferredFilenamePrefix` + date), bookmark
  resolve (valid bookmark of a temp directory, stale, corrupt data → `nil`), and writing a PNG
  into a temporary directory created with `FileManager.default.temporaryDirectory`. Capturing the
  real screen needs screen-recording permission; that part is a candidate for extraction
  (section 10) or, failing that, an exclusion with a reason.
- `ScreenDaemon`: `startTimer`/`stopTimer` are observable through whether the timer is set;
  screen lookup by mouse position can be tested by extracting a pure
  `screen(containing point:, in screens:)` function.
- Notifications (`NSUserNotification`): test the content you build, not the delivery.

## 10. Making code testable without changing behavior

When a line cannot be reached from a test, the fix is usually a seam, not an exclusion:

- Extract the decision into a pure function or a small type (`internal`, so `@testable` sees it)
  and keep the system call as a thin wrapper.
- Inject a dependency with a default value that keeps current behaviour, the way
  `DrawingViewModel.init(undoManager: UndoManager = .init(), …)` does:
  `init(defaults: UserDefaults = .standard)`.
- Do not add `#if DEBUG` test hooks or `isTesting` flags to production code paths, and do not
  make things `public`/`open` just for tests.

Keep such refactors behavior-preserving, mention each one in your report, and build the app
(`build-check`) after them.
