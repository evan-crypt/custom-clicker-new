import SwiftUI
import UIKit

struct PolygonShape: Shape {
    var sides: Int
    var rotation: Double = -90

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        for i in 0..<max(sides, 3) {
            let a = (rotation + Double(i) * 360 / Double(max(sides, 3))) * .pi / 180
            let pt = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

struct StarShape: Shape {
    var points: Int = 5
    var inner: Double = 0.5

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        let n = max(points, 3) * 2
        for i in 0..<n {
            let a = (-90 + Double(i) * 360 / Double(n)) * .pi / 180
            let rr = i.isMultiple(of: 2) ? r : r * inner
            let pt = CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY + h * 0.95))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.02, y: rect.minY + h * 0.32),
                   control1: CGPoint(x: rect.minX + w * 0.32, y: rect.minY + h * 0.78),
                   control2: CGPoint(x: rect.minX - w * 0.02, y: rect.minY + h * 0.55))
        p.addArc(center: CGPoint(x: rect.minX + w * 0.27, y: rect.minY + h * 0.28), radius: w * 0.25,
                 startAngle: .degrees(170), endAngle: .degrees(-10), clockwise: false)
        p.addArc(center: CGPoint(x: rect.minX + w * 0.73, y: rect.minY + h * 0.28), radius: w * 0.25,
                 startAngle: .degrees(190), endAngle: .degrees(10), clockwise: false)
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY + h * 0.95),
                   control1: CGPoint(x: rect.maxX + w * 0.02, y: rect.minY + h * 0.55),
                   control2: CGPoint(x: rect.minX + w * 0.68, y: rect.minY + h * 0.78))
        p.closeSubpath()
        return p
    }
}

enum AppClock {
    static let start = Date()
    static func elapsed(_ date: Date) -> Double { date.timeIntervalSince(start) }
}

extension Comparable {
    func clamped(_ lo: Self, _ hi: Self) -> Self { min(max(self, lo), hi) }
}

enum SymbolCache {
    private static var known: [String: Bool] = [:]

    static func name(_ symbol: String, fallback: String = "questionmark.square.dashed") -> String {
        if let ok = known[symbol] { return ok ? symbol : fallback }
        let ok = !symbol.isEmpty && UIImage(systemName: symbol) != nil
        known[symbol] = ok
        return ok ? symbol : fallback
    }
}
