//
//  SidebarMenu.swift
//  QuickDraw
//
//  Created by Kii on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

enum SidebarMenu: String, CaseIterable {
//    case premium = "Premium"
    case settings = "Settings"
    case about = "About"
    case close = "Close"

    // MARK: Item Title

    var title: String {
        switch self {
        case .settings:
            return Copy("sidebar.settings")
        case .about:
            return Copy("sidebar.about")
        case .close:
            return Copy("sidebar.close")
        }
    }

    // MARK: Item Image

    var icon: NSImage {
        switch self {
//        case .premium:
//            return NSImage(named: "iconLock")!
        case .settings:
            return NSImage(named: "iconSettings")!
        case .about:
            return NSImage(named: "iconAbout")!
        case .close:
            return NSImage(named: "iconCloseSetting")!
        }
    }
}
