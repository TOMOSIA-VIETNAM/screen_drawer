import AppKit

extension NSRect {
    var flippedScreenBounds: NSRect {
        flipped(screenFrame: NSScreen.screens.first?.frame)
    }

    var flippedWitoutMenuScreenBounds: NSRect {
        flipped(screenFrame: NSScreen.screens.first?.frame, menuBarHeight: NSApplication.shared.mainMenu?.menuBarHeight)
    }

    /// Converts between bottom-left (AppKit) and top-left (Quartz) origins relative to the primary screen
    /// (height 0 when there is none), moving the result down by `menuBarHeight`
    func flipped(screenFrame: NSRect?, menuBarHeight: CGFloat? = nil) -> NSRect {
        let screenHeight = screenFrame?.maxY ?? 0
        var flippedBounds = self
        flippedBounds.origin.y = screenHeight - maxY + (menuBarHeight ?? 0)
        return flippedBounds
    }
}
