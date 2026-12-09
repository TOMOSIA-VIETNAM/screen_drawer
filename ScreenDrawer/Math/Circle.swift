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

import Foundation

extension Math {

    struct Circle {
        let center: CGPoint
        let radius: CGFloat

        func point(angle: CGFloat) -> CGPoint {
            CGPoint(
                x: (radius * sin(angle)) + center.x,
                y: (radius * cos(angle)) + center.y
            )
        }

        func points(count: Int, offset: CGFloat) -> [CGPoint] {
            let sectorLength = 2.0 * .pi / CGFloat(count)

            return (0..<count).map({ (sectorIndex) -> CGPoint in
                let idx = CGFloat(sectorIndex)
                let x = center.x + radius * cos((sectorLength * idx) + offset)
                let y = center.y + radius * sin((sectorLength * idx) + offset)
                return CGPoint(x: x, y: y)
            })
        }

        var frame: CGRect {
            CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)
        }
    }

}
