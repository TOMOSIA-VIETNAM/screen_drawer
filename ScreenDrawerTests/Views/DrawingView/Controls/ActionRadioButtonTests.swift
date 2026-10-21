import HotKey
import XCTest
@testable import Screen_Draw

final class ActionRadioButtonTests: XCTestCase {
    private typealias Action = DrawingViewModel.Action
    private let pulseKey = "recordingPulse"

    func test_setup_setsLocalizedToolTip_perAction() {
        let expected: [(Action, String?)] = [
            (.screenshot, Copy("toolbar.action.screenshot")),
            (.editBrush, Copy("toolbar.action.editBrush")),
            (.pickerColor, Copy("toolbar.action.pickerColor")),
            (.setting, Copy("toolbar.action.setting")),
            (.save, Copy("toolbar.action.save")),
            (.record, Copy("toolbar.action.record", "⌥R")),
            (.none, nil),
        ]
        for (action, toolTip) in expected {
            XCTAssertEqual(ActionRadioButton(item: action).toolTip, toolTip, "\(action)")
        }
    }

    func test_recordToolTip_followsChangedShortcut() {
        let sandbox = PersistenceSandbox(keys: ["qd.toggleAppShortcut", "qd.recordShortcut"])
        defer {
            sandbox.restore()
            GlobalShortcuts.shared.shortcutChanged.send(.record)
        }
        let button = ActionRadioButton(item: .record)

        // The shared instance has no handlers in the test host, so this registers no real hotkey
        GlobalShortcuts.shared.setKeyCombo(gControlOptionX, for: .record)

        XCTAssertEqual(button.toolTip, Copy("toolbar.action.record", "⌃⌥X"))
    }

    func test_setup_showsIcon_perAction() {
        let expected: [(Action, NSImage?)] = [
            (.screenshot, Image.Shape.screenshoot),
            (.editBrush, Image.Shape.editBrush),
            (.pickerColor, Image.Shape.pickerColor),
            (.setting, Image.Shape.setting),
            (.save, Image.Shape.save),
            (.record, Image.Shape.record),
            (.none, nil),
        ]
        for (action, icon) in expected {
            XCTAssertTrue(ActionRadioButton(item: action).imageView.image === icon, "\(action)")
        }
    }

    func test_notRecording_usesIconButtonFills() {
        let button = ActionRadioButton(item: .record)

        XCTAssertFalse(button.isRecording)
        XCTAssertEqual(button.normalFill, NSColor.white.withAlphaComponent(0.1))
        XCTAssertEqual(button.hoverFill, NSColor.white.withAlphaComponent(0.25))
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.white.withAlphaComponent(0.1).cgColor)
    }

    func test_recording_turnsIntoRedStopButton() {
        let button = ActionRadioButton(item: .record)

        button.isRecording = true

        XCTAssertTrue(button.imageView.image === Image.Shape.stopRecord)
        XCTAssertEqual(button.normalFill, .systemRed)
        XCTAssertEqual(button.hoverFill, NSColor.systemRed.withAlphaComponent(0.75))
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.systemRed.cgColor)
    }

    func test_recording_hover_usesLighterRed() {
        let button = ActionRadioButton(item: .record)
        button.isRecording = true

        button.radioState = .hover

        XCTAssertEqual(button.layer?.backgroundColor, NSColor.systemRed.withAlphaComponent(0.75).cgColor)
    }

    func test_stopRecording_restoresRecordIcon_andRemovesPulse() {
        let button = ActionRadioButton(item: .record)
        button.isRecording = true
        button.updatePulse(reduceMotion: false)
        XCTAssertNotNil(button.layer?.animation(forKey: pulseKey))

        button.isRecording = false

        XCTAssertTrue(button.imageView.image === Image.Shape.record)
        XCTAssertEqual(button.layer?.backgroundColor, NSColor.white.withAlphaComponent(0.1).cgColor)
        XCTAssertNil(button.layer?.animation(forKey: pulseKey))
    }

    func test_updatePulse_recording_motionAllowed_addsEndlessOpacityPulse() {
        let button = ActionRadioButton(item: .record)
        button.isRecording = true

        button.updatePulse(reduceMotion: false)

        let pulse = button.layer?.animation(forKey: pulseKey) as? CABasicAnimation
        XCTAssertEqual(pulse?.keyPath, "opacity")
        XCTAssertEqual(pulse?.fromValue as? Double, 1.0)
        XCTAssertEqual(pulse?.toValue as? Double, 0.55)
        XCTAssertEqual(pulse?.duration, 0.8)
        XCTAssertEqual(pulse?.autoreverses, true)
        XCTAssertEqual(pulse?.repeatCount, .infinity)
    }

    func test_updatePulse_recording_reduceMotion_removesPulse() {
        let button = ActionRadioButton(item: .record)
        button.isRecording = true
        button.updatePulse(reduceMotion: false)

        button.updatePulse(reduceMotion: true)

        XCTAssertNil(button.layer?.animation(forKey: pulseKey))
    }

    func test_updatePulse_notRecording_neverPulses() {
        let button = ActionRadioButton(item: .record)

        button.updatePulse(reduceMotion: false)

        XCTAssertNil(button.layer?.animation(forKey: pulseKey))
    }
}
