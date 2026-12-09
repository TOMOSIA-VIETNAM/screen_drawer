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
import CoreImage

/// Turns a picture into coarse blocks so that text and faces in it can no longer be read
enum Pixelator {
    /// Block size in points: big enough to make 12-14pt text unreadable
    static let blockPoints = 10.f

    private static let context = CIContext()

    /// `image` with every `blockSize` x `blockSize` pixel square replaced by its average colour; same size as `image`
    static func pixelate(_ image: CGImage, blockSize: CGFloat) -> CGImage? {
        let input = CIImage(cgImage: image)
        guard let filter = CIFilter(name: "CIPixellate") else { return nil }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(max(blockSize, 1), forKey: kCIInputScaleKey)
        filter.setValue(CIVector(x: 0, y: 0), forKey: kCIInputCenterKey)
        guard let output = filter.outputImage else { return nil }
        return context.createCGImage(output.cropped(to: input.extent), from: input.extent)
    }

    /// Pixelates a capture of `pointSize` points, scaling the blocks to the capture's resolution (Retina captures have more pixels per point)
    static func pixelate(_ image: CGImage, capturing pointSize: CGSize) -> CGImage? {
        let scale = pointSize.width > 0 ? CGFloat(image.width) / pointSize.width : 1
        return pixelate(image, blockSize: blockPoints * scale)
    }
}
