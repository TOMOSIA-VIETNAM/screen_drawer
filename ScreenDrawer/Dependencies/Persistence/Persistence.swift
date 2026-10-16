//
//  Persistence.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 9/4/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Foundation

enum Persistence {

    static var screenshotBookmark: Storable<Data> = "qd.screenshotBookmark"
    static var infoMessageHidden: Storable<Bool> = "qd.infoMessageHidden"
    static var lowerToolbarHidden: Storable<Bool> = "qd.lowerToolbarHidden"
    static var lastSelectedColorIndex: Storable<Int> = "qd.lastSelectedColorIndex"
    static var lastSelectedShapeIndex: Storable<Int> = "qd.lastSelectedShapeIndex"
    static var defaultColorIndex: Storable<Int> = "qd.defaultColorIndex"
    static var defaultTextSize: Storable<Int> = "qd.defaultTextSize"

    /// Size new text starts at: the one chosen in Preferences, else the built-in default
    static var preferredTextSize: Int {
        defaultTextSize.value ?? Constants.defaultFontSize
    }

    /// `NSStringFromRect` of the last selected area, in the drawing window's coordinates
    static var lastSelectedArea: Storable<String> = "qd.lastSelectedArea"

}
