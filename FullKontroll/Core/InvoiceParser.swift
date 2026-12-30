import Foundation

enum InvoiceParser {
    static func looksLikeInvoice(_ text: String) -> Bool {
        let t = text.lowercased()
        let due = Rx.test(#"forfall|betalingsfrist|betales innen"#, t)
        let kid = Rx.test(#"\bkid\b|kid-?nummer|kid:"#, t)
        let word = Rx.test(#"faktura|regning|innbetaling"#, t)
        let account = Rx.test(#"kontonummer|konto\s?nr|til konto|bankkonto|\biban\b"#, t)
        return (due && (word || kid || account)) || (kid && (word || account))
    }

    /// Gyldig norsk kontonummer (11 siffer med MOD11-kontroll).
    static func validAccount(_ s: String) -> Bool {
        let d = s.compactMap(\.wholeNumberValue)
        guard d.count == 11, Set(d).count > 1 else { return false }
        let w = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2]
        let sum = zip(d, w).reduce(0) { $0 + $1.0 * $1.1 }
        let c = (11 - sum % 11) % 11
        return c == d[10]
    }

    /// KID kontrolleres med MOD10 eller MOD11.
    static func validKID(_ s: String) -> Bool {
        let d = s.compactMap(\.wholeNumberValue)
        guard (3...25).contains(d.count) else { return false }
        var sum = 0
        for (i, n) in d.dropLast().reversed().enumerated() {
            let v = i % 2 == 0 ? n * 2 : n
            sum += v > 9 ? v - 9 : v
        }
        if (10 - sum % 10) % 10 == d.last! { return true }
        var s11 = 0
        for (i, n) in d.dropLast().reversed().enumerated() { s11 += n * (2 + i % 6) }
        let r = 11 - s11 % 11
        return (r == 11 ? 0 : r) == d.last! || (r == 10 && s.hasSuffix("-"))
    }

    /// Verdien som hører til en ledetekst: på samme rad etter teksten, eller rett under i samme kolonne.
    static func value(_ rows: [TextRow], label: String, pattern: String, accept: (String) -> Bool = { _ in true }) -> String? {
        for (i, row) in rows.enumerated() {
            guard let hit = Rx.first(label, in: row.text) else { continue }
            let ns = row.text as NSString
            let r = ns.range(of: hit[0])
            let after = ns.substring(from: r.location + r.length)
            for m in Rx.all(pattern, in: after) where accept(m[0]) { return m[0] }
            let source = row.fragments.first { Rx.test(label, $0.text) } ?? row.fragments[0]
            for next in rows.dropFirst(i + 1).prefix(2) {
                let under = next.fragments.filter { $0.box.maxX > source.box.x - 0.03 && $0.box.x < source.box.maxX + 0.03 }
                for f in under { for m in Rx.all(pattern, in: f.text) where accept(m[0]) { return m[0] } }
            }
        }
        return nil
    }

    static func parse(rows: [TextRow], into out: inout ParsedReceipt, now: Date) {
        out.kind = .invoice
        var info = InvoiceInfo()
        let datePattern = #"(?<!\d)(?:\d{1,2}[./-]\s?\d{1,2}[./-]\s?(?:20\d{2}|\d{2})|20\d{2}-\d{2}-\d{2}|\d{1,2}\.?\s?(?:jan|feb|mar|apr|mai|jun|jul|aug|sep|okt|nov|des)[a-zæøå]*\.?\s?20\d{2})(?!\d)"#
        func date(_ label: String) -> Date? {
            value(rows, label: label, pattern: datePattern).flatMap { ReceiptParser.dates(in: $0).first }
        }
        info.due = date(#"(forfallsdato|forfall|betalingsfrist|betales innen|å betale innen)"#)
        out.date = date(#"(fakturadato|faktura\s?dato|utstedt|fakt\.?\s?dato|bilagsdato)"#) ?? date(#"(?<!forfalls)\bdato\b"#)
        if out.date == nil {
            let all = rows.flatMap { ReceiptParser.dates(in: $0.text) }.filter { $0 != info.due }
            out.date = all.filter { $0 <= now.addingTimeInterval(86400 * 2) }.max() ?? info.due
        }
        info.kid = value(rows, label: #"\bkid(?:-?\s?(?:nummer|nr\.?))?\b[\s:.\-/]*(?:kundeident\w*)?"#, pattern: #"(?<![\d.,])\d[\d ]{2,30}\d(?![,.]\d)"#) {
            validKID($0.filter(\.isNumber))
        }?.filter(\.isNumber)
        let accountPattern = #"(?<!\d)\d{4}[ .]?\d{2}[ .]?\d{5}(?!\d)"#
        info.account = value(rows, label: #"(kontonummer|konto\s?nr\.?|til konto|bankkonto|konto)"#, pattern: accountPattern, accept: validAccount)
            ?? rows.flatMap { Rx.all(accountPattern, in: $0.text) }.map { $0[0] }.first {
                validAccount($0) && $0.filter(\.isNumber) != info.kid
            }
        info.account = info.account.map { a in
            let d = a.filter(\.isNumber)
            return "\(d.prefix(4)).\(d.dropFirst(4).prefix(2)).\(d.suffix(5))"
        }
        info.number = value(rows, label: #"faktura\s?-?(?:nummer|nr\.?|no\.?)[\s:.]*"#, pattern: #"(?<![\d.,])[A-Z]{0,4}-?\d{3,15}(?![,.]\d)"#)
        info.paid = Rx.test(#"\b(er betalt|betalt med|betalt:|status:? betalt|allerede betalt)"#, out.text)

        // Beløp
        let money = ReceiptParser.money
        func total(_ label: String) -> Ore? {
            value(rows, label: label, pattern: money) { (ReceiptParser.amount($0) ?? 0) > 0 }.flatMap { ReceiptParser.amount($0) }
        }
        func lastOnRow(_ label: String) -> Ore? {
            for r in rows.reversed() where Rx.test(label, r.text) && !Rx.test(#"ekskl|eks\.?\s?mva|netto|grunnlag"#, r.text) {
                if let v = Rx.all(money, in: r.text).last.flatMap({ ReceiptParser.amount($0[1]) }), v > 0 { return v }
            }
            return nil
        }
        out.total = lastOnRow(#"(å betale|til betaling|a betale)"#) ?? total(#"(å betale|til betaling)"#)
            ?? lastOnRow(#"(fakturabeløp|sum inkl|totalt? inkl|total inkl|beløp inkl)"#)
            ?? lastOnRow(#"^\s*(total|totalt|sum|totalsum)\b"#) ?? total(#"\bbeløp\b"#)
            ?? rows.flatMap { Rx.all(money, in: $0.text) }.compactMap { ReceiptParser.amount($0[1]) }.max()

        // Varelinjer: begynn etter overskriften i tabellen hvis den finnes.
        let header = rows.firstIndex {
            Rx.test(#"(beskrivelse|varenavn|produkt|varetekst|betegnelse|artikkel|spesifikasjon|tekst)"#, $0.text)
                && (Rx.test(#"(antall|pris|beløp|sum|mva)"#, $0.text)) && Rx.all(money, in: $0.text).isEmpty
        }
        let start = header.map { $0 + 1 } ?? 0
        var (lines, _) = ReceiptParser.items(rows, store: out.storeType, invoice: true, start: start)
        if header == nil {
            lines = lines.filter { !Rx.test(#"(saldo|forfall|beløp|konto|kid|faktura(?!gebyr)|purre|rente|innbetal)"#, $0.raw) }
        }
        // Linjer uten mva: løft dem slik at de stemmer med det du faktisk betaler.
        if let total = out.total, !lines.isEmpty {
            let sum = lines.reduce(0) { $0 + $1.total }
            if sum > 0 && abs(sum - total) > 100 {
                let ratio = Double(total) / Double(sum)
                if [1.25, 1.15, 1.12].contains(where: { abs($0 - ratio) < 0.004 }) || (header != nil && ratio > 1.05 && ratio < 1.26) {
                    for i in lines.indices { lines[i].total = Int((Double(lines[i].total) * ratio).rounded()) }
                    let rest = total - lines.reduce(0) { $0 + $1.total }
                    lines[lines.count - 1].total += rest
                } else if header == nil { lines = [] }
            }
        }
        out.lines = lines
        out.invoice = info
    }
}
