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
    let shorcutsMenuItem = NSMenuItem()
    let changeSaveMenuItem = NSMenuItem()
    let preferencesMenuItem = NSMenuItem()
    let quitMenuItem = NSMenuItem()
    var isShowApp: Bool = false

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
            updateShowMenuItemShortcut(.toggleApp)
            GlobalShortcuts.shared.shortcutChanged += weak(Function.updateShowMenuItemShortcut)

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

    /// Shows the show/hide hotkey next to its menu item; the item does not handle the key itself, the global hotkey does
    private func updateShowMenuItemShortcut(_ action: GlobalShortcuts.Action) {
        guard action == .toggleApp else { return }
        let keyCombo = GlobalShortcuts.shared.keyCombo(for: .toggleApp)
        showMenuItem.keyEquivalent = keyCombo.key?.description.lowercased() ?? ""
        showMenuItem.keyEquivalentModifierMask = keyCombo.modifiers
    }

    @objc func onClickShowSreenDraw() {
        if isShowApp {
            NSApplication.shared.hide(self)
        } else {
            NSApplication.shared.activate(ignoringOtherApps: true)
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
