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

enum SidebarMenu: String, CaseIterable {
//    case premium = "Premium"
    case general = "General"
    case drawing = "Drawing"
    case effects = "Effects"
    case shortcuts = "Shortcuts"
    case about = "About"
    case close = "Close"

    /// The settings page this item shows, `nil` for the items that are not settings
    var settingPage: SettingViewController.Page? {
        switch self {
        case .general: return .general
        case .drawing: return .drawing
        case .effects: return .effects
        case .shortcuts: return .shortcuts
        case .about, .close: return nil
        }
    }

    // MARK: Item Title

    var title: String {
        switch self {
        case .general:
            return Copy("sidebar.general")
        case .drawing:
            return Copy("sidebar.drawing")
        case .effects:
            return Copy("sidebar.effects")
        case .shortcuts:
            return Copy("sidebar.shortcuts")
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
        case .general:
            return NSImage(named: "iconSettings")!
        case .drawing:
            return NSImage(named: "iconDrawing")!
        case .effects:
            return NSImage(named: "iconEffects")!
        case .shortcuts:
            return NSImage(named: "iconShortcuts")!
        case .about:
            return NSImage(named: "iconAbout")!
        case .close:
            return NSImage(named: "iconCloseSetting")!
        }
    }
}
