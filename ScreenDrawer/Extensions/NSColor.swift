//
//  NSColor.swift
//  ScreenDrawer
//
//  Created by Mac on 27/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

extension NSColor {
    class func rgb(red: Int, green: Int, blue: Int) -> NSColor {
        return rgb(red: red, green: green, blue: blue, alpha: 1)
    }

    class func rgb(red: Int, green: Int, blue: Int, alpha: CGFloat) -> NSColor {
        return NSColor(red: CGFloat(red) / 255.0,
                       green: CGFloat(green) / 255.0,
                       blue: CGFloat(blue) / 255.0,
                       alpha: alpha)
    }

    class func hex(_ hex: String, alpha: CGFloat = 1.0) -> NSColor {
        let hexInt = NSColor.intFromHex(hex)
        let color = NSColor(red: CGFloat((hexInt & 0xFF0000) >> 16) / 255,
                            green: CGFloat((hexInt & 0xFF00) >> 8) / 255,
                            blue: CGFloat(hexInt & 0xFF) / 255,
                            alpha: alpha)
        return color
    }

    private class func intFromHex(_ hex: String) -> UInt32 {
        var hexInt: UInt32 = 0
        let scanner = Scanner(string: hex)
        scanner.charactersToBeSkipped = CharacterSet(charactersIn: "#")
        scanner.scanHexInt32(&hexInt)
        return hexInt
    }
}
