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
import SwiftUI
import UserNotifications

@NSApplicationMain
final class AppDelegate: NSObject, NSApplicationDelegate, Watcher {
    let notificationDelegate = NotificationDelegate()
    lazy var recordingTimer = RecordingTimer(isRecording: ScreenRecorder.shared.isRecording)
    var statusBar: NSStatusBar!
    var statusBarItem: NSStatusItem!

    let showMenuItem = NSMenuItem()
    let passThroughMenuItem = NSMenuItem()
    let shorcutsMenuItem = NSMenuItem()
    let changeSaveMenuItem = NSMenuItem()
    let preferencesMenuItem = NSMenuItem()
    let quitMenuItem = NSMenuItem()
    var isShowApp: Bool = false
    /// The app in front before Screen Draw last came forward; click-through hands the keyboard back to it
    private var previousApp: NSRunningApplication?

    class var shared: AppDelegate {
        return NSApplication.shared.delegate as! AppDelegate
    }

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        // Unit tests run inside this app: skip hiding the app, global hotkeys and the status-bar menu.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        UNUserNotificationCenter.current().delegate = notificationDelegate
        NotificationDelegate.requestAuthorization()
        NSApplication.shared.hide(self)
        GlobalShortcuts.shared.start(handlers: [
            .toggleApp: { AppDelegate.shared.onClickShowSreenDraw() },
            .record: { NotificationCenter.recordButtonPressed.send() },
            .passThrough: { AppDelegate.shared.onClickPassThrough() },
        ])

        configStatusBarMenu()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        ScreenDaemon.shared.startTimer()
    }

    func applicationDidResignActive(_ notification: Notification) {
        ScreenDaemon.shared.stopTimer()
    }

    func applicationWillTerminate(_ aNotification: Notification) {
        // Insert code here to tear down your application
    }

    @IBAction func saveButtonPressed(_ sender: NSMenuItem) {
        NotificationCenter.saveButtonPressed.send()
    }

    // For some reason this doesn't work with the keyboard shortcut... responder chain issue?
    @IBAction func copyButtonPressed(_ sender: NSMenuItem) {
        NotificationCenter.copyButtonPressed.send()
    }
}

extension AppDelegate {
    func listInstalledFonts() {
        let fontFamilies = NSFontManager.shared.availableFontFamilies.sorted()
        for family in fontFamilies {
            print(family)
            let familyFonts = NSFontManager.shared.availableMembers(ofFontFamily: family)
            if let fonts = familyFonts {
                for font in fonts {
                    print("\t\(font)")
                }
            }
        }
    }

    func configStatusBarMenu() {
        statusBar = NSStatusBar()
        statusBarItem = statusBar.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem.button {
            let image = NSImage(named: "AppIcon")
            image?.size = .init(width: 20, height: 20)
            button.image = image
            button.imagePosition = .imageLeading
            // Fixed-width digits so the item does not jitter every second while recording
            button.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            recordingTimer.elapsedText += weak(Function.showRecordingTime)

            showMenuItem.title = Copy("statusMenu.show")
            showMenuItem.target = self
            showMenuItem.action = #selector(onClickShowSreenDraw)

            passThroughMenuItem.title = Copy("statusMenu.passThrough")
            passThroughMenuItem.target = self
            passThroughMenuItem.action = #selector(onClickPassThrough)
            NotificationCenter.isPassThrough += weak(Function.updatePassThroughMenuItem)

            GlobalShortcuts.Action.allCases.forEach(updateMenuItemShortcut)
            GlobalShortcuts.shared.shortcutChanged += weak(Function.updateMenuItemShortcut)

            shorcutsMenuItem.title = Copy("statusMenu.shortcuts")
            shorcutsMenuItem.target = self
            shorcutsMenuItem.action = #selector(onClickShortcut)

            changeSaveMenuItem.title = Copy("statusMenu.changeSaveFolder")
            changeSaveMenuItem.target = self
            changeSaveMenuItem.action = #selector(onClickChangeSaveFolder)

            preferencesMenuItem.title = Copy("statusMenu.preferences")
            preferencesMenuItem.target = self
            preferencesMenuItem.keyEquivalent = ","
            preferencesMenuItem.keyEquivalentModifierMask = .command
            preferencesMenuItem.action = #selector(onClickPreferences)

            quitMenuItem.title = Copy("statusMenu.quit")
            quitMenuItem.keyEquivalent = "q"
            quitMenuItem.keyEquivalentModifierMask = .command
            quitMenuItem.target = self
            quitMenuItem.action = #selector(onClickQuit)

            let mainMenu = NSMenu()
            mainMenu.addItem(showMenuItem)
            mainMenu.addItem(passThroughMenuItem)
            mainMenu.addItem(shorcutsMenuItem)
            mainMenu.addItem(preferencesMenuItem)
            mainMenu.addItem(quitMenuItem)

            statusBarItem.menu = mainMenu
        }
    }

