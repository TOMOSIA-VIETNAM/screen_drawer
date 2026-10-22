import Cocoa

final class TransparentWindow: NSWindow, Watcher {
    /// Click-through mode; replaceable before `awakeFromNib`, so tests do not have to change the app-wide state
    var isPassThrough: Watchable<Bool> = NotificationCenter.isPassThrough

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

        isPassThrough += weak(Function.update(passThrough:))

        guard let screen = NSScreen.main else { return }
        setFrame(screen.frame, display: true)
    }

    private func update(passThrough isOn: Bool) {
        ignoresMouseEvents = isOn
    }

}
