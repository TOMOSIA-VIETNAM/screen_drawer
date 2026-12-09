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
