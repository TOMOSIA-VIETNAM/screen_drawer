import Cocoa
import ScreenCaptureKit

/// Real screen capture, behind `Screenshotter` and `ScreenRecorder`.
/// ScreenCaptureKit is used where Apple deprecated (macOS 14) or restricted (macOS 15) the older Quartz/AVFoundation APIs.
enum SystemScreenCapture {
    /// Captures a display, or `rect` of it (points, top-left origin, relative to the display), and hands the image to `completion` on the main queue
    typealias CaptureImage = (_ display: CGDirectDisplayID, _ rect: CGRect?, _ completion: @escaping (CGImage?) -> Void) -> Void

    static let captureImage: CaptureImage = capture(display:rect:completion:)

    private static func capture(display: CGDirectDisplayID, rect: CGRect?, completion: @escaping (CGImage?) -> Void) {
        let finish: (CGImage?) -> Void = { image in DispatchQueue.main.async { completion(image) } }

        guard #available(macOS 14.0, *) else {
            finish(rect.map { CGDisplayCreateImage(display, rect: $0) } ?? CGDisplayCreateImage(display))
            return
        }

        streamSetup(display: display, rect: rect, showsCursor: false) { setup in
            guard let (filter, configuration) = setup else { return finish(nil) }
            SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration) { image, error in
                if let error = error { LogError(error) }
                finish(image)
            }
        }
    }

    /// The filter and configuration capturing `display` (or `rect` of it) at its full pixel resolution,
    /// including Screen Draw's own windows so the drawings are part of the picture. `nil` when the display is unknown or permission is missing.
    @available(macOS 14.0, *)
    static func streamSetup(display: CGDirectDisplayID, rect: CGRect?, showsCursor: Bool,
                            completion: @escaping ((SCContentFilter, SCStreamConfiguration)?) -> Void) {
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { content, error in
            guard let scDisplay = content?.displays.first(where: { $0.displayID == display }) else {
                LogError(error ?? "Display \(display) not found")
                return completion(nil)
            }

            let filter = SCContentFilter(display: scDisplay, excludingWindows: [])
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
