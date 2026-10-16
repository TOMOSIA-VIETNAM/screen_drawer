//
//  ScreenshotterTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

/// Every system service is injected: nothing is captured from the real screen, no panel or notification is shown,
/// the general pasteboard and the user's save-folder bookmark (`qd.screenshotBookmark`) are never touched.
final class ScreenshotterTests: XCTestCase {

    private static let bookmarkKey = "qd.test.B.screenshotBookmark"

    private var sandbox: PersistenceSandbox!
    private var store: Storable<Data> = "qd.test.B.screenshotBookmark"
    private var directories: [URL] = []
    private var pasteboard: NSPasteboard!
    private var owner: NSObject!

    // Fakes and what they saw
    private var image: CGImage? = bMakeImage(width: 4, height: 2)
    private var pickerResult: (confirmed: Bool, url: URL?) = (false, nil)
    private var pickerTitles: [String] = []
    private var capturedDisplays: [CGDirectDisplayID] = []
    private var capturedAreas: [(CGDirectDisplayID, CGRect)] = []
    private var notifications: [NSUserNotification] = []
    private var removeCount = 0
    private var sound: BSpySound!
    private var revealed: [[URL]] = []
    private var configureValues: [Bool] = []
    private var locationChangedCount = 0
    private let date = Date(timeIntervalSince1970: 1_718_454_896)

    private var sut: Screenshotter!

    override func setUp() {
        super.setUp()
        sandbox = PersistenceSandbox(keys: [ScreenshotterTests.bookmarkKey, "qd.filenamePrefix"])
        Persistence.filenamePrefix.value = "Shot"
        pasteboard = NSPasteboard(name: NSPasteboard.Name("qd.test.B.\(UUID().uuidString)"))
        owner = NSObject()
        sound = BSpySound(data: bSilentWAV())
        XCTAssertNotNil(sound)
        sut = makeScreenshotter()
    }

    override func tearDown() {
        sut = nil
        owner = nil
        pasteboard.releaseGlobally()
        directories.forEach { try? FileManager.default.removeItem(at: $0) }
        sandbox.restore()
        super.tearDown()
    }

    private func makeScreenshotter() -> Screenshotter {
        let screenshotter = Screenshotter(
            bookmarkStore: store,
            captureDisplay: { [unowned self] in self.capturedDisplays.append($0); return self.image },
            captureDisplayArea: { [unowned self] in self.capturedAreas.append(($0, $1)); return self.image },
            pickFolder: { [unowned self] in self.pickerTitles.append($0); return self.pickerResult },
            deliverNotification: { [unowned self] in self.notifications.append($0) },
            removeDeliveredNotifications: { [unowned self] in self.removeCount += 1 },
            shutterSound: sound,
            revealInFinder: { [unowned self] in self.revealed.append($0) },
            pasteboard: pasteboard,
            now: { [unowned self] in self.date })
        screenshotter.configureForScreenshotHandler.value(owner) { [unowned self] in self.configureValues.append($0) }
        screenshotter.screenshotLocationChangedHandler.value(owner) { [unowned self] in self.locationChangedCount += 1 }
        return screenshotter
    }

    private func makeDirectory() -> URL {
        let url = bMakeTemporaryDirectory()
        directories.append(url)
        return url
    }

    private func saveBookmark(of url: URL) throws {
        store.value = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    private func samePath(_ a: URL?, _ b: URL?, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(a?.resolvingSymlinksInPath().standardizedFileURL.path,
                       b?.resolvingSymlinksInPath().standardizedFileURL.path, file: file, line: line)
    }

    private var expectedFilename: String { "Shot \(date.as(.screenshot)).png" }

    private func captureAndWait(screen: NSScreen = BFakeScreen(), rect: CGRect? = nil) {
        let done = expectation(description: "capture completion")
        sut.capture(screen: screen, rect: rect) { done.fulfill() }
        wait(for: [done], timeout: 2)
    }

    private func waitForConfigureFalse() {
        let predicate = NSPredicate { [unowned self] _, _ in self.configureValues.last == false }
        wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 2)
    }

    private func assertFailureNotification(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(notifications.count, 1, file: file, line: line)
        XCTAssertEqual(notifications.last?.title, Copy("screenshot.notification.title"), file: file, line: line)
        XCTAssertEqual(notifications.last?.informativeText, Copy("screenshot.notification.error"), file: file, line: line)
        XCTAssertNil(notifications.last?.identifier, file: file, line: line)
    }

