import Foundation

/// Det som står på en lønnsslipp. Beløpet som ble utbetalt, ligger i selve posten.
struct Payslip: Codable, Hashable {
    var employer: String = ""
    var gross: Ore? = nil
    var tax: Ore? = nil
    var pages: [String] = []
}

struct ParsedPayslip: Hashable {
    var employer: String?
    var date: Date?
    var gross: Ore?
    var tax: Ore?
    var net: Ore?
    /// Felt lesingene ikke ble enige om, eller som ikke går opp.
    var unsure: Set<String> = []
}

enum PayslipParser {
    static func looksLikePayslip(_ text: String) -> Bool {
        if Rx.test(#"l[øo]nns?\s?(slipp|spesifikasjon|seddel|oppgave)"#, text) { return true }
        return Rx.test(#"(netto\s?(utbetalt|l[øo]nn)|til utbetaling|utbetalt)"#, text) && Rx.test(#"(skattetrekk|forskuddstrekk|forskuddsskatt)"#, text) && Rx.test(#"(brutto|feriepenge|timel[øo]nn|m[åa]nedsl[øo]nn|fastl[øo]nn)"#, text)
    }

    private static let netLabels = [#"netto\s?(til )?utbetal"#, #"(til|sum) utbetal(ing|t)"#, #"utbetalt bel[øo]p"#, #"netto\s?l[øo]nn"#, #"^utbetalt\b"#, #"utbetales"#, #"^netto\b"#]
    private static let grossLabels = [#"(sum )?brutto\s?l[øo]nn"#, #"sum brutto"#, #"^brutto\b"#, #"sum l[øo]nn"#, #"m[åa]nedsl[øo]nn|fastl[øo]nn"#]
    private static let taxLabels = [#"sum (skatte)?trekk skatt"#, #"skattetrekk"#, #"forskuddstrekk"#, #"tabelltrekk|prosenttrekk"#, #"^skatt\b"#]

    static func parse(fragments: [TextFragment], now: Date = Date()) -> ParsedPayslip { parse(rows: ReceiptParser.rows(from: fragments), now: now) }

    static func parse(rows: [TextRow], now: Date = Date()) -> ParsedPayslip {
        var out = ParsedPayslip()
        let texts = rows.map(\.text)
        out.net = value(netLabels, rows, not: #"grunnlag|hittil|brutto"#)
        out.gross = value(grossLabels, rows, not: #"hittil|netto"#)
        out.tax = value(taxLabels, rows, not: #"grunnlag|trekkpliktig|hittil|tabell\s?(nr|nummer)|kommune"#)
        // Lønn utbetales ofte noen dager etter at slippen kommer.
        let limit = now.addingTimeInterval(86400 * 45)
        for t in texts where out.date == nil && Rx.test(#"utbetal|l[øo]nnsdato|betalingsdato"#, t) { out.date = ReceiptParser.dates(in: t).last { $0 <= limit } }
        if out.date == nil { out.date = ReceiptParser.findDate(texts, now: now.addingTimeInterval(86400 * 35)) }
        out.employer = employer(rows)
        return out
    }

    private static func amounts(_ s: String) -> [Ore] { Rx.all(ReceiptParser.money, in: s).compactMap { ReceiptParser.amount($0[1]) }.map(abs).filter { $0 > 0 } }

    /// Beløpet står enten til høyre for ordet, eller under det i en tabell.
    private static func value(_ labels: [String], _ rows: [TextRow], not: String) -> Ore? {
        for label in labels {
            for (i, r) in rows.enumerated() {
                for (j, f) in r.fragments.enumerated() where Rx.test(label, f.text) && !Rx.test(not, f.text) {
                    if let own = amounts(f.text).first { return own }
                    // Første beløp til høyre er denne perioden. Det neste er ofte «hittil i år».
                    for g in r.fragments.dropFirst(j + 1) {
                        if let v = amounts(g.text).first { return v }
                        if Rx.test(#"\p{L}{3,}"#, g.text) { break }
                    }
                    for below in rows.dropFirst(i + 1).prefix(2) where below.page == r.page {
                        let hits = below.fragments.filter { min($0.box.maxX, f.box.maxX) - max($0.box.x, f.box.x) > 0 }
                        if let v = hits.lazy.compactMap({ amounts($0.text).first }).first { return v }
                    }
                }
            }
        }
        return nil
    }

    private static func employer(_ rows: [TextRow]) -> String? {
        for r in rows {
            for (j, f) in r.fragments.enumerated() {
                if let m = Rx.first(#"^(?:arbeidsgiver|firma|bedrift|virksomhet)\s*:?\s*(.*)$"#, in: f.text) {
                    let name = m[1].isEmpty ? (r.fragments.indices.contains(j + 1) ? r.fragments[j + 1].text : "") : m[1]
                    if ReceiptParser.hasName(name) { return name }
                }
            }
        }
        let parts = rows.prefix(16).flatMap { $0.fragments.map(\.text) }.filter { !Rx.test(#"l[øo]nn|ansatt|periode|stilling|skatt|konto|utbetal"#, $0) }
        // Bare et navn som tydelig er en virksomhet. Ellers ville navnet på den ansatte lett blitt valgt.
        return parts.first { Rx.test(#"\s(as|asa|sa|kf|hf|iks|enk|da)$|kommune$|fylkeskommune$|universitet|sykehus"#, $0) }
    }

    /// Flere lesinger stemmer over hvert felt. Uenighet blir merket, så brukeren ser etter.
    static func combine(_ r: [ParsedPayslip]) -> ParsedPayslip {
        var out = ParsedPayslip()
        func pick<T: Hashable>(_ name: String, _ v: [T?]) -> T? {
            let known = v.compactMap { $0 }
            guard let top = Dictionary(grouping: known, by: { $0 }).max(by: { $0.value.count < $1.value.count }) else { out.unsure.insert(name); return nil }
            if top.value.count * 2 <= r.count { out.unsure.insert(name) }
            return top.key
        }
        out.net = pick("net", r.map(\.net)); out.gross = pick("gross", r.map(\.gross)); out.tax = pick("tax", r.map(\.tax))
        out.date = pick("date", r.map { $0.date.map { Fmt.calendar.startOfDay(for: $0) } }).flatMap { Fmt.calendar.date(byAdding: .hour, value: 12, to: $0) }
        out.employer = pick("employer", r.map(\.employer))
        if let g = out.gross, let n = out.net, n > g { out.unsure.formUnion(["gross", "net"]) }
        if let g = out.gross, let t = out.tax, t >= g { out.unsure.formUnion(["gross", "tax"]) }
        return out
    }
}

extension AppData {
    var payslips: [Entry] { entries.filter { $0.payslip != nil }.sorted { $0.date > $1.date } }
    /// Alle bilder som er i bruk.
    var imageNames: [String] { receipts.flatMap(\.pages) + entries.flatMap { $0.payslip?.pages ?? [] } }

    /// Fører lønnen. Er den allerede lagt inn som fast inntekt, erstattes den, så lønnen ikke telles to ganger.
    /// Returnerer `true` når den erstattet noe.
    @discardableResult
    mutating func addPayslip(_ e: Entry) -> Bool {
        var e = e
        if let i = entries.firstIndex(where: { $0.id == e.id }) { entries[i] = e; return false }
        let days = 86400.0 * 10
        if let i = entries.firstIndex(where: { $0.isIncome && $0.payslip == nil && $0.categoryID == "lonn" && abs($0.date.timeIntervalSince(e.date)) <= days && ($0.recurringID != nil || $0.amount == e.amount) }) {
            e.id = entries[i].id; e.recurringID = entries[i].recurringID
            entries[i] = e
            return true
        }
        if let r = recurring.first(where: { $0.active && $0.isIncome && $0.categoryID == "lonn" && abs($0.next(Fmt.calendar).timeIntervalSince(e.date)) <= days }) {
            e.id = Household.stableID("fast-\(r.id.uuidString)-\(r.posted)"); e.recurringID = r.id
            entries.append(e)
            return true
        }
        entries.append(e)
        return false
    }
}
