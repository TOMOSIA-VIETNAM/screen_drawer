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

// https://gist.github.com/salexkidd/bcbea2372e92c6e5b04cbd7f48d9b204
extension NSScreen {

    public var displayID: CGDirectDisplayID {
        get {
            return deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! CGDirectDisplayID
        }
    }

    public var displayName: String? {
        get {
            NSScreen.displayName(in: NSScreen.displayInfos(matching: "IODisplayConnect"),
                                 vendor: CGDisplayVendorNumber(displayID),
                                 model: CGDisplayModelNumber(displayID),
                                 serial: CGDisplaySerialNumber(displayID))
        }
    }

    /// IOKit display info dictionaries of the registry entries of the given class
    static func displayInfos(matching serviceClass: String) -> [[String: AnyObject]] {
        var displayInfos: [[String: AnyObject]] = []
        var object : io_object_t
        var serialPortIterator = io_iterator_t()
        let matching = IOServiceMatching(serviceClass)

        let kernResult = IOServiceGetMatchingServices(kIOMasterPortDefault, matching, &serialPortIterator)
        if KERN_SUCCESS == kernResult && serialPortIterator != 0 {
            repeat {
                object = IOIteratorNext(serialPortIterator)
                displayInfos.append(IODisplayCreateInfoDictionary(object, UInt32(kIODisplayOnlyPreferredName)).takeRetainedValue() as NSDictionary as! [String:AnyObject])
            } while object != 0
        }
        IOObjectRelease(serialPortIterator)
        return displayInfos
    }

    /// Product name of the first IOKit display info dictionary describing the display with these numbers
    static func displayName(in displayInfos: [[String: AnyObject]], vendor: UInt32, model: UInt32, serial: UInt32) -> String? {
        for displayInfo in displayInfos {
            if  (displayInfo[kDisplayVendorID] as? UInt32 == vendor &&
                displayInfo[kDisplayProductID] as? UInt32 == model &&
                displayInfo[kDisplaySerialNumber] as? UInt32 ?? 0 == serial
                ) {
                if let productName = displayInfo["DisplayProductName"] as? [String:String],
                    let firstKey = Array(productName.keys).first {
                    return productName[firstKey]!
                }
            }
        }
        return nil
    }

    var dockHeight: CGFloat {
        visibleFrame.origin.y - frame.origin.y
    }

}
