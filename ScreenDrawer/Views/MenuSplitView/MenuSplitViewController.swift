//
//  MenuSplitViewController.swift
//  ScreenDrawer
//
//  Created by kii on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class MenuSplitViewController: NSSplitViewController {
    private let premiumVC = PremiumViewController()
    private let shortcutsVC = ShortcutsViewController()
    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        view.wantsLayer = true
        view.layer?.cornerRadius = 15
        view.layer?.maskedCorners = [.layerMaxXMinYCorner, .layerMaxXMaxYCorner]
        splitView.setValue(NSColor.backgroundMenu, forKey: "dividerColor")
        if let sideBarVC = storyboard!.instantiateController(withIdentifier: "sidebar") as? SidebarViewController {
            sideBarVC.delegate = self
            let sidebarItem = NSSplitViewItem(viewController: sideBarVC)
            addSplitViewItem(sidebarItem)
            updateContent(.premium)
        }
    }

    private func updateContent(_ value: SidebarMenu) {
        let runningApplication = NSRunningApplication.current
        let splitItem: NSSplitViewItem? = { [weak self] in
            guard let self = self else { return nil }
            switch value {
            case .premium:
                return NSSplitViewItem(viewController: self.premiumVC)
            case .shortscut:
                return NSSplitViewItem(viewController: self.shortcutsVC)
            case .settings:
                return NSSplitViewItem(viewController: self.premiumVC)
            case .feedback:
                return NSSplitViewItem(viewController: self.premiumVC)
            case .about:
                return NSSplitViewItem(viewController: self.premiumVC)
            case .hide:
                runningApplication.hide()
                return nil
            case .quit:
                runningApplication.terminate()
                return nil
            }
        }()
        guard let splitItem = splitItem else { return }
        splitItem.viewController.view.translatesAutoresizingMaskIntoConstraints = false
        if splitViewItems.count > 1 { splitViewItems.removeLast() }

        NSLayoutConstraint.activate(
            splitItem.viewController.view.widthAnchor.constraint(equalToConstant: 270)
        )
        splitItem.viewController.updateViewConstraints()
        addSplitViewItem(splitItem)
    }
}

extension MenuSplitViewController: SidebarViewControllerDelegate {
    func onChangeSidebar(_ value: SidebarMenu) {
        updateContent(value)
    }
}
