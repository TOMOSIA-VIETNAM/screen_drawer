import Foundation

/// Counts the elapsed time of the current screen recording, for the status bar item
final class RecordingTimer: Watcher {
    /// The elapsed time ("0:05", "1:02:03") while recording, `nil` when not recording
    let elapsedText: Watchable<String?> = .init(nil)
    private let now: () -> Date
    private var startDate: Date?
    private var timer: Timer?

    init(isRecording: Watchable<Bool>, now: @escaping () -> Date = Date.init) {
        self.now = now
        isRecording += weak(Function.recordingChanged(_:))
    }

    deinit {
        timer?.invalidate()
    }

    func recordingChanged(_ isRecording: Bool) {
        timer?.invalidate()
        timer = nil
        guard isRecording else {
            startDate = nil
            elapsedText.value = nil
            return
        }

        startDate = now()
        tick()
        // `.common` keeps the time running while the status bar menu is open
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func tick() {
        guard let startDate = startDate else { return }
        elapsedText.value = RecordingTimer.format(now().timeIntervalSince(startDate))
    }

    /// "m:ss" under an hour, "h:mm:ss" from then on
    static func format(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        let hours = seconds / 3600
        let minutes = seconds % 3600 / 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds % 60)
        }
        return String(format: "%d:%02d", minutes, seconds % 60)
    }
}
