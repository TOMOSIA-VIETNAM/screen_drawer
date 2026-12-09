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

extension NSBezierPath {
    func lastPoints(upTo count: Int) -> [CGPoint] {
        var output: [CGPoint] = []

        for i in stride(from: 1, to: elementCount, by: 1) {
            var points = [CGPoint](repeating: .zero, count: 3)

            if element(at: elementCount - i, associatedPoints: &points) == .lineTo {
                output.append(points[0])
            }

            if output.count >= count { break }
        }

        return output
    }

    func addQuadCurve(to endPoint: CGPoint, controlPoint: CGPoint) {
        let startPoint = currentPoint
        let controlPoint1 = CGPoint(x: startPoint.x + (controlPoint.x - startPoint.x) * 2.0 / 3.0, y: startPoint.y + (controlPoint.y - startPoint.y) * 2.0 / 3.0)
        let controlPoint2 = CGPoint(x: endPoint.x + (controlPoint.x - endPoint.x) * 2.0 / 3.0, y: endPoint.y + (controlPoint.y - endPoint.y) * 2.0 / 3.0)
        curve(to: endPoint, controlPoint1: controlPoint1, controlPoint2: controlPoint2)
    }
}

extension NSBezierPath {
    /// A `CGPath` object representing the current `NSBezierPath`.
    var cgPath: CGPath {
        let path = CGMutablePath()
        let points = UnsafeMutablePointer<NSPoint>.allocate(capacity: 3)

        if elementCount > 0 {
            var didClosePath = true

            for index in 0 ..< elementCount {
                let pathType = element(at: index, associatedPoints: points)

                switch pathType {
                case .moveTo:
                    path.move(to: points[0])
                case .lineTo:
                    path.addLine(to: points[0])
                    didClosePath = false
                case .curveTo:
                    path.addCurve(to: points[2], control1: points[0], control2: points[1])
                    didClosePath = false
                case .closePath:
                    path.closeSubpath()
                    didClosePath = true
                @unknown default:
                    // macOS 14 added quadratic elements: points[0] is the control point, points[1] the end
                    if #available(macOS 14, *), pathType == .quadraticCurveTo {
                        path.addQuadCurve(to: points[1], control: points[0])
                        didClosePath = false
                    }
                }
            }

            if !didClosePath { path.closeSubpath() }
        }

        points.deallocate()
        return path
    }

    func interpolatePointsWithHermite(interpolationPoints: [CGPoint], alpha: CGFloat = 1.0 / 3.0) {
        guard !interpolationPoints.isEmpty else { return }
        move(to: interpolationPoints[0])

        let n = interpolationPoints.count - 1

        for index in 0 ..< n {
            var currentPoint = interpolationPoints[index]
            var nextIndex = (index + 1) % interpolationPoints.count
            var prevIndex = index == 0 ? interpolationPoints.count - 1 : index - 1
            var previousPoint = interpolationPoints[prevIndex]
            var nextPoint = interpolationPoints[nextIndex]
            let endPoint = nextPoint
            var mx: CGFloat
            var my: CGFloat

            if index > 0 {
                mx = (nextPoint.x - previousPoint.x) / 2.0
                my = (nextPoint.y - previousPoint.y) / 2.0
            } else {
                mx = (nextPoint.x - currentPoint.x) / 2.0
                my = (nextPoint.y - currentPoint.y) / 2.0
            }

            let controlPoint1 = CGPoint(x: currentPoint.x + mx * alpha, y: currentPoint.y + my * alpha)
            currentPoint = interpolationPoints[nextIndex]
            nextIndex = (nextIndex + 1) % interpolationPoints.count
            prevIndex = index
            previousPoint = interpolationPoints[prevIndex]
            nextPoint = interpolationPoints[nextIndex]

            if index < n - 1 {
                mx = (nextPoint.x - previousPoint.x) / 2.0
                my = (nextPoint.y - previousPoint.y) / 2.0
            } else {
                mx = (currentPoint.x - previousPoint.x) / 2.0
                my = (currentPoint.y - previousPoint.y) / 2.0
            }

            let controlPoint2 = CGPoint(x: currentPoint.x - mx * alpha, y: currentPoint.y - my * alpha)
            curve(to: endPoint, controlPoint1: controlPoint1, controlPoint2: controlPoint2)
        }
    }
}
