import XCTest
@testable import Screen_Draw

final class PersistenceTests: XCTestCase {

    private let keys = ["qd.screenshotBookmark", "qd.infoMessageHidden", "qd.lowerToolbarHidden",
                        "qd.lastSelectedColorIndex", "qd.lastSelectedShapeIndex", "qd.defaultColorIndex",
                        "qd.defaultTextSize", "qd.filenamePrefix", "qd.defaultTextFont", "qd.lastSelectedArea",
                        "qd.fadeOutInk", "qd.fadeOutSeconds"]
    private var sandbox: PersistenceSandbox!
    private let defaults = UserDefaults.standard

    override func setUp() {
        sandbox = PersistenceSandbox(keys: keys)
    }

    override func tearDown() {
        sandbox.restore()
    }

    // Existing users keep their settings only while these keys stay the same.
    func test_settings_areStoredUnderTheirQdKeys() {
        Persistence.screenshotBookmark.value = Data([9])
        Persistence.infoMessageHidden.value = true
        Persistence.lowerToolbarHidden.value = true
        Persistence.lastSelectedColorIndex.value = 3
        Persistence.lastSelectedShapeIndex.value = 4
        Persistence.defaultColorIndex.value = 2
        Persistence.defaultTextSize.value = 30
        Persistence.filenamePrefix.value = "Shot"
        Persistence.defaultTextFont.value = "Lato"
        Persistence.lastSelectedArea.value = "{{1, 2}, {3, 4}}"

        XCTAssertEqual(defaults.data(forKey: "qd.screenshotBookmark"), Data([9]))
        XCTAssertEqual(defaults.object(forKey: "qd.infoMessageHidden") as? Bool, true)
        XCTAssertEqual(defaults.object(forKey: "qd.lowerToolbarHidden") as? Bool, true)
        XCTAssertEqual(defaults.object(forKey: "qd.lastSelectedColorIndex") as? Int, 3)
        XCTAssertEqual(defaults.object(forKey: "qd.lastSelectedShapeIndex") as? Int, 4)
        XCTAssertEqual(defaults.object(forKey: "qd.defaultColorIndex") as? Int, 2)
        XCTAssertEqual(defaults.object(forKey: "qd.defaultTextSize") as? Int, 30)
        XCTAssertEqual(defaults.string(forKey: "qd.filenamePrefix"), "Shot")
        XCTAssertEqual(defaults.string(forKey: "qd.defaultTextFont"), "Lato")
        XCTAssertEqual(defaults.string(forKey: "qd.lastSelectedArea"), "{{1, 2}, {3, 4}}")
    }

    func test_fadeOut_isStoredUnderItsQdKeys() {
        Persistence.fadeOutInk.value = true
        Persistence.fadeOutSeconds.value = 10

        XCTAssertEqual(defaults.object(forKey: "qd.fadeOutInk") as? Bool, true)
        XCTAssertEqual(defaults.object(forKey: "qd.fadeOutSeconds") as? Int, 10)
    }

    func test_preferredFadeOutSeconds_noValueOrUnknownValue_isDefault() {
        XCTAssertEqual(Persistence.preferredFadeOutSeconds, Constants.defaultFadeOutSeconds)
        Persistence.fadeOutSeconds.value = 7
        XCTAssertEqual(Persistence.preferredFadeOutSeconds, Constants.defaultFadeOutSeconds)
    }

    func test_preferredFadeOutSeconds_chosen_isChosen() {
        Persistence.fadeOutSeconds.value = 15
        XCTAssertEqual(Persistence.preferredFadeOutSeconds, 15)
    }

    func test_preferredTextSize_noValue_isDefault() {
        XCTAssertEqual(Persistence.preferredTextSize, Constants.defaultFontSize)
    }

    func test_preferredTextSize_chosen_isChosen() {
        Persistence.defaultTextSize.value = 45
        XCTAssertEqual(Persistence.preferredTextSize, 45)
    }

    func test_preferredFilenamePrefix_noValue_isDefault() {
        XCTAssertEqual(Persistence.preferredFilenamePrefix, Constants.defaultFilenamePrefix)
    }

    func test_preferredFilenamePrefix_valid_isTrimmed() {
        Persistence.filenamePrefix.value = "  My Shot \n"
        XCTAssertEqual(Persistence.preferredFilenamePrefix, "My Shot")
    }

    func test_preferredFilenamePrefix_replacesSlashAndColon() {
        Persistence.filenamePrefix.value = "a/b:c"
        XCTAssertEqual(Persistence.preferredFilenamePrefix, "a-b-c")
    }

    func test_preferredFilenamePrefix_whitespaceOnly_isDefault() {
        Persistence.filenamePrefix.value = " \t\n"
        XCTAssertEqual(Persistence.preferredFilenamePrefix, Constants.defaultFilenamePrefix)
    }

    func test_preferredFilenamePrefix_empty_isDefault() {
        Persistence.filenamePrefix.value = ""
        XCTAssertEqual(Persistence.preferredFilenamePrefix, Constants.defaultFilenamePrefix)
    }

    func test_preferredFontFamily_noValue_isDefault() {
        XCTAssertEqual(Persistence.preferredFontFamily, Constants.defaultFontFamily)
    }

    func test_preferredFontFamily_known_isThatFamily() {
        Persistence.defaultTextFont.value = FontFamily.grandHotel.fontFamily
        XCTAssertEqual(Persistence.preferredFontFamily, .grandHotel)
    }

    func test_preferredFontFamily_unknown_isDefault() {
        Persistence.defaultTextFont.value = "NoSuchFont"
        XCTAssertEqual(Persistence.preferredFontFamily, Constants.defaultFontFamily)
    }
}