    private func pngSize(at url: URL) -> CGSize? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        return CGSize(width: image.width, height: image.height)
    }

    // MARK: screenshotDirectory

    func test_screenshotDirectory_noBookmark_isNil() {
        XCTAssertNil(sut.screenshotDirectory)
    }

    func test_screenshotDirectory_validBookmark_resolvesFolder() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        samePath(sut.screenshotDirectory, directory)
    }

    func test_screenshotDirectory_corruptBookmark_isNil() {
        store.value = Data("not a bookmark".utf8)
        XCTAssertNil(sut.screenshotDirectory)
    }

    func test_screenshotDirectory_staleBookmark_isNil() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        let moved = directory.deletingLastPathComponent().appendingPathComponent(directory.lastPathComponent + "-moved")
        try FileManager.default.moveItem(at: directory, to: moved)
        directories.append(moved)

        XCTAssertNil(sut.screenshotDirectory)
    }

    func test_screenshotDirectory_doesNotReadTheUsersBookmark() {
        XCTAssertNil(sut.screenshotDirectory, "the injected store is empty even if the user chose a folder")
    }

    // MARK: showLocationPicker

    func test_showLocationPicker_confirmedFolder_savesBookmarkAndNotifies() {
        let directory = makeDirectory()
        pickerResult = (true, directory)

        let result = sut.showLocationPicker()

        XCTAssertEqual(pickerTitles, [Copy("screenshot.locationPicker.title")])
        XCTAssertEqual(result, directory)
        XCTAssertNotNil(store.value)
        XCTAssertEqual(locationChangedCount, 1)
        samePath(sut.screenshotDirectory, directory)
    }

    func test_showLocationPicker_bookmarkFails_returnsNilAndKeepsOldFolder() throws {
        let previous = makeDirectory()
        try saveBookmark(of: previous)
        let before = store.value
        pickerResult = (true, URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)"))

        XCTAssertNil(sut.showLocationPicker())
        XCTAssertEqual(store.value, before)
        XCTAssertEqual(locationChangedCount, 0)
    }

    func test_showLocationPicker_cancelled_returnsNilWithoutSaving() {
        pickerResult = (false, makeDirectory())

        XCTAssertNil(sut.showLocationPicker(), "a cancelled panel grants no access to the folder it was showing")
        XCTAssertNil(store.value)
        XCTAssertEqual(locationChangedCount, 0)
    }

    func test_showLocationPicker_confirmedWithoutURL_returnsNil() {
        pickerResult = (true, nil)
        XCTAssertNil(sut.showLocationPicker())
        XCTAssertNil(store.value)
        XCTAssertEqual(locationChangedCount, 0)
    }

    // MARK: saveDirectoryAskingIfNeeded

    func test_saveDirectoryAskingIfNeeded_savedFolder_returnsItWithoutAsking() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        pickerResult = (true, makeDirectory())

        samePath(sut.saveDirectoryAskingIfNeeded(), directory)
        XCTAssertTrue(pickerTitles.isEmpty)
        XCTAssertEqual(locationChangedCount, 0)
    }

    func test_saveDirectoryAskingIfNeeded_noSavedFolder_asksAndRemembersTheChoice() {
        let directory = makeDirectory()
        pickerResult = (true, directory)

        XCTAssertEqual(sut.saveDirectoryAskingIfNeeded(), directory)
        XCTAssertEqual(pickerTitles, [Copy("screenshot.locationPicker.title")])
        XCTAssertEqual(locationChangedCount, 1)
        samePath(sut.screenshotDirectory, directory)
    }

    func test_saveDirectoryAskingIfNeeded_noSavedFolder_cancelled_returnsNil() {
        pickerResult = (false, makeDirectory())

        XCTAssertNil(sut.saveDirectoryAskingIfNeeded())
        XCTAssertEqual(pickerTitles.count, 1)
        XCTAssertNil(store.value)
    }

    // MARK: capture(screen:rect:completion:)

    func test_capture_savedFolder_writesPNGNamedWithPrefixAndDate() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)

        captureAndWait()

        let file = directory.appendingPathComponent(expectedFilename)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        XCTAssertEqual(pngSize(at: file), CGSize(width: 4, height: 2))
        XCTAssertEqual(capturedDisplays, [4242])
        XCTAssertTrue(capturedAreas.isEmpty)
        XCTAssertTrue(pickerTitles.isEmpty, "a saved folder must not open the picker")
        samePath(sut.lastScreenshotLocation, file)
    }

    func test_capture_success_hidesChromeDuringCapture_andNotifies() throws {
        try saveBookmark(of: makeDirectory())

        captureAndWait()

        XCTAssertEqual(configureValues, [true, false])
        XCTAssertEqual(removeCount, 1)
        XCTAssertEqual(sound.playCount, 1)
        XCTAssertEqual(notifications.count, 1)
        let notification = try XCTUnwrap(notifications.first)
        XCTAssertEqual(notification.title, Copy("screenshot.notification.title"))
        XCTAssertEqual(notification.informativeText,
                       Copy("screenshot.notification.success", try XCTUnwrap(sut.lastScreenshotLocation).pathByAddingTildeIfPossible))
        XCTAssertEqual(notification.identifier, NotificationDelegate.Identifier.screenshotSuccess.rawValue)
        XCTAssertNil(notification.soundName)
    }

    func test_capture_withRect_capturesOnlyThatArea() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        let area = CGRect(x: 1, y: 2, width: 30, height: 40)

        captureAndWait(rect: area)

        XCTAssertTrue(capturedDisplays.isEmpty)
        XCTAssertEqual(capturedAreas.count, 1)
        XCTAssertEqual(capturedAreas.first?.0, 4242)
        assertEqual(try XCTUnwrap(capturedAreas.first?.1), area)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent(expectedFilename).path))
    }

    func test_capture_noSavedFolder_asksForOne_thenSavesThere() {
        let directory = makeDirectory()
        pickerResult = (true, directory)

        captureAndWait()

        XCTAssertEqual(pickerTitles.count, 1)
        XCTAssertNotNil(store.value)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent(expectedFilename).path))
    }

    func test_capture_noSavedFolder_pickerCancelled_failsWithoutCapturing() {
        pickerResult = (false, nil)
        var completed = false

        sut.capture(screen: BFakeScreen()) { completed = true }
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))

        XCTAssertFalse(completed)
        XCTAssertTrue(configureValues.isEmpty)
        XCTAssertTrue(capturedDisplays.isEmpty)
        assertFailureNotification()
    }

    func test_capture_screenNotCaptured_failsAndWritesNothing() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        image = nil

        captureAndWait()

        XCTAssertEqual(configureValues, [true, false])
        XCTAssertNil(sut.lastScreenshotLocation)
        XCTAssertEqual(sound.playCount, 0)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), [])
        assertFailureNotification()
    }

    func test_capture_areaNotCaptured_fails() throws {
        try saveBookmark(of: makeDirectory())
        image = nil

        captureAndWait(rect: CGRect(x: 0, y: 0, width: 5, height: 5))

        XCTAssertEqual(capturedAreas.count, 1)
        XCTAssertNil(sut.lastScreenshotLocation)
        assertFailureNotification()
    }

    func test_capture_defaultClock_namesFileWithCurrentTime() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        sut = Screenshotter(bookmarkStore: store,
                            captureDisplay: { [unowned self] _ in self.image },
                            pickFolder: { _ in (false, nil) },
                            deliverNotification: { _ in },
                            removeDeliveredNotifications: {},
                            shutterSound: nil,
                            revealInFinder: { _ in },
                            pasteboard: pasteboard)
        let before = Date(timeIntervalSince1970: Date().timeIntervalSince1970.rounded(.down))

        captureAndWait()

        let name = try XCTUnwrap(sut.lastScreenshotLocation).deletingPathExtension().lastPathComponent
        XCTAssertTrue(name.hasPrefix("Shot "))
        let date = try XCTUnwrap(Date.from(string: String(name.dropFirst("Shot ".count)), format: .screenshot))
        XCTAssertGreaterThanOrEqual(date, before)
        XCTAssertLessThanOrEqual(date, Date())
    }

    func test_capture_screenWithoutDisplayNumber_failsWithoutCapturing() throws {
        try saveBookmark(of: makeDirectory())

        captureAndWait(screen: BFakeScreen(displayNumber: nil))
        captureAndWait(screen: BFakeScreen(displayNumber: nil), rect: CGRect(x: 0, y: 0, width: 5, height: 5))

        XCTAssertTrue(capturedDisplays.isEmpty)
        XCTAssertTrue(capturedAreas.isEmpty)
        XCTAssertEqual(notifications.count, 2)
        XCTAssertTrue(notifications.allSatisfy { $0.informativeText == Copy("screenshot.notification.error") })
    }

    func test_capture_unwritableFolder_fails() throws {
        let directory = makeDirectory()
        try saveBookmark(of: directory)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: directory.path)

        captureAndWait()

        XCTAssertEqual(capturedDisplays, [4242])
        XCTAssertNil(sut.lastScreenshotLocation)
        assertFailureNotification()
    }

    // MARK: captureToClipboard

    func test_captureToClipboard_copiesImageOfScreenSize_andNotifies() throws {
        let screen = BFakeScreen(frame: NSRect(x: 0, y: 0, width: 8, height: 6))

        sut.captureToClipboard(screen: screen)
        waitForConfigureFalse()

        XCTAssertEqual(configureValues, [true, false])
        XCTAssertEqual(removeCount, 1)
        XCTAssertEqual(capturedDisplays, [4242])
        XCTAssertEqual(sound.playCount, 1)
        let images = try XCTUnwrap(pasteboard.readObjects(forClasses: [NSImage.self]) as? [NSImage])
        XCTAssertEqual(images.count, 1)
        XCTAssertEqual(images.first?.size, NSSize(width: 8, height: 6))
        XCTAssertEqual(notifications.count, 1)
        XCTAssertEqual(notifications.first?.title, Copy("screenshot.notification.title"))
        XCTAssertEqual(notifications.first?.informativeText, Copy("screenshot.notification.success.clipboard"))
        XCTAssertEqual(notifications.first?.identifier, NotificationDelegate.Identifier.copyScreenshotSuccess.rawValue)
        XCTAssertNil(notifications.first?.soundName)
    }

    func test_captureToClipboard_nothingCaptured_restoresChromeAndLeavesPasteboard() {
        image = nil
        pasteboard.clearContents()
        pasteboard.setString("keep me", forType: .string)

        sut.captureToClipboard(screen: BFakeScreen())
        waitForConfigureFalse()

        XCTAssertEqual(configureValues, [true, false])
        XCTAssertEqual(pasteboard.string(forType: .string), "keep me")
        XCTAssertTrue(notifications.isEmpty)
        XCTAssertEqual(sound.playCount, 0)
    }

    // MARK: screenshotPressed

    func test_screenshotPressed_beforeAnyScreenshot_revealsNothing() {
        sut.screenshotPressed()
        XCTAssertTrue(revealed.isEmpty)
    }

    func test_screenshotPressed_afterScreenshot_revealsItInFinder() throws {
        try saveBookmark(of: makeDirectory())
        captureAndWait()

        sut.screenshotPressed()

        XCTAssertEqual(revealed.count, 1)
        XCTAssertEqual(revealed.first, [try XCTUnwrap(sut.lastScreenshotLocation)])
    }

    // MARK: SystemFolderPicker

    func test_folderPickerPanel_choosesOneFolder() {
        let panel = SystemFolderPicker.makePanel(title: Copy("screenshot.locationPicker.title"))
        XCTAssertFalse(panel.canChooseFiles)
        XCTAssertTrue(panel.canChooseDirectories)
        XCTAssertTrue(panel.canCreateDirectories)
        XCTAssertFalse(panel.allowsMultipleSelection)
        XCTAssertEqual(panel.title, Copy("screenshot.locationPicker.title"))
        XCTAssertEqual(panel.directoryURL?.standardizedFileURL.path, SystemFolderPicker.userDesktop.standardizedFileURL.path)
        XCTAssertFalse(panel.isVisible)
    }

    func test_userDesktop_isTheRealHomeDesktopNotTheSandboxContainer() {
        let path = SystemFolderPicker.userDesktop.path
        XCTAssertEqual(path, "/Users/\(NSUserName())/Desktop")
        XCTAssertFalse(path.contains("/Library/Containers/"))
    }

    func test_shared_isSingleInstance() {
        XCTAssertTrue(Screenshotter.shared === Screenshotter.shared)
        XCTAssertFalse(Screenshotter.shared === sut)
    }
}
