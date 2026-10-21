import Cocoa

final class TransparentWindow: NSWindow, Watcher {

    override func awakeFromNib() {
        super.awakeFromNib()

        backgroundColor = NSColor.white.withAlphaComponent(0.01)
        isOpaque = false
        isMovable = false

        toolbar?.allowsUserCustomization = false
        toolbar?.allowsExtensionItems = false

        toolbar?.items.forEach({ (item) in
            item.menuFormRepresentation = nil
        })

        guard let screen = NSScreen.main else { return }
        setFrame(screen.frame, display: true)
    }

}
