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
import ScreenCaptureKit

/// Real screen capture, behind `Screenshotter` and `ScreenRecorder`.
/// ScreenCaptureKit is used where Apple deprecated (macOS 14) or restricted (macOS 15) the older Quartz/AVFoundation APIs.
enum SystemScreenCapture {
    /// Captures a display, or `rect` of it (points, top-left origin, relative to the display), and hands the image to `completion` on the main queue
    typealias CaptureImage = (_ display: CGDirectDisplayID, _ rect: CGRect?, _ completion: @escaping (CGImage?) -> Void) -> Void

    static let captureImage: CaptureImage = { capture(display: $0, rect: $1, excludingOwnApp: false, completion: $2) }

    /// Like `captureImage`, but without Screen Draw's own windows: the screen as it is under the drawings, for `RenderableBlur`.
    /// `nil` before macOS 14, where the older API cannot leave a window out.
    static let captureBackdrop: CaptureImage = { capture(display: $0, rect: $1, excludingOwnApp: true, completion: $2) }

    private static func capture(display: CGDirectDisplayID, rect: CGRect?, excludingOwnApp: Bool, completion: @escaping (CGImage?) -> Void) {
        let finish: (CGImage?) -> Void = { image in DispatchQueue.main.async { completion(image) } }

        guard #available(macOS 14.0, *) else {
            if excludingOwnApp { return finish(nil) }
            finish(rect.map { CGDisplayCreateImage(display, rect: $0) } ?? CGDisplayCreateImage(display))
            return
        }

        streamSetup(display: display, rect: rect, showsCursor: false, excludingOwnApp: excludingOwnApp) { setup in
            guard let (filter, configuration) = setup else { return finish(nil) }
            SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration) { image, error in
                if let error = error { LogError(error) }
                finish(image)
            }
        }
    }

    /// The filter and configuration capturing `display` (or `rect` of it) at its full pixel resolution,
    /// including Screen Draw's own windows (unless `excludingOwnApp`) so the drawings are part of the picture. `nil` when the display is unknown or permission is missing.
    @available(macOS 14.0, *)
    static func streamSetup(display: CGDirectDisplayID, rect: CGRect?, showsCursor: Bool, excludingOwnApp: Bool = false,
                            completion: @escaping ((SCContentFilter, SCStreamConfiguration)?) -> Void) {
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { content, error in
            guard let scDisplay = content?.displays.first(where: { $0.displayID == display }) else {
                LogError(error ?? "Display \(display) not found")
                return completion(nil)
            }

            let ownApps = excludingOwnApp ? (content?.applications.filter { $0.bundleIdentifier == Bundle.main.bundleIdentifier } ?? []) : []
            let filter = SCContentFilter(display: scDisplay, excludingApplications: ownApps, exceptingWindows: [])
            let area = rect ?? CGRect(origin: .zero, size: filter.contentRect.size)
            let scale = CGFloat(filter.pointPixelScale)

            let configuration = SCStreamConfiguration()
            configuration.sourceRect = area
            // Even sizes: video encoders reject odd ones
            configuration.width = Int((area.width * scale / 2).rounded()) * 2
            configuration.height = Int((area.height * scale / 2).rounded()) * 2
            configuration.showsCursor = showsCursor
            completion((filter, configuration))
        }
    }
}
