//
//  CGPoint.swift
//  ScreenDrawer
//
//  Created by Mac on 02/01/2024.
//  Copyright © 2024 Max Chuquimia. All rights reserved.
//

import Foundation

func - (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
    return CGPoint(x: lhs.x - rhs.x, y: lhs.y - rhs.y)
}

func + (lhs: CGPoint, rhs: CGPoint) -> CGPoint {
    return CGPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
}
