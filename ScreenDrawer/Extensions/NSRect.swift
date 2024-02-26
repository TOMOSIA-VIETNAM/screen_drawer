//
//  NSRect.swift
//  ScreenDrawer
//
//  Created by kii on 18/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import AppKit

extension NSRect {
    var flippedScreenBounds: NSRect {
        let screenHeight = NSScreen.screens.first?.frame.maxY ?? 0
        var flippedBounds = self
        flippedBounds.origin.y = screenHeight - maxY
        return flippedBounds
    }

    var flippedWitoutMenuScreenBounds: NSRect {
        let screenHeight = NSScreen.screens.first?.frame.maxY ?? 0
        var flippedBounds = self
        flippedBounds.origin.y = screenHeight - maxY + (NSApplication.shared.mainMenu?.menuBarHeight ?? 0)
        return flippedBounds
    }
}
