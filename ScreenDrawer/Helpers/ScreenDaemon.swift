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

final class ScreenDaemon {

    static let shared = ScreenDaemon()

    let currentScreen: Watchable<NSScreen?> = .init(nil)
    let screenChanged: Handler<(old: NSScreen?, new: NSScreen?)> = .init()

    private(set) var timer: Timer?
    init() { }

    func startTimer() {
        stopTimer()
        // Every x seconds, check the mouse position
        timer = Timer.scheduledTimer(timeInterval: 0.3, target: self, selector: #selector(timerFired), userInfo: nil, repeats: true)
        timerFired()
        Log("Started Timer")
    }

    func stopTimer() {
        guard timer?.isValid == true else { return }
        timer?.invalidate()
        Log("Stopped Timer")
    }

    @objc private func timerFired() {
        updateCurrentScreen(isAppActive: NSApplication.shared.isActive, mouseLocation: NSEvent.mouseLocation, screens: NSScreen.screens)
    }

    /// Publishes the screen under the mouse when it differs from `currentScreen`; does nothing while the app is inactive
    func updateCurrentScreen(isAppActive: Bool, mouseLocation: NSPoint, screens: [NSScreen]) {
        guard isAppActive else { return }

        let mouseScreen = ScreenDaemon.screen(containing: mouseLocation, in: screens)

        if currentScreen.value != mouseScreen {
            screenChanged.send((old: currentScreen.value, new: mouseScreen))
            currentScreen.value = mouseScreen
        }
    }

    static func screen(containing point: NSPoint, in screens: [NSScreen]) -> NSScreen? {
        screens.first { NSMouseInRect(point, $0.frame, false) }
    }

}
