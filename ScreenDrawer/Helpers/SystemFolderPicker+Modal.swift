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

// A modal panel cannot run in a unit test (excluded from coverage): keep this wrapper as thin as possible.
// The panel itself is built and tested in `SystemFolderPicker.makePanel(title:)`.
extension SystemFolderPicker {
    func run(title: String) -> (confirmed: Bool, url: URL?) {
        let openPanel = SystemFolderPicker.makePanel(title: title)
        let result = openPanel.runModal()
        return (result == .OK, openPanel.url)
    }
}
