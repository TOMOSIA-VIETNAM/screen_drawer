import Cocoa

final class InteractionDisabledView: NSView {

    override func hitTest(_ point: NSPoint) -> NSView? { return  nil }

}
