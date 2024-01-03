//
//  SidebarMenu.swift
//  QuickDraw
//
//  Created by Kii on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

enum SidebarMenu: String, CaseIterable {
    // MARK: Item Title

    case premium = "Painter Premium"
    case shortscut = "Shortcuts"
    case settings = "Settings"
    case feedback = "Feedback"
    case about = "About TMS Painter"
    case hide = "Hide TMS Painter"
    case quit = "Quit TMS Painter"

    // MARK: Item Image

    var icon: NSImage {
        switch self {
        case .premium:
            return NSImage(named: "iconLock")!
        case .shortscut:
            return NSImage(named: "iconShortcuts")!
        case .settings:
            return NSImage(named: "iconSettings")!
        case .feedback:
            return NSImage(named: "iconFeedback")!
        case .about:
            return NSImage(named: "iconAbout")!
        case .hide:
            return NSImage(named: "iconHide")!
        case .quit:
            return NSImage(named: "iconQuit")!
        }
    }
}
