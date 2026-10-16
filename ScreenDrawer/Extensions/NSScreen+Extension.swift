//
//  NSScreen+Extension.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 3/4/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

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
