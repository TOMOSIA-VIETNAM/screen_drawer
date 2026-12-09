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

class MenuSplitViewController: NSSplitViewController {
    /// Fires when the user picks Close in the sidebar; the owner hides the panel and restores the toolbar around it
    let closeRequested: Handler<Void> = .init()

    private let premiumVC = PremiumViewController()
    /// One page per settings item in the sidebar, created on first use
    private lazy var settingVCs: [SettingViewController.Page: SettingViewController] = Dictionary(
        uniqueKeysWithValues: SettingViewController.Page.allCases.map { ($0, SettingViewController(page: $0)) })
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
            updateContent(.general)
        }
    }

    private func updateContent(_ value: SidebarMenu) {
        let splitItem: NSSplitViewItem? = { [weak self] in
            guard let self = self else { return nil }
            switch value {
//            case .premium:
//                return NSSplitViewItem(viewController: self.premiumVC)
            case .general, .drawing, .effects, .shortcuts:
                guard let page = value.settingPage, let settingVC = self.settingVCs[page] else { return nil }
                return NSSplitViewItem(viewController: settingVC)
            case .about:
                return NSSplitViewItem(viewController: self.aboutVC)
            case .close:
                updateContent(.general)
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
