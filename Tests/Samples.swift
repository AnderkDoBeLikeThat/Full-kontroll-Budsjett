import Foundation
#if canImport(FullKontroll)
@testable import FullKontroll
#endif

/// Lager tilfeldige, men like, kvitteringer for hver kjøring, og kan legge på lesefeil.
enum Samples {
    struct Random { var state: UInt64; mutating func next() -> Double { state = state &* 6364136223846793005 &+ 1442695040888963407; return Double(state >> 33) / Double(1 << 31) } }

    struct Sample { var text: String; var store: String; var total: Ore; var lines: [(String, Double, Ore)] }

    static let catalog: [(String, StoreType, [(String, Double)])] = [
        ("REMA 1000 SAGENE", .dagligvare, [("TINE RØMME 35% 300G", 27.9), ("KJØTTDEIG 14% 400G", 59.9), ("GROVBRØD", 38.5), ("NORVEGIA 1KG", 139), ("TOALETTPAPIR 8PK", 54.9), ("LETTMELK 1L", 21.9), ("SMØR TINE 500G", 49.9), ("KYLLINGFILET 800G", 119.9)]),
        ("KIWI 505 TORSHOV", .dagligvare, [("COCA-COLA 1,5L", 32.9), ("PEPSI MAX 1,5L", 29.9), ("GRANDIOSA ORIGINAL", 44.9), ("EGG 12STK", 47.9), ("BLÅBÆR 125G", 29.9), ("KNEKKEBRØD SESAM", 25.4), ("HVITLØK", 9.9)]),
        ("BYGGMAX ALNABRU", .byggevare, [("OSB-3 PLATE 12X1220X2440MM", 249), ("TEC7 FUGEMASSE HVIT 310ML", 159), ("GIPSPLATE 13X1200X2400MM", 119), ("TRESKRUE 4,2X55 250STK", 129), ("GLAVA ISOLASJON 98MM", 329), ("AVLØPSRØR 110MM 2M", 189)]),
        ("BILTEMA", .bil, [("ARBEIDSHANSKER STR 10", 39.9), ("MASKERINGSTAPE 38MM", 29.9), ("SPYLERVÆSKE 4L", 49.9), ("BITSSETT 32 DELER", 99.9)])
    ]

    static func make(_ i: Int) -> Sample {
        var rng = Random(state: UInt64(i * 7919 + 13))
        for _ in 0..<4 { _ = rng.next() }
        let shop = catalog[i % catalog.count]
        func pad(_ a: String, _ b: String) -> String { a + String(repeating: " ", count: max(2, 40 - a.count - b.count)) + b }
        var body = "", sum = 0, lines: [(String, Double, Ore)] = []
        let n = 3 + Int(rng.next() * 9)
        for _ in 0..<n {
            let p = shop.2[Int(rng.next() * Double(shop.2.count))]
            let price = Int((p.1 * 100).rounded()), q = rng.next() < 0.35 ? 2 + Int(rng.next() * 11) : 1
            if lines.contains(where: { $0.0 == p.0 }) { continue }
            sum += price * q; lines.append((p.0, Double(q), price * q))
            if q > 1 {
                switch i % 3 {
                case 0: body += p.0 + "\n" + pad("  \(q) x \(Fmt.plain(price))", Fmt.plain(price * q)) + "\n"
                case 1: body += pad(p.0, Fmt.plain(price * q)) + "\n  \(q) stk x \(Fmt.plain(price))\n"
                default: body += pad(p.0, "") + "\n" + pad("  \(q) STK à \(Fmt.plain(price))", Fmt.plain(price * q)) + "\n"
                }
            } else { body += pad(p.0, Fmt.plain(price)) + "\n" }
        }
        let text = "\(shop.0)\nStorgata 12, 0184 Oslo\nKvittering \(1000 + i)   12.03.2026 17:45\n\n\(body)\n\(pad(i % 2 == 0 ? "SUM" : "TOTALT NOK", Fmt.plain(sum)))\n\(pad("BankAxept", Fmt.plain(sum)))\nTakk for handelen"
        return Sample(text: text, store: Stores.detect(in: [shop.0])!.name, total: sum, lines: lines)
    }

    /// Feil av samme slag som tekstgjenkjenningen gjør på slitte kvitteringer.
    static func damage(_ text: String, rate: Double, rng: inout Random) -> String {
        let marks = ["•", ".", ",", ":", "'", "*"]
        let mix: [Character: [String]] = ["0": ["O", "8", "6"], "1": ["I", "l", "7"], "5": ["S", "6"], "8": ["3", "B"], "3": ["8"], "9": ["g", "0"], ",": [".", ";", ":", ".,", ", "], "M": ["Ṃ"], "T": ["I"], "Ø": ["O"], "x": [".x", "x.", "n"], "e": ["ę"], "à": ["a", ".à", "à:"], " ": [" .", ". ", " • "]]
        var out: [String] = []
        for line in text.components(separatedBy: "\n") {
            if line.trimmingCharacters(in: .whitespaces).isEmpty { continue }
            if rng.next() < rate * 0.8 { continue }                       // raden ble borte
            var t = ""
            var spaces = 0
            for c in line {
                spaces = c == " " ? spaces + 1 : 0
                if spaces < 2, let m = mix[c], rng.next() < rate { t += m[Int(rng.next() * Double(m.count))] } else { t.append(c) }
            }
            if rng.next() < rate * 5 { t = marks[Int(rng.next() * 6)] + " " + t }
            if rng.next() < rate * 5 { t += marks[Int(rng.next() * 6)] }
            out.append(t)
        }
        return out.joined(separator: "\n")
    }

    /// Alt som er feil i et svar, skrevet slik at det kan leses i loggen.
    static func problems(_ r: ParsedReceipt, _ s: Sample) -> (list: [String], found: Int, quantities: Int) {
        var wrong: [String] = [], found = 0, quantities = 0, left = r.lines
        if r.total != s.total { wrong.append("sum \(r.total ?? -1) mot \(s.total)") }
        if r.store != s.store { wrong.append("butikk \(r.store ?? "-")") }
        if r.date.map({ Fmt.shortDate($0) }) != "12.03.2026" { wrong.append("dato") }
        func key(_ x: String) -> String { TextTools.normalize(x).replacingOccurrences(of: " ", with: "") }
        for l in s.lines {
            if let j = left.firstIndex(where: { $0.total == l.2 && TextTools.distance(key($0.name), key(l.0), limit: 7) <= 6 }) {
                found += 1
                if left[j].quantity == l.1 { quantities += 1 } else { wrong.append("antall \(l.0): \(left[j].quantity) mot \(l.1)") }
                left.remove(at: j)
            } else { wrong.append("mangler \(l.0) \(l.2)") }
        }
        for x in left { wrong.append("ekstra \(x.name) \(x.total)") }
        return (wrong, found, quantities)
    }
}
