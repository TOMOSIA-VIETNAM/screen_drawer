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

final class RenderableLine: Renderable {
    enum Metrics {
        static let arrowRadius = 18.f
        static let highlighterAlpha: CGFloat = 0.35
        static let highlighterWidthFactor = 3.f
        static let highlighterMinWidth = 16.f
    }

    let isArrow: Bool
    /// A wide, translucent freehand stroke (Shift keeps it straight). Never an arrow.
    let isHighlighter: Bool
    /// Every point the line passes through, in drawing order, starting at the mouse-down origin.
    /// Plain lines are rebuilt from them as a smooth curve; both kinds use them for hit testing and Shift.
    var interpolationPoints = [CGPoint]()

    private(set) var arrowHead = NSBezierPath()

    override var actionName: String {
        if isHighlighter {
            return Copy("renderable.type.highlighter")
        } else if isArrow {
            return Copy("renderable.type.arrow")
        } else {
            return Copy("renderable.type.line")
        }
    }

    override var autoRespondsToFill: Bool { false }

    required init(origin: CGPoint, isArrow: Bool, isHighlighter: Bool = false) {
        interpolationPoints = [origin]
        self.isArrow = isArrow
        self.isHighlighter = isHighlighter
        let newPath = NSBezierPath()
        newPath.move(to: origin)
        super.init(path: newPath)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        die()
    }

    override func render() {
        defer {
            super.render()
            renderArrow()
        }

        guard didUpdateSinceLastRender else { return }

        // The following is all about the arrow
        guard isArrow else { return }

        // Only show the arrow if we have more than 5 points
        guard path.elementCount > 5 else { return }

        var angle: CGFloat?

        if isModified {
            guard let origin = interpolationPoints.first, let tip = interpolationPoints.last else { return }
            angle = Math.Line(from: tip, to: origin).slope
        } else {
            // Only draw the arrow head if we have at least x points to average
            for point in path.lastPoints(upTo: 50) {
                let line = Math.Line(from: path.currentPoint, to: point)

                // If the distance is too short, ignore this. Kind of smooth out the jittering.
                guard line.length >= Metrics.arrowRadius else { continue }

                angle = line.slope
                break
            }
        }

        guard let slope = angle else { return }

        let arrowTip = path.currentPoint

        // To draw the two base point of the arrow isoceles, imagine a circle with the tip at the center
        let circleAroundTip = Math.Circle(center: arrowTip, radius: Metrics.arrowRadius)
        let arrowLeft = circleAroundTip.point(angle: -slope - (.pi * 0.35))
        let arrowRight = circleAroundTip.point(angle: -slope - (.pi * 0.65))

        arrowHead = NSBezierPath()
        arrowHead.move(to: arrowLeft)
        arrowHead.line(to: arrowTip)
        arrowHead.line(to: arrowRight)

        if fillColor != nil {
            arrowHead.close()
        }
    }

    func renderArrow() {
        guard isArrow else { return }
        arrowHead.fill()
        arrowHead.lineWidth = lineWidth
        arrowHead.lineCapStyle = .round
        arrowHead.stroke()
    }

    override func mouseMoved(to point: CGPoint) {
        interpolationPoints.append(point)

        if isArrow {
            path.line(to: point)
        } else {
            path.removeAllPoints()
            path.interpolatePointsWithHermite(interpolationPoints: interpolationPoints)
        }

        // Size the frame after the path includes the new point
        super.mouseMoved(to: point)
    }

    override func translate(by distance: CGPoint) {
        interpolationPoints = interpolationPoints.map { $0.offset(x: distance.x, y: distance.y) }
        super.translate(by: distance)
    }

    override func pathToRender() -> NSBezierPath {
        if isModified {
            // Make this into a straight line from the origin to the last point
            guard interpolationPoints.count >= 2, let firstPoint = interpolationPoints.first, let lastPoint = interpolationPoints.last else { return super.pathToRender() }
            let straightPath = NSBezierPath()
            straightPath.move(to: firstPoint)
            straightPath.line(to: lastPoint)
            return straightPath
        } else {
            return super.pathToRender()
        }
    }

    /// A thin stroke is hard to grab, so a click within a few points of it counts as a hit
    override func intersects(point: CGPoint) -> Bool {
        guard interpolationPoints.count >= 2, let first = interpolationPoints.first, let last = interpolationPoints.last else { return false }
        let tolerance = max(lineWidth / 2 + 4, 8)

        if isArrow, !arrowHead.isEmpty, arrowHead.bounds.insetBy(dx: -tolerance, dy: -tolerance).contains(point) {
            return true
        }

        // Straight line mode only draws the chord from the first to the last point
        let points = isModified ? [first, last] : interpolationPoints
        return zip(points, points.dropFirst()).contains {
            Math.Line(from: $0, to: $1).distance(to: point) <= tolerance
        }
    }
}
