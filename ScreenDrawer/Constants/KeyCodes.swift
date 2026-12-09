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
import Carbon

enum KeyCodes {

    static let color1 = kVK_ANSI_1
    static let color2 = kVK_ANSI_2
    static let color3 = kVK_ANSI_3
    static let color4 = kVK_ANSI_4
    static let color5 = kVK_ANSI_5

    static let escape = kVK_Escape
    static let slash = kVK_ANSI_Slash
    static let backspace = kVK_Delete // The key above the backslash key
    static let space = kVK_Space
    static let tab = kVK_Tab

    static let charL = kVK_ANSI_L
    static let charA = kVK_ANSI_A
    static let charR = kVK_ANSI_R
    static let charC = kVK_ANSI_C
    static let charT = kVK_ANSI_T
    static let charH = kVK_ANSI_H
    static let charB = kVK_ANSI_B

//    case line = "l"
//    case arrow = "a"
//    case rectangle = "r"
//    case circle = "c"

    static let allCases: [Int] = [
        KeyCodes.color1,
        KeyCodes.color2,
        KeyCodes.color3,
        KeyCodes.color4,
        KeyCodes.color5,
        KeyCodes.escape,
        KeyCodes.slash,
        KeyCodes.backspace,
        KeyCodes.space,
        KeyCodes.charL,
        KeyCodes.charA,
        KeyCodes.charR,
        KeyCodes.charC,
        KeyCodes.charT,
        KeyCodes.charH,
        KeyCodes.charB,
    ]

}
