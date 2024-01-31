//
//  MainWindowController.swift
//  ScreenDrawer
//
//  Created by kii on 31/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class MainWindowController: NSWindowController {
    override func windowDidLoad() {
        super.windowDidLoad()
        window?.level = .floating
        window?.collectionBehavior = .stationary
    }
}
