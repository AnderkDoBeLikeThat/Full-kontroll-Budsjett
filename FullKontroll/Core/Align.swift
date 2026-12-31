import Foundation

/// Beløpene til høyre kan ligge høyere eller lavere enn varenavnet når bildet er skjevt eller papiret er bøyd.
/// Da havner «1 374,00» ved siden av feil vare. Her brukes rekkefølgen, antall × pris og summen til å finne riktig par.
extension ReceiptParser {
    private struct Entry {
        enum Kind { case item, discount, total, other }
        var kind: Kind
        /// Raden med navnet, og raden med antallet når det står for seg selv.
        var row: Int
        var countRow: Int?
        /// Antall × pris.
        var expected: Double?
    }
    private struct Amount { var value: Ore; var fragment: TextFragment; var row: Int; var y: Double }

    private static let onlyMoney = #"^\W*(?:kr\.?|nok)?\s*"# + money + #"\s*(?:kr\.?|nok)?\W*$"#

    /// Hvor godt varene henger sammen: antall × pris, summen og navn som faktisk er navn.
    struct Fit { var right = 0, wrong = 0, junk = 0, exact = false
        var points: Int { right * 3 - wrong * 3 - junk * 3 + (exact ? 5 : 0) }
        var perfect: Bool { exact && wrong == 0 && junk == 0 }
    }

    static func fit(_ rows: [TextRow], store: StoreType) -> Fit {
        var checks: [UUID: Double] = [:], lost = 0
        let (lines, end) = items(rows, store: store, checks: &checks, lost: &lost)
        var f = Fit()
        for l in lines {
            if let e = checks[l.id] { if agrees(l, e) { f.right += 1 } else { f.wrong += 1 } }
            if isCount(l.name) { f.junk += 1 }
        }
        f.wrong += lost
        if let t = findTotal(rows, lineSum: 0, from: end) { f.exact = !lines.isEmpty && abs(lines.reduce(0) { $0 + $1.total } - t) <= 50 }
        return f
    }

    /// Stemmer beløpet med antall × pris? Rabatt kan være trukket fra, og prisen kan stå uten mva.
    static func agrees(_ l: ReceiptLine, _ expected: Double) -> Bool {
        let t = Double(l.total), g = Double(l.total + l.discount)
        return near(expected, t) || near(expected, g) || near(expected * 1.25, t) || near(expected * 1.15, t)
    }