    /// Shows the elapsed recording time next to the status bar icon, or only the icon when not recording
    private func showRecordingTime(_ text: String?) {
        statusBarItem.button?.title = text.map { " \($0)" } ?? ""
    }

    /// Shows a global hotkey next to its menu item; the item does not handle the key itself, the global hotkey does
    private func updateMenuItemShortcut(_ action: GlobalShortcuts.Action) {
        let menuItem: NSMenuItem
        switch action {
        case .toggleApp: menuItem = showMenuItem
        case .passThrough: menuItem = passThroughMenuItem
        case .record: return
        }
        let keyCombo = GlobalShortcuts.shared.keyCombo(for: action)
        menuItem.keyEquivalent = keyCombo.key?.description.lowercased() ?? ""
        menuItem.keyEquivalentModifierMask = keyCombo.modifiers
    }

    private func updatePassThroughMenuItem(_ isOn: Bool) {
        passThroughMenuItem.state = isOn ? .on : .off
    }

    /// Brings Screen Draw forward, remembering which app was in front so click-through can return to it
    private func activateScreenDraw() {
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost != NSRunningApplication.current {
            previousApp = frontmost
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    @objc func onClickShowSreenDraw() {
        if isShowApp {
            // Shown again later, the canvas takes clicks as usual
            NotificationCenter.isPassThrough.value = false
            NSApplication.shared.hide(self)
        } else {
            activateScreenDraw()
            NotificationCenter.selectScreenDrawNotification.send()
        }
        isShowApp.toggle()
        showMenuItem.title = isShowApp ? Copy("statusMenu.hide") : Copy("statusMenu.show")
    }

    /// Brings the drawing overlay to the front when it is hidden, so menu actions targeting it are visible.
    private func showScreenDrawIfNeeded() {
        if !isShowApp {
            onClickShowSreenDraw()
        }
    }

    /// Same as choosing Hide Screen Draw in the status bar menu
    func hideScreenDraw() {
        if isShowApp {
            onClickShowSreenDraw()
        }
    }

    /// Turns click-through on (showing Screen Draw first if needed) or off, which makes the canvas drawable again
    @objc func onClickPassThrough() {
        if NotificationCenter.isPassThrough.value {
            NotificationCenter.isPassThrough.value = false
            activateScreenDraw()
            NotificationCenter.selectScreenDrawNotification.send()
        } else {
            showScreenDrawIfNeeded()
            NotificationCenter.isPassThrough.value = true
            // Keys go back to the app the user was working in, not only clicks
            if let previousApp = previousApp, !previousApp.isTerminated {
                previousApp.activate(options: [])
            } else {
                NSApplication.shared.deactivate()
            }
        }
    }

    @objc func onClickShortcut() {
        showScreenDrawIfNeeded()
        NotificationCenter.selectShorcutsNotification.send()
    }

    @objc func onClickChangeSaveFolder() {
        Screenshotter.shared.showLocationPicker()
    }

    @objc func onClickPreferences() {
        showScreenDrawIfNeeded()
        NotificationCenter.selectPrefercentsNotification.send()
    }

    @objc func onClickQuit() {
        NSApplication.shared.terminate(nil)
    }
}
