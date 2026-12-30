import Foundation

/// Formatering og tolking av norske beløp, mengder og datoer.
enum Fmt {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "nb_NO")
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()

    static let months = ["januar", "februar", "mars", "april", "mai", "juni", "juli",
                         "august", "september", "oktober", "november", "desember"]

    private static func grouped(_ n: Int) -> String {
        let s = String(n)
        var out = ""
        for (i, ch) in s.enumerated() {
            if i > 0 && (s.count - i) % 3 == 0 { out += "\u{00A0}" }
            out.append(ch)
        }
        return out
    }

    /// «1 234,50 kr». Hele kroner vises uten desimaler hvis `exact` er usann.
    static func kr(_ ore: Ore, exact: Bool = true) -> String {
        let sign = ore < 0 ? "−" : ""
        let a = abs(ore)
        if !exact { return sign + grouped((a + 50) / 100) + "\u{00A0}kr" }
        let rest = a % 100
        return sign + grouped(a / 100) + "," + (rest < 10 ? "0" : "") + "\(rest)\u{00A0}kr"
    }

    static func plain(_ ore: Ore) -> String {
        let a = abs(ore), rest = a % 100
        return (ore < 0 ? "-" : "") + "\(a / 100)," + (rest < 10 ? "0" : "") + "\(rest)"
    }

    static func number(_ v: Double, decimals: Int = 3) -> String {
        var f = 1.0
        for _ in 0..<decimals { f *= 10 }
        let r = (abs(v) * f).rounded() / f
        let whole = Int(r)
        var frac = Int(((r - Double(whole)) * f).rounded())
        var s = grouped(whole)
        if frac > 0 {
            var digits = String(frac)
            while digits.count < decimals { digits = "0" + digits }
            while digits.hasSuffix("0") { digits.removeLast(); frac /= 10 }
            s += "," + digits
        }
        return (v < 0 && r > 0 ? "−" : "") + s
    }

    static func qty(_ q: Double, _ unit: String) -> String { number(q) + "\u{00A0}" + unit }

    static func date(_ d: Date) -> String {
        let c = calendar.dateComponents([.day, .month, .year], from: d)
        return "\(c.day!). \(months[c.month! - 1]) \(c.year!)"
    }

    static func shortDate(_ d: Date) -> String {
        let c = calendar.dateComponents([.day, .month, .year], from: d)
        return String(format: "%02d.%02d.%04d", c.day!, c.month!, c.year!)
    }

    static func dayMonth(_ d: Date) -> String {
        let c = calendar.dateComponents([.day, .month], from: d)
        return "\(c.day!). \(months[c.month! - 1].prefix(3))"
    }

    static func month(_ d: Date) -> String {
        let c = calendar.dateComponents([.month, .year], from: d)
        return "\(months[c.month! - 1]) \(c.year!)"
    }

    /// Tolker det brukeren skriver: «1 234,50», «1234.5», «99,-».
    static func parse(_ text: String) -> Ore? {
        var s = text.lowercased().replacingOccurrences(of: "kr", with: "")
        s = s.filter { !$0.isWhitespace && $0 != "\u{00A0}" }
        if s.hasSuffix(",-") || s.hasSuffix(".-") { s = String(s.dropLast(2)) }
        s = s.replacingOccurrences(of: "−", with: "-")
        if s.contains(",") { s = s.replacingOccurrences(of: ".", with: "") }
        s = s.replacingOccurrences(of: ",", with: ".")
        guard let v = Double(s), v.isFinite, abs(v) < 1e10 else { return nil }
        return Int((v * 100).rounded())
    }

    static func parseNumber(_ text: String) -> Double? {
        let s = text.filter { !$0.isWhitespace }.replacingOccurrences(of: ",", with: ".")
        guard let v = Double(s), v.isFinite, abs(v) < 1e8 else { return nil }
        return v
    }
}

extension String {
    /// Første bokstav stor, resten uendret.
    var capitalizedFirst: String { isEmpty ? self : prefix(1).uppercased() + dropFirst() }
}
