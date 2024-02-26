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

//    case premium = "Premium"
    case settings = "Settings"
    case close = "Close"

    // MARK: Item Image

    var icon: NSImage {
        switch self {
//        case .premium:
//            return NSImage(named: "iconLock")!
        case .settings:
            return NSImage(named: "iconSettings")!
        case .close:
            return NSImage(named: "iconCloseSetting")!
        }
    }
}
