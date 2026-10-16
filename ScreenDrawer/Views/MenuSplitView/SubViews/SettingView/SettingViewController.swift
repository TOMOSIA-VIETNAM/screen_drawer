//
//  PremiumViewController.swift
//  ScreenDrawer
//
//  Created by kii on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class SettingViewController: NSViewController {
    @IBOutlet private var saveFolderTitleLabel: NSTextField!
    @IBOutlet private var saveFolderLabel: NSTextField!

    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        saveFolderTitleLabel.stringValue = Copy("settings.saveFolder")
        if let url = Screenshotter.shared.screenshotDirectory {
            saveFolderLabel.stringValue = url.relativePath
        }
    }

    @IBAction private func didClickChangeFolder(sender: NSButton) {
        if let url = Screenshotter.shared.showLocationPicker() {
            saveFolderLabel.stringValue = url.relativePath
        }
    }
}
