// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import Cocoa
import HotKey

/// A button showing a key combination. Clicking it waits for the next combination pressed; Esc or a click cancels.
final class ShortcutRecorder: NSButton {
    var keyCombo: KeyCombo {
        didSet { updateTitle() }
    }

    /// Sent with the combination the user pressed
    let recorded: Handler<KeyCombo> = .init()
    /// Sent when waiting for a combination starts (`true`) or ends (`false`)
    let recordingChanged: Handler<Bool> = .init()

    private(set) var isRecording = false {
        didSet {
            guard isRecording != oldValue else { return }
            updateTitle()
            recordingChanged.send(isRecording)
        }
    }

    private var eventMonitor: Any?

    init(keyCombo: KeyCombo) {
        self.keyCombo = keyCombo
        super.init(frame: .zero)
        bezelStyle = .rounded
        target = self
        action = #selector(didClick)
        updateTitle()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die() // unreachable: built in code only
    }

    deinit {
        stopRecording()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            stopRecording()
        }
    }

    @objc private func didClick() {
        isRecording = true
        // A local monitor sees key presses before the canvas, its key equivalents or the text fields can act on them
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown, .rightMouseDown]) { [unowned self] event in
            // unowned: deinit removes the monitor
            self.handle(event)
        }
    }

    func stopRecording() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        isRecording = false
    }

    /// Returns the event when it should carry on to the app, `nil` when recording used it up
    func handle(_ event: NSEvent) -> NSEvent? {
        guard event.type == .keyDown else {
            // Clicking anywhere cancels. A click elsewhere still goes through; one on this button must not start recording again.
            stopRecording()
            let isOnSelf = event.window === window && bounds.contains(convert(event.locationInWindow, from: nil))
            return isOnSelf ? nil : event
        }

        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        if event.keyCode == Key.escape.carbonKeyCode, modifiers.isEmpty {
            stopRecording()
            return nil
        }

        // Without ⌥ or ⌃ the shortcut would take over ordinary typing or the standard ⌘ shortcuts in every app
        guard !modifiers.isDisjoint(with: [.option, .control]) else {
            NSSound.beep()
            return nil
        }

        stopRecording()
        recorded.send(KeyCombo(carbonKeyCode: UInt32(event.keyCode), carbonModifiers: modifiers.carbonFlags))
        return nil
    }

    private func updateTitle() {
        title = isRecording ? Copy("settings.shortcuts.recording") : keyCombo.description
    }
}
