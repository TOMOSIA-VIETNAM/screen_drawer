//
//  WindowList.swift
//  ScreenDrawer
//
//  Created by kii on 18/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa
import Foundation

struct Window {
    let frame: CGRect
    let applicationName: String
    let windowNumber: Int

    init(frame: CGRect, applicationName: String, refNumber: Int) {
        self.frame = frame.flippedScreenBounds
        self.applicationName = applicationName
        windowNumber = refNumber
    }

    var isCapture: Bool {
        return applicationName.caseInsensitiveCompare("Capture") == .orderedSame
    }
}

struct WindowList {
    /// On-screen windows, as reported by the window server
    static func currentWindowInfo() -> [[String: Any]] {
        let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements, .optionOnScreenOnly)
        let windowsListInfo = CGWindowListCopyWindowInfo(options, CGMainDisplayID()) // current window
        return windowsListInfo as! [[String: Any]]
    }

    static func all(windowInfo infoList: [[String: Any]] = currentWindowInfo()) -> [Window] {
        return infoList
            .filter { $0["kCGWindowLayer"] as! Int == 0 }
            .map { Window(
                frame: CGRect(x: ($0["kCGWindowBounds"] as! [String: Any])["X"] as! CGFloat,
                              y: ($0["kCGWindowBounds"] as! [String: Any])["Y"] as! CGFloat,
                              width: ($0["kCGWindowBounds"] as! [String: Any])["Width"] as! CGFloat,
                              height: ($0["kCGWindowBounds"] as! [String: Any])["Height"] as! CGFloat),
                applicationName: $0["kCGWindowOwnerName"] as! String,
                refNumber: $0["kCGWindowNumber"] as! Int
            ) }
            .filter {$0.applicationName != "Screen Draw"}
    }

    static func window(at point: CGPoint, windowInfo: [[String: Any]] = currentWindowInfo()) -> Window? {
        // TODO: only if frontmost
        let list = all(windowInfo: windowInfo)
        return list.filter { $0.frame.contains(point) }.first
    }
}
