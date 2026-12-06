import SwiftUI
import UIKit

struct RGBA: Codable, Hashable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double

    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        if s.count == 8 {
            self.init(Double((v >> 24) & 0xFF) / 255, Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        } else {
            self.init(Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255, 1)
        }
    }

    static func hsb(_ h: Double, _ s: Double, _ b: Double, _ a: Double = 1) -> RGBA {
        let ui = UIColor(hue: h, saturation: s, brightness: b, alpha: a)
        var r: CGFloat = 0, g: CGFloat = 0, bb: CGFloat = 0, aa: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &bb, alpha: &aa)
        return RGBA(Double(r), Double(g), Double(bb), Double(aa))
    }

    var hsbComponents: (h: Double, s: Double, b: Double) {
        let ui = UIColor(red: r, green: g, blue: b, alpha: a)
        var h: CGFloat = 0, s: CGFloat = 0, br: CGFloat = 0, al: CGFloat = 0
        ui.getHue(&h, saturation: &s, brightness: &br, alpha: &al)
        return (Double(h), Double(s), Double(br))
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }
    var opaque: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }

    var hex: String {
        func c(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }

    func withAlpha(_ alpha: Double) -> RGBA { RGBA(r, g, b, alpha) }

    static let white = RGBA(1, 1, 1)
    static let black = RGBA(0, 0, 0)
}
