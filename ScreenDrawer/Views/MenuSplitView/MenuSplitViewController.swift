//
//  MenuSplitViewController.swift
//  ScreenDrawer
//
//  Created by kii on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Cocoa

class MenuSplitViewController: NSSplitViewController {
    /// Fires when the user picks Close in the sidebar; the owner hides the panel and restores the toolbar around it
    let closeRequested: Handler<Void> = .init()

    private let premiumVC = PremiumViewController()
    private let settingVC = SettingViewController()
    private let aboutVC = AboutViewController()
    private var sideBarVC: SidebarViewController!

    override func viewDidLoad() {
        super.viewDidLoad()
        setup()
    }

    private func setup() {
        view.wantsLayer = true
        splitView.setValue(NSColor.backgroundMenu, forKey: "dividerColor")
        if let vc = storyboard!.instantiateController(withIdentifier: "SidebarViewController") as? SidebarViewController {
            sideBarVC = vc
            sideBarVC.delegate = self
            let sidebarItem = NSSplitViewItem(viewController: sideBarVC)
            addSplitViewItem(sidebarItem)
            updateContent(.settings)
        }
    }

    private func updateContent(_ value: SidebarMenu) {
        let splitItem: NSSplitViewItem? = { [weak self] in
            guard let self = self else { return nil }
            switch value {
//            case .premium:
//                return NSSplitViewItem(viewController: self.premiumVC)
            case .settings:
                return NSSplitViewItem(viewController: self.settingVC)
            case .about:
                return NSSplitViewItem(viewController: self.aboutVC)
            case .close:
                updateContent(.settings)
                self.sideBarVC.sidebar.selectRowIndexes(.init(integer: 0),
                                                        byExtendingSelection: false)
                self.closeRequested.send(())
                return nil
            }
        }()
        guard let splitItem = splitItem else { return }
        splitItem.viewController.view.translatesAutoresizingMaskIntoConstraints = false
        if splitViewItems.count > 1 { splitViewItems.removeLast() }
        NSLayoutConstraint.activate([
            splitItem.viewController.view.widthAnchor.constraint(equalToConstant: 350),
            splitItem.viewController.view.heightAnchor.constraint(equalToConstant: 560)
        ])
        splitItem.viewController.updateViewConstraints()
        addSplitViewItem(splitItem)
    }
}

extension MenuSplitViewController: SidebarViewControllerDelegate {
    func onChangeSidebar(_ value: SidebarMenu) {
        updateContent(value)
    }
}
