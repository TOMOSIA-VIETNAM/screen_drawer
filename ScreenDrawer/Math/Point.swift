import Cocoa

extension NSPoint {

    func offset(x: CGFloat = 0, y: CGFloat = 0) -> NSPoint {
        NSPoint(x: self.x + x, y: self.y + y)
    }

}
