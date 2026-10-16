//
//  Screenshotter.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 31/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class Screenshotter: Watcher {
    static let shared = Screenshotter()
    private(set) var lastScreenshotLocation: URL?
    let configureForScreenshotHandler: Handler<Bool> = .init()
    let screenshotLocationChangedHandler: Handler<Void> = .init()

    /// Asks the user for a folder (modal); returns whether they confirmed and the panel's URL
    typealias FolderPicker = (_ title: String) -> (confirmed: Bool, url: URL?)

    private var bookmarkStore: Storable<Data>
    private let captureDisplay: (CGDirectDisplayID) -> CGImage?
    private let captureDisplayArea: (CGDirectDisplayID, CGRect) -> CGImage?
    private let pickFolder: FolderPicker
    private let deliverNotification: (NSUserNotification) -> Void
    private let removeDeliveredNotifications: () -> Void
    private let shutterSound: NSSound?
    private let revealInFinder: ([URL]) -> Void
    private let pasteboard: NSPasteboard
    private let now: () -> Date

    /// The defaults are the real system services; unit tests inject fakes so nothing is captured, shown or saved for real
    init(bookmarkStore: Storable<Data> = Persistence.screenshotBookmark,
         captureDisplay: @escaping (CGDirectDisplayID) -> CGImage? = CGDisplayCreateImage,
         captureDisplayArea: @escaping (CGDirectDisplayID, CGRect) -> CGImage? = CGDisplayCreateImage,
         pickFolder: @escaping FolderPicker = SystemFolderPicker().run,
         deliverNotification: @escaping (NSUserNotification) -> Void = NSUserNotificationCenter.default.deliver,
         removeDeliveredNotifications: @escaping () -> Void = NSUserNotificationCenter.default.removeAllDeliveredNotifications,
         shutterSound: NSSound? = NSSound(named: "shutter"),
         revealInFinder: @escaping ([URL]) -> Void = NSWorkspace.shared.activateFileViewerSelecting,
         pasteboard: NSPasteboard = .general,
         now: @escaping () -> Date = Date.init) {
        self.bookmarkStore = bookmarkStore
        self.captureDisplay = captureDisplay
        self.captureDisplayArea = captureDisplayArea
        self.pickFolder = pickFolder
        self.deliverNotification = deliverNotification
        self.removeDeliveredNotifications = removeDeliveredNotifications
        self.shutterSound = shutterSound
        self.revealInFinder = revealInFinder
        self.pasteboard = pasteboard
        self.now = now
        NotificationCenter.screenshotSuccessNotificationPressed += weak(Function.screenshotPressed)
    }

    func capture(screen: NSScreen, rect: CGRect? = nil, completion: @escaping () -> Void) {
        removeDeliveredNotifications()

        let filename = "\(Persistence.preferredFilenamePrefix) \(now().as(.screenshot))"

        var screenshotDirectory = self.screenshotDirectory
        var waitTime: TimeInterval = 0.1

        if screenshotDirectory == nil {
            screenshotDirectory = showLocationPicker()
            // If the NSOpenPanel was shown... we need to wait for it to disappear before the screenshot occurs
            waitTime = 0.3
        }

        guard let directory = screenshotDirectory else {
            showFailedNotification()
            return
        }

        configureForScreenshotHandler.send(true)

        DispatchQueue.main.asyncAfter(deadline: .now() + waitTime) {
            self.capture(screen: screen, to: directory, named: filename, rect: rect)
            self.configureForScreenshotHandler.send(false)
            completion()
        }
    }

    func captureToClipboard(screen: NSScreen) {
        removeDeliveredNotifications()

        configureForScreenshotHandler.send(true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            guard let screenshot = self.getImage(of: screen) else {
                // Bring the canvas chrome back even when nothing could be captured
                self.configureForScreenshotHandler.send(false)
                return
            }
            let image = NSImage(cgImage: screenshot, size: screen.frame.size)
            self.playSound()

            self.pasteboard.clearContents()
            self.pasteboard.writeObjects([image])

            self.showCopySuccessNotification()

            self.configureForScreenshotHandler.send(false)
        }
    }

    private func capture(screen: NSScreen, to directory: URL, named filename: String, rect: CGRect?) {
        let destinationURL = directory
            .appendingPathComponent(filename)
            .appendingPathExtension("png")

        var success = false

        _ = directory.startAccessingSecurityScopedResource()
        defer {
            directory.stopAccessingSecurityScopedResource()

            if success {
                lastScreenshotLocation = destinationURL
                playSound()
                showSuccessNotification(for: destinationURL)
            } else {
                showFailedNotification()
            }
        }

        var createScreenshot: CGImage?
        if let rect = rect {
            createScreenshot = getImageArea(of: screen, rect: rect)
        } else {
            createScreenshot = getImage(of: screen)
        }
        guard let screenshot = createScreenshot else { return }

        guard let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, kUTTypePNG, 1, nil) else { return }
        CGImageDestinationAddImage(destination, screenshot, nil)
        success = CGImageDestinationFinalize(destination)
    }

    private func getImage(of screen: NSScreen) -> CGImage? {
        guard let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else { return nil }
        let displayId = CGDirectDisplayID(identifier.int32Value)
        guard let screenshot = captureDisplay(displayId) else { return nil }
        return screenshot
    }

    private func getImageArea(of screen: NSScreen, rect: CGRect) -> CGImage? {
        guard let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else { return nil }
        let displayId = CGDirectDisplayID(identifier.int32Value)
        guard let screenshot = captureDisplayArea(displayId, rect) else { return nil }
        return screenshot
    }

    private func showSuccessNotification(for location: URL) {
        let notification = NSUserNotification()
        notification.title = Copy("screenshot.notification.title")
        notification.informativeText = Copy("screenshot.notification.success", location.pathByAddingTildeIfPossible)
        notification.soundName = nil
        notification.identifier = NotificationDelegate.Identifier.screenshotSuccess.rawValue
        deliverNotification(notification)
    }

    private func showCopySuccessNotification() {
        let notification = NSUserNotification()
        notification.title = Copy("screenshot.notification.title")
        notification.informativeText = Copy("screenshot.notification.success.clipboard")
        notification.soundName = nil
        notification.identifier = NotificationDelegate.Identifier.copyScreenshotSuccess.rawValue
        deliverNotification(notification)
    }

    private func showFailedNotification() {
        let notification = NSUserNotification()
        notification.title = Copy("screenshot.notification.title")
        notification.informativeText = Copy("screenshot.notification.error")
        notification.soundName = nil
        deliverNotification(notification)
    }

    private func playSound() {
        // I found this by running `sudo opensnoop | grep aif` and taking a screenshot 😉
        shutterSound?.play()
    }

    func screenshotPressed() {
        guard let lastLocation = lastScreenshotLocation else { return }
        revealInFinder([lastLocation])
    }

    @discardableResult
    func showLocationPicker() -> URL? {
        let (confirmed, url) = pickFolder(Copy("screenshot.locationPicker.title"))
        // A cancelled panel grants no access to whatever folder it was showing
        guard confirmed, let url = url else { return nil }

        do {
            let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
            bookmarkStore.value = data
            screenshotLocationChangedHandler.send()
        } catch {
            LogError(error)
            return nil
        }

        return url
    }

    /// The saved folder, or the one the user picks now when none is saved yet; nil when they cancel.
    /// Shows a modal panel, so call it on the main thread.
    func saveDirectoryAskingIfNeeded() -> URL? {
        screenshotDirectory ?? showLocationPicker()
    }

    var screenshotDirectory: URL? {
        guard let bookmark = bookmarkStore.value else { return nil }
        do {
            var isStale: Bool = false
            let url = try URL(resolvingBookmarkData: bookmark, options: .withSecurityScope, bookmarkDataIsStale: &isStale)
            if isStale == true {
                LogError("Bookmark is stale!")
                return nil
            }
            return url
        } catch {
            LogError(error)
            return nil
        }
    }
}

/// The modal folder panel behind `Screenshotter.showLocationPicker()`
struct SystemFolderPicker {
    /// The panel `run(title:)` shows: a single folder, which the user may create
    static func makePanel(title: String) -> NSOpenPanel {
        let openPanel = NSOpenPanel()
        openPanel.canChooseFiles = false
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = true
        openPanel.canCreateDirectories = true
        openPanel.title = title
        openPanel.directoryURL = userDesktop
        return openPanel
    }

    /// The user's real Desktop, where the panel opens so choosing it takes one click.
    /// `FileManager`'s `.desktopDirectory` would point inside the sandbox container instead.
    static var userDesktop: URL {
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory() // unreachable: getpwuid always has an entry for the running user
        return URL(fileURLWithPath: home, isDirectory: true).appendingPathComponent("Desktop", isDirectory: true)
    }
}
