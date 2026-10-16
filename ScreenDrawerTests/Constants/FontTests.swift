//
//  FontTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class FontTests: XCTestCase {

    private let expected: [(FontFamily, family: String, name: String)] = [
        (.amaticSC, "AmaticSC-Regular", "Amatic SC"),
        (.berkshireSwash, "BerkshireSwash-Regular", "Berkshire Swash"),
        (.breaking, "Breaking", "Breaking"),
        (.bruteForce, "BruteforceRegular", "Bruteforce"),
        (.centhana, "Centhana", "Centhana"),
        (.courageKid, "CourageKidRegular", "Courage Kid"),
        (.flash, "FlashRegular", "Flash"),
        (.grandHotel, "GrandHotel-Regular", "Grand Hotel"),
        (.kaushanScript, "KaushanScript-Regular", "Kaushan Script"),
        (.lato, "Lato", "Lato"),
        (.monoton, "Monoton-Regular", "Monoton"),
        (.oktober, "Oktober", "Oktober"),
        (.oleoScript, "OleoScript-Regular", "Oleo Script"),
        (.pinky, "Pinky-Style", "Pinky Style"),
        (.romantic, "RomanticRegular", "Romantic"),
        (.roseblue, "Roseblue-Regular", "Roseblue"),
        (.satisfy, "Satisfy-Regular", "Satisfy"),
        (.sweetheart, "SweetheartRegular", "Sweetheart"),
        (.swiftFreeWill, "Swiftfreewill", "Swift Free Will"),
        (.sfProDisplay, "SFProDisplay-Regular", "SF Pro Display"),
    ]

    func test_fontStyle_rawValues() {
        XCTAssertEqual(FontStyle.regular.rawValue, "Regular")
        XCTAssertEqual(FontStyle.bold.rawValue, "Bold")
        XCTAssertEqual(FontStyle.italic.rawValue, "Italic")
    }

    func test_allCases_haveFamilyAndDisplayName() {
        XCTAssertEqual(FontFamily.allCases, expected.map { $0.0 })
        for (family, fontFamily, fontName) in expected {
            XCTAssertEqual(family.fontFamily, fontFamily)
            XCTAssertEqual(family.fontName, fontName)
        }
    }

    func test_styles_onlyLatoHasBoldAndItalic() {
        for family in FontFamily.allCases {
            XCTAssertTrue(family.hasRegular)
            XCTAssertEqual(family.hasBold, family == .lato, "\(family)")
            XCTAssertEqual(family.hasItalic, family == .lato, "\(family)")
        }
    }

    func test_font_bundledFamilies_loadByPostScriptName() {
        // Every family except SF Pro Display ships in Resources/Fonts
        for family in FontFamily.allCases where family != .sfProDisplay && family != .lato {
            let font = family.font(size: 17)
            XCTAssertEqual(font.fontName, family.fontFamily, "\(family) is not loaded")
            XCTAssertEqual(font.pointSize, 17)
        }
    }

    func test_font_lato_usesStyleSpecificFiles() {
        XCTAssertEqual(FontFamily.lato.font(size: 12).fontName, "Lato-Regular")
        XCTAssertEqual(FontFamily.lato.font(size: 12, style: .regular).fontName, "Lato-Regular")
        XCTAssertEqual(FontFamily.lato.font(size: 12, style: .bold).fontName, "Lato-Bold")
        XCTAssertEqual(FontFamily.lato.font(size: 12, style: .italic).fontName, "Lato-Italic")
    }

    func test_font_unsupportedStyle_fallsBackToFamilyRegular() {
        XCTAssertEqual(FontFamily.grandHotel.font(size: 12, style: .bold).fontName, "GrandHotel-Regular")
        XCTAssertEqual(FontFamily.grandHotel.font(size: 12, style: .italic).fontName, "GrandHotel-Regular")
    }

    func test_font_notInstalled_fallsBackToSystemFontOfSameSize() {
        // SF Pro Display is not bundled: it is used when installed, else the system font
        let font = FontFamily.sfProDisplay.font(size: 21)
        let installed = NSFont(name: "SFProDisplay-Regular", size: 21) != nil
        XCTAssertEqual(font.fontName, installed ? "SFProDisplay-Regular" : NSFont.systemFont(ofSize: 21).fontName)
        XCTAssertEqual(font.pointSize, 21)
    }
}
