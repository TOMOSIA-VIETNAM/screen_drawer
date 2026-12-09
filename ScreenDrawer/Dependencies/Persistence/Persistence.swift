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

import Foundation
import HotKey

enum Persistence {

    static var screenshotBookmark: Storable<Data> = "qd.screenshotBookmark"
    static var infoMessageHidden: Storable<Bool> = "qd.infoMessageHidden"
    static var lowerToolbarHidden: Storable<Bool> = "qd.lowerToolbarHidden"
    static var lastSelectedColorIndex: Storable<Int> = "qd.lastSelectedColorIndex"
    static var lastSelectedShapeIndex: Storable<Int> = "qd.lastSelectedShapeIndex"
    static var defaultColorIndex: Storable<Int> = "qd.defaultColorIndex"
    static var defaultTextSize: Storable<Int> = "qd.defaultTextSize"
    static var filenamePrefix: Storable<String> = "qd.filenamePrefix"
    /// Drawings fade away by themselves `preferredFadeOutSeconds` after they are drawn
    static var fadeOutInk: Storable<Bool> = "qd.fadeOutInk"
    static var fadeOutSeconds: Storable<Int> = "qd.fadeOutSeconds"
    /// Every new drawing gets a numbered badge (1, 2, 3...) at its starting point
    static var autoNumberSteps: Storable<Bool> = "qd.autoNumberSteps"
    /// `FontFamily.fontFamily` of the font chosen in Preferences
    static var defaultTextFont: Storable<String> = "qd.defaultTextFont"

    /// Size new text starts at: the one chosen in Preferences, else the built-in default
    static var preferredTextSize: Int {
        defaultTextSize.value ?? Constants.defaultFontSize
    }

    /// Seconds before a drawing fades: the one chosen in Preferences, else the built-in default
    static var preferredFadeOutSeconds: Int {
        fadeOutSeconds.value.flatMap { Constants.fadeOutSeconds.contains($0) ? $0 : nil } ?? Constants.defaultFadeOutSeconds
    }

    /// Name saved screenshots and recordings start with, before their date: the one chosen in Preferences, else the app's
    static var preferredFilenamePrefix: String {
        // "/" and ":" cannot appear in a macOS file name
        let prefix = (filenamePrefix.value ?? "")
            .components(separatedBy: CharacterSet(charactersIn: "/:"))
            .joined(separator: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return prefix.isEmpty ? Constants.defaultFilenamePrefix : prefix
    }

    /// Font new text starts with: the one chosen in Preferences, else the built-in default
    static var preferredFontFamily: FontFamily {
        FontFamily.allCases.first { $0.fontFamily == defaultTextFont.value } ?? Constants.defaultFontFamily
    }

    /// `NSStringFromRect` of the last selected area, in the drawing window's coordinates
    static var lastSelectedArea: Storable<String> = "qd.lastSelectedArea"

    /// Global shortcuts chosen in Preferences; `nil` means the default (see `GlobalShortcuts.Action.defaultKeyCombo`)
    static var toggleAppShortcut: Storable<KeyCombo> = "qd.toggleAppShortcut"
    static var recordShortcut: Storable<KeyCombo> = "qd.recordShortcut"
    static var passThroughShortcut: Storable<KeyCombo> = "qd.passThroughShortcut"

}
