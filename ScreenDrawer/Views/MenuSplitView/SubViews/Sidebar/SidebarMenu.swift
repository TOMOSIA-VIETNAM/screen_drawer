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
