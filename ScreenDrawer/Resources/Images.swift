//
//  Images.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 28/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

enum Image {
    enum Shape {
        static let line = #imageLiteral(resourceName: "iconLine")
        static let arrow = #imageLiteral(resourceName: "iconArrow")
        static let lineModified = #imageLiteral(resourceName: "iconLineModified")
        static let arrowModified = #imageLiteral(resourceName: "iconArrowModified")
        static let rectangle = #imageLiteral(resourceName: "iconRectangle")
        static let circle = #imageLiteral(resourceName: "iconCircle")
        static let text = #imageLiteral(resourceName: "iconText")
        static let screenshoot = #imageLiteral(resourceName: "iconScreenShot")
        static let pickerColor = #imageLiteral(resourceName: "iconPickerColor")
        static let editBrush = #imageLiteral(resourceName: "iconEditBrush")
        static let setting = #imageLiteral(resourceName: "iconSetting")
        static let save = #imageLiteral(resourceName: "iconSave")
        static let record = #imageLiteral(resourceName: "iconRecord")
        static let stopRecord = #imageLiteral(resourceName: "iconStopRecord")
    }
}
