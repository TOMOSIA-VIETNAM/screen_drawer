//
//  ScreenDaemon.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 1/4/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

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