    /// «Antall: 12 stk 104.37 kr/stk» er aldri navnet på en vare.
    static func isCount(_ s: String) -> Bool {
        if looseCount(s) != nil { return true }
        let t = spellOut(s)
        guard t != s else { return false }
        return !hasName(Rx.replace(#"\d+(?:[.,]\d+)?\s*(?:"# + units + #")?\s*x\s*\d+(?:[ .]\d{3})*[.,]\d{2}(?:\s*(?:kr|nok))?"#, in: t, with: " "))
    }

    /// Radene slik de sannsynligvis står på papiret. Endres bare når det gir et bedre regnestykke.
    static func aligned(_ rows: [TextRow], store: StoreType) -> [TextRow] {
        guard rows.count >= 4 else { return rows }
        let now = fit(rows, store: store)
        if now.perfect { return rows }
        var best = (rows: rows, points: now.points)
        for atCount in [false, true] {
            guard let r = repaired(rows, store: store, atCount: atCount) else { continue }
            let f = fit(r, store: store)
            // Uten antall × pris å regne på må summen stemme.
            if f.points > best.points, f.exact || f.right >= 2 { best = (r, f.points) }
        }
        return best.rows
    }

    private static func repaired(_ rows: [TextRow], store: StoreType, atCount: Bool) -> [TextRow]? {
        func split(_ i: Int) -> (left: [TextFragment], amount: (Ore, TextFragment)?) {
            let f = rows[i].fragments
            guard let last = f.last, let m = Rx.first(onlyMoney, in: last.text), let v = amount(m[1]) else { return (f, nil) }
            let left = Array(f.dropLast())
            // «6 stk x  229,00»: det siste er stykkprisen, ikke summen.
            let whole = left.map(\.text).joined(separator: "  ")
            if Rx.test(#"(?:\s|^|\d)(?:x|à|á|@|\*)\s*$"#, whole) || (Rx.test(#"\d\s*(?:"# + units + #")\W*$"#, whole) && isCount(whole)) { return (f, nil) }
            return (left, (v, last))
        }
        let parts = rows.indices.map(split)
        guard let firstAmount = parts.firstIndex(where: { $0.amount != nil }) else { return nil }
        let start = max(0, firstAmount - 2)
        func low(_ i: Int) -> String { parts[i].left.map(\.text).joined(separator: "  ").lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " *=:-_")) }
        guard let totalRow = rows.indices.first(where: { i in i > firstAmount && Rx.test(totalWords, low(i)) && !Rx.test(notTotal, low(i)) && !Rx.test(subtotalWords, low(i)) }) else { return nil }

        var entries: [Entry] = []
        for i in start...totalRow {
            let t = low(i)
            if t.isEmpty { continue }
            if i == totalRow { entries.append(Entry(kind: .total, row: i)); continue }
            let it = item(from: parts[i].left.map(\.text).joined(separator: "  "), store: store)
            // Navn og beløp lest i ett: kolonnene er allerede riktige på denne kvitteringen.
            if hasName(it.name), !onlyAmounts(it.name) {
                if Rx.test(ignoreWords, t) || Rx.test(priceInfo, t) || Rx.test(datePattern, t) || isInfo(t) || Rx.test(payWords, t) || Rx.test(#"\b\d{4}\s+[a-zæøå]{2,}\s*$"#, t) { entries.append(Entry(kind: .other, row: i)); continue }
                if Rx.test(discountWords, t), Catalog.classify(it.name) == nil { entries.append(Entry(kind: .discount, row: i)); continue }
                if it.total != nil { return nil }
                var e = Entry(kind: .item, row: i)
                if let q = it.quantity, let p = it.price { e.expected = q * Double(p); e.countRow = i }
                entries.append(e)
            } else if let q = it.quantity, let p = it.price {
                guard let k = entries.lastIndex(where: { $0.kind == .item }), entries[k].countRow == nil else { return nil }
                entries[k].countRow = i; entries[k].expected = q * Double(p)
            }
        }
        var amounts: [Amount] = []
        for i in start...min(rows.count - 1, totalRow + 1) { if let a = parts[i].amount { amounts.append(Amount(value: a.0, fragment: a.1, row: i, y: Double(i))) } }
        guard entries.filter({ $0.kind == .item }).count >= 1, amounts.count >= 2 else { return nil }

        // Beløpet som er lik alle de foregående til sammen, er summen.
        var running = 0, sumAt: Int?
        for (k, a) in amounts.enumerated() { if k > 0, abs(running - a.value) <= 50 { sumAt = k; break }; running += a.value }

        let n = entries.count, m = amounts.count
        var top = (score: -Double.infinity, pairs: [(Int, Int)]())
        for shift in stride(from: -1.0, through: 1.0, by: 0.5) {
            func gain(_ e: Entry, _ k: Int) -> Double? {
                let a = amounts[k]
                let at = Double(atCount ? e.countRow ?? e.row : e.row)
                let far = abs(a.y - at - shift)
                guard far <= 3 else { return nil }
                var s = -0.3 * far
                switch e.kind {
                case .other: return nil
                case .discount: s += a.value < 0 ? 2.5 : 0.3
                case .total: if let sumAt { s += k == sumAt ? 4 : -3 } else { s += 0.5 }
                case .item:
                    if a.value < 0 || k == sumAt { return nil }
                    if let x = e.expected { s += near(x, Double(a.value)) ? 3 : Double(a.value) < x ? -1 : -3 } else { s += 1 }
                }
                return s
            }
            var t = [[Double]](repeating: [Double](repeating: 0, count: m + 1), count: n + 1)
            var from = [[Int]](repeating: [Int](repeating: 0, count: m + 1), count: n + 1)
            func skipEntry(_ e: Entry) -> Double { e.kind == .item ? -0.5 : e.kind == .total ? -1 : 0 }
            func skipAmount(_ k: Int) -> Double { amounts[k].row > totalRow || (sumAt.map { k > $0 } ?? false) ? 0 : -1 }
            for i in 0...n { for j in 0...m where i + j > 0 {
                var b = -Double.infinity, d = 0
                if i > 0 { b = t[i - 1][j] + skipEntry(entries[i - 1]); d = 1 }
                if j > 0, t[i][j - 1] + skipAmount(j - 1) > b { b = t[i][j - 1] + skipAmount(j - 1); d = 2 }
                if i > 0, j > 0, let g = gain(entries[i - 1], j - 1), t[i - 1][j - 1] + g > b { b = t[i - 1][j - 1] + g; d = 3 }
                t[i][j] = b; from[i][j] = d
            } }
            let score = t[n][m] - 0.1 * abs(shift)
            if score > top.score {
                var pairs: [(Int, Int)] = [], i = n, j = m
                while i > 0 || j > 0 { switch from[i][j] { case 1: i -= 1; case 2: j -= 1; default: pairs.append((i - 1, j - 1)); i -= 1; j -= 1 } }
                top = (score, pairs)
            }
        }
        guard !top.pairs.isEmpty else { return nil }

        var given: [Int: TextFragment] = [:], used: Set<Int> = []
        for (e, a) in top.pairs { given[atCount ? entries[e].countRow ?? entries[e].row : entries[e].row] = amounts[a].fragment; used.insert(a) }
        var out: [TextRow] = []
        for i in rows.indices {
            guard i >= start, i <= min(rows.count - 1, totalRow + 1), parts[i].amount != nil || given[i] != nil else { out.append(rows[i]); continue }
            var f = parts[i].left
            if let g = given[i] { f.append(g) }
            if !f.isEmpty { out.append(TextRow(fragments: f, page: rows[i].page, y: rows[i].y)) }
            // Et beløp uten vare beholdes, så det ikke forsvinner i stillhet.
            if let k = amounts.firstIndex(where: { $0.row == i }), !used.contains(k) {
                if i > totalRow, given[i] == nil, !f.isEmpty { out[out.count - 1].fragments.append(amounts[k].fragment) }
                else { out.append(TextRow(fragments: [amounts[k].fragment], page: rows[i].page, y: rows[i].y)) }
            }
        }
        return out
    }
}
