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
