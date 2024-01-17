//
//  Font.swift
//  ScreenDrawer
//
//  Created by Mac on 28/12/2023.
//  Copyright © 2023 Max Chuquimia. All rights reserved.
//

import Cocoa

enum FontStyle: String {
    case regular = "Regular"
    case bold = "Bold"
    case italic = "Italic"
}

enum FontFamily: CaseIterable {
    case amaticSC
    case berkshireSwash
    case breaking
    case bruteForce
    case centhana
    case courageKid
    case flash
    case grandHotel
    case kaushanScript
    case lato
    case monoton
    case oktober
    case oleoScript
    case pinky
    case romantic
    case roseblue
    case satisfy
    case sweetheart
    case swiftFreeWill
    case sfProDisplay

    var fontFamily: String {
        switch self {
        case .amaticSC:
            return "AmaticSC-Regular"
        case .berkshireSwash:
            return "BerkshireSwash-Regular"
        case .breaking:
            return "Breaking"
        case .bruteForce:
            return "BruteforceRegular"
        case .centhana:
            return "Centhana"
        case .courageKid:
            return "CourageKidRegular"
        case .flash:
            return "FlashRegular"
        case .grandHotel:
            return "GrandHotel-Regular"
        case .kaushanScript:
            return "KaushanScript-Regular"
        case .lato:
            return "Lato"
        case .monoton:
            return "Monoton-Regular"
        case .oktober:
            return "Oktober"
        case .oleoScript:
            return "OleoScript-Regular"
        case .pinky:
            return "Pinky-Style"
        case .romantic:
            return "RomanticRegular"
        case .roseblue:
            return "Roseblue-Regular"
        case .satisfy:
            return "Satisfy-Regular"
        case .sweetheart:
            return "SweetheartRegular"
        case .swiftFreeWill:
            return "Swiftfreewill"
        case .sfProDisplay:
            return "SFProDisplay-Regular"
        }
    }

    var fontName: String {
        switch self {
        case .amaticSC:
            return "Amatic SC"
        case .berkshireSwash:
            return "Berkshire Swash"
        case .breaking:
            return "Breaking"
        case .bruteForce:
            return "Bruteforce"
        case .centhana:
            return "Centhana"
        case .courageKid:
            return "Courage Kid"
        case .flash:
            return "Flash"
        case .grandHotel:
            return "Grand Hotel"
        case .kaushanScript:
            return "Kaushan Script"
        case .lato:
            return "Lato"
        case .monoton:
            return "Monoton"
        case .oktober:
            return "Oktober"
        case .oleoScript:
            return "Oleo Script"
        case .pinky:
            return "Pinky Style"
        case .romantic:
            return "Romantic"
        case .roseblue:
            return "Roseblue"
        case .satisfy:
            return "Satisfy"
        case .sweetheart:
            return "Sweetheart"
        case .swiftFreeWill:
            return "Swift Free Will"
        case .sfProDisplay:
            return "SF Pro Display"
        }
    }

    var hasRegular: Bool {
        return true
    }

    var hasBold: Bool {
        switch self {
        case .lato: return true
        default: return false
        }
    }

    var hasItalic: Bool {
        switch self {
        case .lato: return true
        default: return false
        }
    }

    func font(size: CGFloat, style: FontStyle = .regular) -> NSFont {
        let fontName = getFontName(style: style)
        return NSFont(name: fontName, size: size) ?? NSFont.systemFont(ofSize: size)
    }

    private func getFontName(style: FontStyle = .regular) -> String {
        switch style {
        case .regular where hasRegular && self == .lato:
            return fontFamily + "-" + style.rawValue
        case .bold where hasBold:
            return fontFamily + "-" + style.rawValue
        case .italic where hasItalic:
            return fontFamily + "-" + style.rawValue
        default:
            return fontFamily
        }
    }
}
