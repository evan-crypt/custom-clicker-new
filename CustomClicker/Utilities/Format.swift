import Foundation

enum Fmt {
    static let shortSuffixes = ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg"]
    static let wordSuffixes = ["", "thousand", "million", "billion", "trillion", "quadrillion", "quintillion", "sextillion", "septillion", "octillion", "nonillion", "decillion", "undecillion", "duodecillion", "tredecillion", "quattuordecillion", "quindecillion", "sexdecillion", "septendecillion", "octodecillion", "novemdecillion", "vigintillion"]

    private static let grouping: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    static func number(_ value: Double, style: NumberStyle, decimals: Int, whole: Bool = false) -> String {
        guard value.isFinite else { return "∞" }
        let sign = value < 0 ? "-" : ""
        let a = abs(value)
        if a < 1000 {
            if whole { return sign + String(format: "%.0f", floor(a)) }
            if a == floor(a) { return sign + String(format: "%.0f", a) }
            return sign + trim(String(format: "%.1f", a))
        }
        let d = max(0, min(decimals, 4))
        switch style {
        case .full:
            if a < 1e21 { return sign + (grouping.string(from: NSNumber(value: floor(a))) ?? "\(a)") }
            return sign + scientific(a, d)
        case .scientific:
            return sign + scientific(a, d)
        case .short, .words:
            let exp = Int(floor(log10(a) / 3))
            let list = style == .short ? shortSuffixes : wordSuffixes
            guard exp < list.count else { return sign + scientific(a, d) }
            let m = a / pow(10, Double(exp * 3))
            let mantissa = trim(String(format: "%.\(d)f", floor(m * pow(10, Double(d))) / pow(10, Double(d))))
            return sign + mantissa + (style == .short ? list[exp] : " " + list[exp])
        }
    }

    static func scientific(_ a: Double, _ d: Int) -> String {
        let e = Int(floor(log10(a)))
        let m = a / pow(10, Double(e))
        return trim(String(format: "%.\(d)f", m)) + "e\(e)"
    }

    static func trim(_ s: String) -> String {
        guard s.contains(".") else { return s }
        var t = s
        while t.hasSuffix("0") { t.removeLast() }
        if t.hasSuffix(".") { t.removeLast() }
        return t
    }

    static func duration(_ seconds: Double) -> String {
        let s = Int(max(seconds, 0))
        let d = s / 86400, h = (s % 86400) / 3600, m = (s % 3600) / 60, sec = s % 60
        if d > 0 { return "\(d)d \(h)h" }
        if h > 0 { return "\(h)h \(m)m" }
        if m > 0 { return "\(m)m \(sec)s" }
        return "\(sec)s"
    }

    static func plain(_ v: Double, _ digits: Int = 0) -> String {
        trim(String(format: "%.\(digits)f", v))
    }
}
