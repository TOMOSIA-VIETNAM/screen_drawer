//
//  NSBezierPath+Extension.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 10/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

extension NSBezierPath {
    func lastPoints(upTo count: Int) -> [CGPoint] {
        var output: [CGPoint] = []

        for i in 1 ..< elementCount {
            var points = [CGPoint](repeating: .zero, count: 3)

            if element(at: elementCount - i, associatedPoints: &points) == .lineTo {
                output.append(points[0])
            }

            if output.count >= count { break }
        }

        return output
    }

    var points: [CGPoint] {
        var output: [CGPoint] = []

        for i in 1 ..< elementCount {
            var points = [CGPoint](repeating: .zero, count: 3)

            if element(at: elementCount - i, associatedPoints: &points) == .lineTo {
                output.append(points[0])
            }
        }

        return output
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
                    break
                }
            }

            if !didClosePath { path.closeSubpath() }
        }

        points.deallocate()
        return path
    }
}
