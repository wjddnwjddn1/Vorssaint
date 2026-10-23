// SPDX-License-Identifier: GPL-3.0-or-later
// Local Intel backport: pointer-edge placement using existing layout actions.
import Foundation
import CoreGraphics

enum LocalEdgeSnapZone: Equatable {
    case left, right, maximize, topLeft, topRight, bottomLeft, bottomRight
}

enum LocalEdgeSnapGeometry {
    static func zone(point: CGPoint, screen: CGRect) -> LocalEdgeSnapZone? {
        guard screen.contains(point) else { return nil }
        let left = point.x - screen.minX <= 20
        let right = screen.maxX - point.x <= 20
        let top = screen.maxY - point.y <= 20
        let bottom = point.y - screen.minY <= 20
        let nearLeft = point.x - screen.minX <= 80
        let nearRight = screen.maxX - point.x <= 80
        let nearTop = screen.maxY - point.y <= 80
        let nearBottom = point.y - screen.minY <= 80
        if (left && nearTop) || (top && nearLeft) { return .topLeft }
        if (right && nearTop) || (top && nearRight) { return .topRight }
        if (left && nearBottom) || (bottom && nearLeft) { return .bottomLeft }
        if (right && nearBottom) || (bottom && nearRight) { return .bottomRight }
        if left { return .left }
        if right { return .right }
        if top { return .maximize }
        return nil
    }

    static func movedWithoutResize(original: CGRect, current: CGRect) -> Bool {
        abs(current.width - original.width) < 4 && abs(current.height - original.height) < 4
            && hypot(current.minX - original.minX, current.minY - original.minY) > 6
    }
}
