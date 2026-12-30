import Foundation

/// Gjør om vanlig tekst til et kjøp, for når kvitteringen er glemt:
/// «2 melk, brød 39,90 og 3 tec7 hvit på Byggmax i går, totalt 640».
enum QuickEntry {
    struct Result {
        var store: String?
        var storeType: StoreType?
        var date: Date?
        var total: Ore?
        var lines: [ReceiptLine] = []
    }

    private static let weekdays = ["søndag", "mandag", "tirsdag", "onsdag", "torsdag", "fredag", "lørdag"]
    private static let numbers: [String: Double] = ["en": 1, "ett": 1, "et": 1, "ei": 1, "to": 2, "tre": 3, "fire": 4, "fem": 5, "seks": 6,
                                                    "sju": 7, "syv": 7, "åtte": 8, "ni": 9, "ti": 10, "elleve": 11, "tolv": 12, "tjue": 20]
    private static let price = #"(\d{1,3}(?:[ .]\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)"#

    static func parse(_ input: String, data: AppData, now: Date = Date()) -> Result {
        var out = Result()
        var t = " " + TextTools.clean(input) + " "
        let c = Fmt.calendar

        // Dato
        if let d = ReceiptParser.dates(in: t).first {
            out.date = d
            t = Rx.replace(ReceiptParser.datePattern + #"|(?<!\d)\d{1,2}\.?\s?(?:jan|feb|mar|apr|mai|jun|jul|aug|sep|okt|nov|des)[a-z]*\.?\s?20\d{2}"#, in: t, with: " ")
        } else if Rx.test(#"\bi forgårs\b"#, t) { out.date = c.date(byAdding: .day, value: -2, to: now); t = Rx.replace(#"\bi forgårs\b"#, in: t, with: " ") }
        else if Rx.test(#"\bi går\b"#, t) { out.date = c.date(byAdding: .day, value: -1, to: now); t = Rx.replace(#"\bi går\b"#, in: t, with: " ") }
        else if Rx.test(#"\bi dag\b"#, t) { out.date = now; t = Rx.replace(#"\bi dag\b"#, in: t, with: " ") }
        else if let m = Rx.first(#"\b(?:på\s+|sist\s+|forrige\s+)?("# + weekdays.joined(separator: "|") + #")\b"#, in: t), let w = weekdays.firstIndex(of: m[1].lowercased()) {
            let back = (c.component(.weekday, from: now) - 1 - w + 7) % 7
            out.date = c.date(byAdding: .day, value: -(back == 0 ? 7 : back), to: now)
            t = t.replacingOccurrences(of: m[0], with: " ")
        }

        // Totalsum
        if let m = Rx.first(#"\b(?:totalt|til sammen|tilsammen|sum|alt kostet|kostet til sammen|i alt)\s*(?:på|:|ble|var)?\s*"# + price + #"\s*(?:kr(?:oner)?\b)?"#, in: t) {
            out.total = Fmt.parse(m[1]); t = t.replacingOccurrences(of: m[0], with: " , ")
        }

        // Butikk
        let own = Set(data.receipts.map(\.store)).sorted { $0.count > $1.count }
        for s in own where s.count >= 2 {
            if let m = Rx.first(#"\s(?:på|hos|fra|i|ved)?\s*"# + NSRegularExpression.escapedPattern(for: s) + #"(?=[\s,.])"#, in: t) {
                out.store = s; out.storeType = data.receipts.first { $0.store == s }?.storeType
                t = t.replacingOccurrences(of: m[0], with: " , "); break
            }
        }
        if out.store == nil {
            search: for m in Rx.all(#"\b(?:på|hos|fra)\s+([a-zæøå0-9&'.\-]+(?:\s+[a-zæøå0-9&'.\-]+){0,2})"#, in: t) {
                let words = m[1].split(separator: " ").map(String.init)
                for n in stride(from: words.count, through: 1, by: -1) {
                    let name = words.prefix(n).joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: ".,"))
                    guard let known = Stores.detect(in: [name]) else { continue }
                    // Ta ikke med flere ord enn navnet trenger.
                    let shorter = n > 1 && Stores.detect(in: [words.prefix(n - 1).joined(separator: " ")])?.name == known.name
                    if shorter { continue }
                    out.store = known.name; out.storeType = known.type
                    let head = m[0].prefix { $0 != " " }
                    t = t.replacingOccurrences(of: head + " " + words.prefix(n).joined(separator: " "), with: " , ")
                    break search
                }
            }
            if out.store == nil, let m = Rx.first(#"\b(?:hos|på)\s+([A-ZÆØÅ][\wæøåÆØÅ&'-]+)"#, in: t), m[1].first?.isUppercase == true {
                out.store = m[1]; t = t.replacingOccurrences(of: m[0], with: " , ")
            }
        }
        t = Rx.replace(#"\b(jeg|vi|kjøpte|handlet|har|kjøpt|for)\b"#, in: t, with: " ")

        // Varer
        for part in Rx.replace(#"(?:,(?!\d)|;|\n|\s+og\s+|\s\+\s|\s&\s)"#, in: t, with: "|").split(separator: "|") {
            var s = String(part).trimmingCharacters(in: CharacterSet(charactersIn: " .,"))
            guard !s.isEmpty else { continue }
            if let a = Fmt.parse(s.replacingOccurrences(of: "kroner", with: "kr")) { if out.total == nil { out.total = a }; continue }
            var qty = 1.0, unit = "stk", amount: Ore?, each = false
            if let m = Rx.first(#"^(\d+(?:[.,]\d+)?)\s*(?:("# + ReceiptParser.units + #")\b\.?|x\b)?\s*(?=[a-zæøå])"#, in: s), let q = Fmt.parseNumber(m[1]), q > 0 {
                qty = q; unit = ReceiptParser.canonicalUnit(m[2]) ?? "stk"; s = String(s.dropFirst(m[0].count))
            } else if let w = s.split(separator: " ").first.map({ $0.lowercased() }), let q = numbers[w], s.count > w.count + 1 {
                qty = q; s = String(s.dropFirst(w.count + 1))
                if let m = Rx.first(#"^("# + ReceiptParser.units + #")\b\s+(?=[a-zæøå])"#, in: s) { unit = ReceiptParser.canonicalUnit(m[1]) ?? "stk"; s = String(s.dropFirst(m[0].count)) }
            }
            if let m = Rx.first(#"\s*(à|á|til|@)?\s+"# + price + #"\s*(kr(?:oner)?|,-)?\s*(per stk|pr stk|stykket|stykk|stk|hver)?\s*$"#, in: s), let a = Fmt.parse(m[2]),
               !m[1].isEmpty || !m[3].isEmpty || !m[4].isEmpty || !Rx.test(#"^(95|98)$"#, m[2]) {
                amount = a; each = !m[4].isEmpty || m[1] == "à" || m[1] == "á" || m[1] == "@"
                s = String(s.dropLast(m[0].count))
            }
            s = s.trimmingCharacters(in: CharacterSet(charactersIn: " .,:-"))
            if s.isEmpty {
                // Bare et beløp: «Kiwi 430»
                if let a = amount, out.total == nil { out.total = a }
                continue
            }
            if let a = Fmt.parse(s) { if out.total == nil { out.total = a }; continue }
            guard ReceiptParser.hasName(s), !Rx.test(#"^(kr|kroner|på|hos|i)$"#, s) else { continue }
            var line = ReceiptLine(raw: s, name: s.capitalizedFirst, quantity: qty, unit: unit, total: 0)
            if let a = amount { line.total = each ? Int((Double(a) * qty).rounded()) : a }
            else { fill(&line, data: data, store: out.store) }
            out.lines.append(line)
        }
        return out
    }

    /// Henter siste kjente pris, helst fra samme butikk. Finnes ingen, markeres prisen som ukjent.
    static func fill(_ line: inout ReceiptLine, data: AppData, store: String?) {
        line.priceUnknown = true; line.estimated = nil; line.total = 0
        guard let p = suggestions(line.name, data: data, limit: 1).first(where: { exact($0, line.name) }) else { return }
        line.productID = p.id
        let list = data.purchases().filter { $0.line.productID == p.id && $0.line.hasPrice && $0.line.total > 0 }.sorted { $0.date > $1.date }
        guard let last = list.first(where: { $0.store == store }) ?? list.first else { return }
        if last.line.unit != line.unit { if line.quantity == 1 { line.unit = last.line.unit } else { return } }
        line.total = Int((Double(last.line.unitPrice) * line.quantity).rounded())
        line.priceUnknown = nil; line.estimated = true
    }

    private static func exact(_ p: Product, _ name: String) -> Bool {
        let k = Matcher.key(name)
        return p.aliases.contains(k) || Matcher.compare(Matcher.signature(p.name), Matcher.signature(name)) != .different
            || k.split(separator: " ").allSatisfy { w in Matcher.key(p.name).split(separator: " ").contains { Matcher.sameWord(String($0), String(w)) } }
    }

    /// Varer du har kjøpt før som passer med det du skriver, de vanligste først.
    static func suggestions(_ text: String, data: AppData, limit: Int = 6) -> [Product] {
        let words = Matcher.key(text).split(separator: " ").map(String.init)
        guard !words.isEmpty, words[0].count >= 2 else { return [] }
        var counts: [UUID: Int] = [:]
        for r in data.receipts { for l in r.lines { if let p = l.productID { counts[p, default: 0] += 1 } } }
        return data.products.filter { p in
            let have = (Matcher.key(p.name) + " " + p.aliases.joined(separator: " ") + " " + TextTools.normalize(p.group)).split(separator: " ")
            return words.allSatisfy { w in have.contains { $0.hasPrefix(w) || Matcher.sameWord(String($0), w) } }
        }.sorted { (counts[$0.id] ?? 0, $1.name) > (counts[$1.id] ?? 0, $0.name) }.prefix(limit).map { $0 }
    }
}
