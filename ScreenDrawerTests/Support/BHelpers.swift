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

/// An `NSScreen` with a chosen frame and device description, so tests never depend on the attached displays
final class BFakeScreen: NSScreen {
    private let fakeFrame: NSRect
    private let fakeVisibleFrame: NSRect
    private let fakeDescription: [NSDeviceDescriptionKey: Any]

    init(frame: NSRect = NSRect(x: 0, y: 0, width: 100, height: 50),
         visibleFrame: NSRect? = nil,
         displayNumber: UInt32? = 4242) {
        fakeFrame = frame
        fakeVisibleFrame = visibleFrame ?? frame
        var description: [NSDeviceDescriptionKey: Any] = [:]
        if let displayNumber = displayNumber {
            description[NSDeviceDescriptionKey("NSScreenNumber")] = NSNumber(value: displayNumber)
        }
        fakeDescription = description
        super.init()
    }

    override var frame: NSRect { fakeFrame }
    override var visibleFrame: NSRect { fakeVisibleFrame }
    override var deviceDescription: [NSDeviceDescriptionKey: Any] { fakeDescription }
    // NSScreen's own equality reads private display state, which makes every fake equal to every other
    override func isEqual(_ object: Any?) -> Bool { (object as AnyObject?) === self }
    override var hash: Int { ObjectIdentifier(self).hashValue }
}

/// A new, empty directory under the (sandboxed) temporary directory
func bMakeTemporaryDirectory(file: StaticString = #filePath, line: UInt = #line) -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("ScreenDrawerTests-B-\(UUID().uuidString)", isDirectory: true)
    try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

/// A solid-color RGBA bitmap
func bMakeImage(width: Int = 4, height: Int = 2, color: NSColor = .red) -> CGImage {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(color.cgColor)
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()!
}

/// Element types and points of a `CGPath`, in order
func bElements(of path: CGPath) -> [(type: CGPathElementType, points: [CGPoint])] {
    var output: [(type: CGPathElementType, points: [CGPoint])] = []
    path.applyWithBlock { pointer in
        let element = pointer.pointee
        let count: Int
        switch element.type {
        case .moveToPoint, .addLineToPoint: count = 1
        case .addQuadCurveToPoint: count = 2
        case .addCurveToPoint: count = 3
        default: count = 0
        }
        output.append((element.type, (0 ..< count).map { element.points[$0] }))
    }
    return output
}

/// A sound that counts `play()` calls instead of making noise
final class BSpySound: NSSound {
    private(set) var playCount = 0

    override func play() -> Bool {
        playCount += 1
        return true
    }
}

/// A valid one-sample, 8-bit mono PCM WAV file
func bSilentWAV() -> Data {
    func le32(_ v: UInt32) -> [UInt8] { withUnsafeBytes(of: v.littleEndian, Array.init) }
    func le16(_ v: UInt16) -> [UInt8] { withUnsafeBytes(of: v.littleEndian, Array.init) }
    var bytes: [UInt8] = Array("RIFF".utf8) + le32(37) + Array("WAVE".utf8)
    bytes += Array("fmt ".utf8) + le32(16) + le16(1) + le16(1) + le32(8000) + le32(8000) + le16(1) + le16(8)
    bytes += Array("data".utf8) + le32(1) + [128]
    return Data(bytes)
}
