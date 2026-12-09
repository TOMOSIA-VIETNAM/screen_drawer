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

    struct Line {
        let a: CGPoint
        let b: CGPoint
        
        init(from a: CGPoint, to b: CGPoint) {
            self.a = a
            self.b = b
        }
        
        var length: CGFloat {
            sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
        }
        
        var slope: CGFloat {
            atan2(a.y - b.y, a.x - b.x)
        }

        var midpoint: CGPoint {
            CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        }
        
        /// Shortest distance from `point` to the segment between `a` and `b`
        func distance(to point: CGPoint) -> CGFloat {
            let dx = b.x - a.x
            let dy = b.y - a.y
            let lengthSquared = dx * dx + dy * dy
            guard lengthSquared > 0 else { return Line(from: a, to: point).length }
            let t = max(0, min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / lengthSquared))
            return Line(from: CGPoint(x: a.x + t * dx, y: a.y + t * dy), to: point).length
        }

        func point(distanceFromA: CGFloat) -> CGPoint {
            let circle = Circle(center: a, radius: distanceFromA)
            return circle.points(count: 1, offset:  slope).first!
        }
        
        // Modified version of https://stackoverflow.com/a/45931831/1153630
        func intersectionPoint(with line2: Line) throws -> CGPoint {
            
            enum Errors: Error {
                case parallel
                case intersectionError
            }
            
            let distance = (self.b.x - self.a.x) * (line2.b.y - line2.a.y) - (self.b.y - self.a.y) * (line2.b.x - line2.a.x)
            if distance == 0 {
                throw Errors.parallel
            }
            
            let u = ((line2.a.x - self.a.x) * (line2.b.y - line2.a.y) - (line2.a.y - self.a.y) * (line2.b.x - line2.a.x)) / distance
            let v = ((line2.a.x - self.a.x) * (self.b.y - self.a.y) - (line2.a.y - self.a.y) * (self.b.x - self.a.x)) / distance
            
            if (u < 0.0 || u > 1.0) {
                throw Errors.intersectionError
            }
            if (v < 0.0 || v > 1.0) {
                throw Errors.intersectionError
            }
            
            return CGPoint(x: self.a.x + u * (self.b.x - self.a.x), y: self.a.y + u * (self.b.y - self.a.y))
        }

    }

}
