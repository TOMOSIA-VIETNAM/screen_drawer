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
import UserNotifications

final class Screenshotter: Watcher {
    static let shared = Screenshotter()
    private(set) var lastScreenshotLocation: URL?
    let configureForScreenshotHandler: Handler<Bool> = .init()
    let screenshotLocationChangedHandler: Handler<Void> = .init()

    /// Asks the user for a folder (modal); returns whether they confirmed and the panel's URL
    typealias FolderPicker = (_ title: String) -> (confirmed: Bool, url: URL?)

    private var bookmarkStore: Storable<Data>
    private let captureImage: SystemScreenCapture.CaptureImage
    private let pickFolder: FolderPicker
    private let deliverNotification: (UNNotificationRequest) -> Void
    private let removeDeliveredNotifications: () -> Void
    private let shutterSound: NSSound?
    private let revealInFinder: ([URL]) -> Void
    private let pasteboard: NSPasteboard
    private let now: () -> Date

    /// The defaults are the real system services; unit tests inject fakes so nothing is captured, shown or saved for real
    init(bookmarkStore: Storable<Data> = Persistence.screenshotBookmark,
         captureImage: @escaping SystemScreenCapture.CaptureImage = SystemScreenCapture.captureImage,
         pickFolder: @escaping FolderPicker = SystemFolderPicker().run,
         deliverNotification: @escaping (UNNotificationRequest) -> Void = SystemNotifications.deliver,
         removeDeliveredNotifications: @escaping () -> Void = SystemNotifications.removeDelivered,
         shutterSound: NSSound? = NSSound(named: "shutter"),
         revealInFinder: @escaping ([URL]) -> Void = NSWorkspace.shared.activateFileViewerSelecting,
         pasteboard: NSPasteboard = .general,
         now: @escaping () -> Date = Date.init) {
        self.bookmarkStore = bookmarkStore
        self.captureImage = captureImage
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
            self.getImage(of: screen, rect: rect) { screenshot in
                self.save(screenshot, to: directory, named: filename)
                self.configureForScreenshotHandler.send(false)
                completion()
            }
        }
    }

    /// Copies the screen, or `rect` of it when given, to the pasteboard; `completion` runs once the canvas chrome is back
    func captureToClipboard(screen: NSScreen, rect: CGRect? = nil, completion: @escaping () -> Void = {}) {
        removeDeliveredNotifications()

        configureForScreenshotHandler.send(true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.getImage(of: screen, rect: rect) { screenshot in
                defer {
                    // Bring the canvas chrome back even when nothing could be captured
                    self.configureForScreenshotHandler.send(false)
                    completion()
                }
                guard let screenshot = screenshot else { return }
                let image = NSImage(cgImage: screenshot, size: rect?.size ?? screen.frame.size)
                self.playSound()

                self.pasteboard.clearContents()
                self.pasteboard.writeObjects([image])

                self.showCopySuccessNotification()
            }
        }
    }

    private func save(_ screenshot: CGImage?, to directory: URL, named filename: String) {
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

        guard let screenshot = screenshot else { return }

        guard let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, kUTTypePNG, 1, nil) else { return }
        CGImageDestinationAddImage(destination, screenshot, nil)
        success = CGImageDestinationFinalize(destination)
    }

    /// Hands `completion` the screen, or `rect` of it, on the main queue; `nil` when it could not be captured
    private func getImage(of screen: NSScreen, rect: CGRect?, completion: @escaping (CGImage?) -> Void) {
        guard let identifier = screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber else { return completion(nil) }
        captureImage(CGDirectDisplayID(identifier.int32Value), rect, completion)
    }

    private func showSuccessNotification(for location: URL) {
        showNotification(Copy("screenshot.notification.success", location.pathByAddingTildeIfPossible), id: .screenshotSuccess)
    }

    private func showCopySuccessNotification() {
        showNotification(Copy("screenshot.notification.success.clipboard"), id: .copyScreenshotSuccess)
    }

    private func showFailedNotification() {
        showNotification(Copy("screenshot.notification.error"), id: .screenshotFailed)
    }

    /// A silent banner; posting again with the same `id` replaces the previous one
    private func showNotification(_ body: String, id: NotificationDelegate.Identifier) {
        let content = UNMutableNotificationContent()
        content.title = Copy("screenshot.notification.title")
        content.body = body
        deliverNotification(UNNotificationRequest(identifier: id.rawValue, content: content, trigger: nil))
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

        if confirmed, let url = url {
            do {
                let data = try url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil)
                bookmarkStore.value = data
                screenshotLocationChangedHandler.send()
            } catch {
                LogError(error)
                return nil
            }
        }

        return url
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
        return openPanel
    }
}
