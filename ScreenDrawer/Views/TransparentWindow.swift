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

final class TransparentWindow: NSWindow, Watcher {
    /// Click-through mode; replaceable before `awakeFromNib`, so tests do not have to change the app-wide state
    var isPassThrough: Watchable<Bool> = NotificationCenter.isPassThrough

    override func awakeFromNib() {
        super.awakeFromNib()

        backgroundColor = NSColor.white.withAlphaComponent(0.01)
        isOpaque = false
        isMovable = false

        toolbar?.allowsUserCustomization = false
        toolbar?.allowsExtensionItems = false

        toolbar?.items.forEach({ (item) in
            item.menuFormRepresentation = nil
        })

        isPassThrough += weak(Function.update(passThrough:))

        guard let screen = NSScreen.main else { return }
        setFrame(screen.frame, display: true)
    }

    private func update(passThrough isOn: Bool) {
        ignoresMouseEvents = isOn
    }

}
