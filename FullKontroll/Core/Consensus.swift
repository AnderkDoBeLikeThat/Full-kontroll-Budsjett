import Foundation

/// Noe leserundene ikke ble enige om.
struct Doubt: Identifiable, Hashable {
    enum Field: Hashable { case store, date, total, missing, amount(UUID), quantity(UUID), name(UUID) }
    var field: Field
    var question: String
    /// Forslag brukeren kan trykke på: beløp, dato eller navn som tekst.
    var amounts: [Ore] = []
    var dates: [Date] = []
    var names: [String] = []
    var quantities: [Double] = []
    var id: Field { field }
}

/// Sammenligner flere uavhengige lesinger av samme bilde.
///
/// 1. Hver lesing tolkes for seg.
/// 2. Lesingene stemmer over butikk, dato, sum og hvert enkelt beløp.
/// 3. Regnestykket kontrolleres: varene må bli summen, og antall × pris må bli linjesummen.
/// Det som fortsatt er usikkert blir et spørsmål til brukeren, ikke en gjetning.
enum Consensus {
    static func combine(_ readings: [ParsedReceipt], now: Date = Date()) -> ParsedReceipt {
        guard var best = readings.max(by: { $0.score < $1.score }) else { return ParsedReceipt() }
        let n = readings.count
        best.passes = n
        best.doubts = []
        guard n > 0 else { return best }

        func votes<T: Hashable>(_ v: [T?]) -> [(T, Int)] {
            var d: [T: Int] = [:]
            var order: [T] = []
            for x in v { if let x { if d[x] == nil { order.append(x) }; d[x, default: 0] += 1 } }
            return order.map { ($0, d[$0]!) }.sorted { $0.1 > $1.1 }
        }

        // Butikk
        let stores = votes(readings.map(\.store))
        if let s = stores.first {
            let knownStore = stores.first { v in Stores.all.contains { $0.name == v.0 } }
            var pick = knownStore ?? s
            // Så noen «Obs BYGG», er det ikke dagligvarebutikken «Obs».
            if pick.0 == "Obs", let b = stores.first(where: { $0.0 == "Obs BYGG" }) { pick = b }
            if let r = readings.first(where: { $0.store == pick.0 }) { best.store = r.store; if knownStore != nil { best.storeType = r.storeType } }
            if knownStore == nil && (pick.1 * 2 <= n && n > 1) {
                best.doubts.append(Doubt(field: .store, question: "Hvilken butikk er dette?", names: stores.prefix(4).map(\.0)))
            }
        } else {
            best.doubts.append(Doubt(field: .store, question: "Jeg fant ikke navnet på butikken. Hva heter den?"))
        }

        // Dato
        let days = votes(readings.map { $0.date.map { Fmt.calendar.startOfDay(for: $0) } })
        if let d = days.first {
            best.date = Fmt.calendar.date(byAdding: .hour, value: 12, to: d.0)
            let old = now.timeIntervalSince(d.0) > 86400 * 365 * 3
            if (n > 1 && (d.1 * 2 <= n || (days.count > 1 && days[1].1 == d.1))) || old {
                best.doubts.append(Doubt(field: .date, question: old ? "Er datoen riktig? Den er flere år gammel." : "Jeg er usikker på datoen. Hva er riktig?", dates: days.prefix(4).map(\.0)))
            }
        } else {
            best.doubts.append(Doubt(field: .date, question: "Jeg fant ingen dato. Når handlet du?"))
        }

        // Sum og varelinjer
        let totals = votes(readings.map(\.total))
        fix(&best, readings, totals.map(\.0))
        let proven = best.exact && hasPrintedTotal(best)
        if best.total == nil {
            best.doubts.append(Doubt(field: .total, question: "Jeg fant ikke summen. Hvor mye betalte du?"))
        } else if !hasPrintedTotal(best), let t = best.total {
            // Appen har bare lagt sammen varene. Det er ikke det samme som å ha lest summen.
            best.doubts.append(Doubt(field: .total, question: "Jeg fant ikke summen på bildet. Hvor mye betalte du?", amounts: Array(Set(totals.prefix(3).map(\.0)).union([t])).sorted()))
        } else if !proven {
            let agree = totals.first { $0.0 == best.total }?.1 ?? 0
            if agree * 2 <= n && n > 1 || totals.count > 1 && agree < n {
                best.doubts.append(Doubt(field: .total, question: "Hva er riktig sum?", amounts: Array(Set(totals.prefix(4).map(\.0)).union(best.total.map { [$0] } ?? [])).sorted()))
            }
        }

        for l in best.lines where !l.isDeposit {
            let others = readings.map { match(l, in: $0) }
            let seen = votes(others.map { $0?.total })
            let agree = seen.first { $0.0 == l.total }?.1 ?? 0
            if !proven && n > 1 && agree * 2 <= n {
                best.doubts.append(Doubt(field: .amount(l.id), question: "Hva kostet «\(l.name)»?",
                                         amounts: Array(Set(seen.prefix(3).map(\.0)).union([l.total])).sorted()))
            }
            // Antall er ikke bevist av summen, så her må lesingene være enige.
            let q = votes(others.map { $0?.quantity })
            if let top = q.first, q.count > 1, n > 2 {
                let mine = q.first { $0.0 == l.quantity }?.1 ?? 0
                // Ett stykk betyr ofte bare at raden med antall ikke ble sett. Så noen et antall til samme sum, gjelder det.
                let seenCounts = q.filter { v in v.0 != 1 && others.contains { $0?.quantity == v.0 && $0?.total == l.total } }
                if top.0 == 1, seenCounts.count == 1, let i = best.lines.firstIndex(where: { $0.id == l.id }), let o = others.compactMap({ $0 }).first(where: { $0.quantity == seenCounts[0].0 && $0.total == l.total }) {
                    best.lines[i].quantity = o.quantity; best.lines[i].unit = o.unit
                    best.unclear.remove(l.id)
                    if seenCounts[0].1 == 1 && n > 3 { best.doubts.append(Doubt(field: .quantity(l.id), question: "Kjøpte du \(Fmt.number(o.quantity)) «\(l.name)»?", quantities: [1, o.quantity])) }
                } else if mine < top.1 {
                    if let i = best.lines.firstIndex(where: { $0.id == l.id }), let o = others.compactMap({ $0 }).first(where: { $0.quantity == top.0 }) {
                        best.lines[i].quantity = o.quantity; best.lines[i].unit = o.unit
                    }
                }
                if top.0 != 1 && top.1 * 2 <= n && !best.unclear.contains(l.id) {
                    best.doubts.append(Doubt(field: .quantity(l.id), question: "Hvor mange «\(l.name)» kjøpte du?", quantities: q.prefix(4).map(\.0).sorted()))
                }
            }
            if best.unclear.contains(l.id), let now = best.lines.first(where: { $0.id == l.id }) {
                // Leste flertallet et antall som går opp med prisen, er det greit. Ellers må brukeren svare.
                let sure = now.quantity != 1 && (q.first { $0.0 == now.quantity }?.1 ?? 0) * 2 > n
                if !sure { best.doubts.append(Doubt(field: .quantity(l.id), question: "Hvor mange «\(l.name)» kjøpte du?", quantities: Array(Set(q.prefix(4).map(\.0) + ReceiptParser.likelyCounts(l.total).prefix(2))).sorted())) }
            }
            // Navn: velg stavemåten flest er enige om, helst en appen kjenner.
            let names = votes(others.map { $0?.name })
            if names.count > 1 {
                func value(_ v: (String, Int)) -> Double { Double(v.1) + (Catalog.classify(v.0, store: best.storeType) != nil ? 0.9 : 0) }
                let pick = names.max { value($0) < value($1) }!
                if let i = best.lines.firstIndex(where: { $0.id == l.id }) { best.lines[i].name = pick.0 }
                if pick.1 == 1 && n > 2 && Catalog.classify(pick.0, store: best.storeType) == nil {
                    best.doubts.append(Doubt(field: .name(l.id), question: "Hva står det her?", names: names.prefix(3).map(\.0)))
                }
            }
        }
        if !proven, let t = best.total, !best.lines.isEmpty, !best.balances {
            let diff = t - best.lineSum
            best.doubts.append(Doubt(field: .missing, question: diff > 0
                ? "Varene blir \(Fmt.kr(diff)) mindre enn summen. Mangler det en vare?"
                : "Varene blir \(Fmt.kr(-diff)) mer enn summen. Er en vare eller rabatt feil?",
                names: diff > 0 ? forgotten(best, readings) : []))
        }
        return best
    }

