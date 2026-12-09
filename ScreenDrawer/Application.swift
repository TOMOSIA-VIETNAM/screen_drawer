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

@objc(CustomApplication)
final class CustomApplication: NSApplication {
    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown {
            if event.modifierFlags.contains(.command) {
                if event.charactersIgnoringModifiers == "c" {
                    NotificationCenter.copyButtonPressed.send()
                } else if event.charactersIgnoringModifiers == "h" {
                    AppDelegate.shared.onClickShowSreenDraw()
                } else if event.charactersIgnoringModifiers == "q" {
                    AppDelegate.shared.onClickQuit()
                } else if event.charactersIgnoringModifiers == "," {
                    AppDelegate.shared.onClickPreferences()
                }
            }
        }

        super.sendEvent(event)
    }
}
