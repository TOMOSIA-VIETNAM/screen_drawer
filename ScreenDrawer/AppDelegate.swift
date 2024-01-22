//
//  AppDelegate.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

@NSApplicationMain
final class AppDelegate: NSObject, NSApplicationDelegate {
    let notificationDelegate = NotificationDelegate()
    var statusBar: NSStatusBar!
    var statusBarItem: NSStatusItem!

    func applicationDidFinishLaunching(_ aNotification: Notification) {
        NSUserNotificationCenter.default.delegate = notificationDelegate
        statusBar = NSStatusBar()
        statusBarItem = statusBar.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusBarItem.button {
            let image = NSImage(named: "AppIcon")
            image?.size = .init(width: 20, height: 20)
            button.image = image

            let showMenuItem = NSMenuItem()
            showMenuItem.title = "Show ScreenDraw"
            showMenuItem.target = self
            showMenuItem.action = #selector(selectAreaPressed)

            let shorcutsMenuItem = NSMenuItem()
            shorcutsMenuItem.title = "Show Shortcuts"
            shorcutsMenuItem.target = self
            shorcutsMenuItem.action = #selector(shorcutsPressed)

            let quitMenuItem = NSMenuItem()
            quitMenuItem.title = "Quit"
            quitMenuItem.target = self
            quitMenuItem.action = #selector(quit)

            let mainMenu = NSMenu()
            mainMenu.addItem(showMenuItem)
            mainMenu.addItem(shorcutsMenuItem)
            mainMenu.addItem(quitMenuItem)
            
            statusBarItem.menu = mainMenu
        }
    }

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

    @objc func selectAreaPressed() {
        NotificationCenter.selectAreaPressed.send()
    }

    @objc func quit() {
        NSRunningApplication.current.terminate()
    }

    @objc func shorcutsPressed() {
        NotificationCenter.shorcutsPressed.send()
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

    @IBAction func helpPressed(_ sender: NSMenuItem) {
//        NSWorkspace.shared.open(URL(string: "https://github.com/Jugale/quickdraw/issues")!)
    }
}
