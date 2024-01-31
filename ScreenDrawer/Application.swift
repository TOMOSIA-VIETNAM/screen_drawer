//
//  Application.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 29/8/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

@objc(CustomApplication)
final class CustomApplication: NSApplication {
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            if event.modifierFlags.contains(.command) {
                if event.charactersIgnoringModifiers == "c" {
                    NotificationCenter.copyButtonPressed.send()
                } else if event.charactersIgnoringModifiers == "h" {
                    AppDelegate.shared.onClickShowSreenDraw()
                } else if event.charactersIgnoringModifiers == "q" {
                    AppDelegate.shared.onClickQuit()
                } else if event.charactersIgnoringModifiers == "," {
                    AppDelegate.shared.onClickPreferences()
                }
            }
        }

        super.sendEvent(event)
    }
}
