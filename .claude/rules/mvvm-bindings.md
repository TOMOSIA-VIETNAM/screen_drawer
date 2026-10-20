---
paths:
  - "ScreenDrawer/**/*.swift"
---

# MVVM and the in-house binding system

The app uses neither Combine nor RxSwift. State and events flow through the small types in `ScreenDrawer/Dependencies/`. New code uses these types so there are never two parallel mechanisms.

- **`Handler<T>`**: an event stream with no stored value. Emit with `send(value)` (or `send()` for `Handler<Void>`). Watchers are called synchronously on the sending thread.
- **`Watchable<T>`**: a `Handler` with a current `value`; it emits on assignment and immediately on subscription. When a reference-type value (an array of `Renderable`, an object) is mutated in place, call `.update()` afterwards, e.g. `drawings.update()`. Forgetting `.update()` means the UI does not redraw.
- **Subscribing**: `model.x += view.weak(View.method)` or, inside a class conforming to `Watcher`, `handler += weak(Function.method)`. `weak(...)` holds the observer weakly, so there is no retain cycle. Avoid subscribing closures like `{ self.… }` directly to a handler, since they hold `self` strongly.
- Subscribe UI from the main thread (usually in `viewDidLoad`).
- **App-wide events**: add `static let someEvent: Handler<Void> = .init()` to `NotificationCenter+Extension.swift`. These are not real `NSNotification`s; do not use `NotificationCenter.default.post` for internal events.
- **`Delegate<Args, Return>`**: a single-closure callback with a default return value, for when a component needs to ask a question (e.g. "do you handle this key?").
- **Roles**: `DrawingViewController` only forwards mouse/keyboard events to `DrawingViewModel` and wires bindings. Logic and state live in the view model. `DrawingView` only draws.
- **Settings**: add `static var name: Storable<T> = "qd.name"` to `Persistence`. Keep the `qd.` prefix so existing users keep their settings.
- **Dependencies**: give collaborators default-valued init parameters (as `DrawingViewModel.init(undoManager:cache:)` does) instead of reaching for singletons inside methods. It keeps call sites unchanged and lets unit tests inject fakes.