    /// Varer der navnet ble lest, men ikke prisen. De er gode forslag når noe mangler.
    private static func forgotten(_ best: ParsedReceipt, _ readings: [ParsedReceipt]) -> [String] {
        var out: [String] = []
        for r in [best] + readings {
            for n in r.priceless {
                let k = TextTools.normalize(n)
                func same(_ x: String) -> Bool { TextTools.distance(TextTools.normalize(x), k, limit: 4) <= max(1, k.count / 4) }
                if !best.lines.contains(where: { same($0.name) }) && !out.contains(where: same) { out.append(n) }
            }
        }
        return Array(out.prefix(3))
    }

    /// Er summen trykt på kvitteringen, eller bare regnet ut av appen?
    private static func hasPrintedTotal(_ r: ParsedReceipt) -> Bool {
        guard let t = r.total else { return false }
        let s = Rx.all(ReceiptParser.money, in: r.text).compactMap { ReceiptParser.amount($0[1]) }
        // «512 kr» uten øre teller også.
        if t % 100 == 0, r.lines.count != 1, Rx.test(#"(?<![\d.,])"# + String(t / 100) + #"(?![\d.,])"#, r.text) { return true }
        return s.filter { $0 == t }.count >= (r.lines.count == 1 ? 2 : 1)
    }

    static func match(_ l: ReceiptLine, in r: ParsedReceipt) -> ReceiptLine? {
        let key = TextTools.normalize(l.name)
        func similarity(_ o: ReceiptLine) -> Double {
            let k = TextTools.normalize(o.name)
            let len = max(key.count, k.count, 1)
            var s = 1 - Double(TextTools.distance(key, k, limit: len)) / Double(len)
            // Samme plass i bildet er ikke nok. Navnet må også ligne.
            if s < 0.45 { return 0 }
            if let a = l.box, let b = o.box, l.page == o.page {
                let h = max(a.h, b.h)
                s += abs(a.midY - b.midY) < h * 0.6 ? 1 : -min(1, abs(a.midY - b.midY) / max(h, 0.001) * 0.2)
            }
            return s
        }
        guard let m = r.lines.map({ ($0, similarity($0)) }).max(by: { $0.1 < $1.1 }), m.1 > 0.75 else { return nil }
        return m.0
    }

    private static func gap(_ l: ReceiptLine, _ to: [ReceiptLine]) -> Double {
        to.map { abs(($0.box?.midY ?? 0) - (l.box?.midY ?? 0)) + Double(abs($0.page - l.page)) }.min() ?? 0
    }

    /// Når regnestykket ikke går opp: prøv det de andre lesingene så, til varene blir summen.
    private static func fix(_ best: inout ParsedReceipt, _ readings: [ParsedReceipt], _ totals: [Ore]) {
        if best.exact { return }
        guard !best.lines.isEmpty else { return }
        // Kanskje det var summen som ble lest feil.
        if let t = totals.first(where: { abs($0 - best.lineSum) <= 1 && $0 != best.total }) { best.total = t; return }
        guard let total = best.total else { return }

        var options: [(Int, ReceiptLine)] = []
        for (i, l) in best.lines.enumerated() {
            for r in readings { if let m = match(l, in: r), m.total != l.total, !options.contains(where: { $0.0 == i && $0.1.total == m.total }) { options.append((i, m)) } }
        }
        // Varer bare andre lesinger fant.
        var missing: [ReceiptLine] = []
        for r in readings {
            for l in r.lines where match(l, in: best) == nil && !missing.contains(where: { abs($0.total - l.total) < 1 && match($0, in: ParsedReceipt(lines: [l])) != nil }) { missing.append(l) }
        }
        // Samme vare på to linjer: den ene kan mangle selv om den andre er funnet.
        for r in readings {
            for l in r.lines where !l.isDeposit {
                func twins(_ p: [ReceiptLine]) -> [ReceiptLine] { p.filter { $0.total == l.total && match(l, in: ParsedReceipt(lines: [ReceiptLine(raw: $0.raw, name: $0.name, total: $0.total)])) != nil } }
                let there = twins(r.lines), here = twins(best.lines)
                guard there.count > here.count, !here.isEmpty, twins(missing).isEmpty else { continue }
                if let extra = there.max(by: { a, b in gap(a, here) < gap(b, here) }) { missing.append(extra) }
            }
        }
        let diff = total - best.lineSum
        func ok(_ d: Ore) -> Bool { abs(d - diff) <= 1 }
        func use(_ o: (Int, ReceiptLine)) {
            best.lines[o.0].total = o.1.total; best.lines[o.0].discount = o.1.discount
            best.lines[o.0].quantity = o.1.quantity; best.lines[o.0].unit = o.1.unit
        }
        func insert(_ l: ReceiptLine) {
            let at = best.lines.firstIndex { ($0.page, $0.box?.y ?? 0) > (l.page, l.box?.y ?? 0) } ?? best.lines.count
            best.lines.insert(l, at: at)
        }
        func delta(_ o: (Int, ReceiptLine)) -> Ore { o.1.total - best.lines[o.0].total }
        if let o = options.first(where: { ok(delta($0)) }) { use(o); return }
        if let m = missing.first(where: { ok($0.total) }) { insert(m); return }
        for (i, a) in options.enumerated() {
            for b in options.dropFirst(i + 1) where a.0 != b.0 && ok(delta(a) + delta(b)) { use(a); use(b); return }
            for m in missing where ok(delta(a) + m.total) { use(a); insert(m); return }
        }
        for (i, a) in missing.enumerated() { for b in missing.dropFirst(i + 1) where ok(a.total + b.total) { insert(a); insert(b); return } }
    }
}
