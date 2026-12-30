import Foundation

struct Answer {
    var headline: String
    var detail: String
    var period: Period?
    var rows: [(title: String, value: String)] = []
    var receipts: [UUID] = []
    var product: UUID? = nil
    var group: String? = nil
    var found = true
}

/// Svarer på vanlige norske spørsmål om egne tall. Alt skjer på telefonen.
enum Ask {
    static let examples = [
        "Hvor mye brukte jeg på mat denne måneden?",
        "Hvor mye fugemasse har jeg kjøpt i år?",
        "Når kjøpte jeg TEC7 sist?",
        "Hvor er rømme billigst?",
        "Hva brukte jeg mest på i fjor?"
    ]

    // MARK: Tid

    static func period(in question: String, now: Date) -> (Period, String, String)? {
        let c = Fmt.calendar
        let q = question
        let year = c.component(.year, from: now), month = c.component(.month, from: now)
        func day(_ n: Int) -> Date { c.date(byAdding: .day, value: n, to: now)! }
        func strip(_ p: String) -> String { Rx.replace(p, in: q, with: " ") }

        let names = Fmt.months.joined(separator: "|")
        // «fra 1. mars til 15. april 2026»
        let span = #"(?:fra|mellom)\s+(?:den\s+)?(\d{1,2})\.?\s*("# + names + #")\s*(20\d{2})?\s*(?:til|og|-)\s*(?:og med\s+)?(?:den\s+)?(\d{1,2})\.?\s*("# + names + #")\s*(20\d{2})?"#
        if let m = Rx.first(span, in: q), let a = Fmt.months.firstIndex(of: m[2].lowercased()), let b = Fmt.months.firstIndex(of: m[5].lowercased()) {
            let y2 = Int(m[6]) ?? year
            let y1 = Int(m[3]) ?? (a > b ? y2 - 1 : y2)
            if let d1 = c.date(from: DateComponents(year: y1, month: a + 1, day: Int(m[1]))),
               let d2 = c.date(from: DateComponents(year: y2, month: b + 1, day: Int(m[4]))) {
                let p = Period.days(d1, d2)
                return (p, "fra \(Fmt.date(p.start)) til \(Fmt.date(p.lastDay))", strip(span))
            }
        }
        let numeric = ReceiptParser.dates(in: q)
        if numeric.count >= 2 {
            let p = Period.days(numeric[0], numeric[1])
            return (p, "fra \(Fmt.date(p.start)) til \(Fmt.date(p.lastDay))", strip(ReceiptParser.datePattern + #"|\b(fra|til)\b"#))
        }
        if let m = Rx.first(#"(?:siste|de siste)\s+(\d{1,3})\s+(dag|uke|måned|år)\w*"#, in: q), let n = Int(m[1]), n > 0 {
            let u: Calendar.Component = m[2] == "dag" ? .day : m[2] == "uke" ? .weekOfYear : m[2] == "år" ? .year : .month
            let s = c.date(byAdding: u, value: -n, to: now)!
            return (Period.days(s, now), "de siste \(n) \(m[2] == "dag" ? "dagene" : m[2] == "uke" ? "ukene" : m[2] == "år" ? "årene" : "månedene")", strip(#"(?:de\s+)?siste\s+\d{1,3}\s+\w+"#))
        }
        if let m = Rx.first(#"\bi?\s*("# + names + #")\b\s*(20\d{2}|i fjor|i år)?"#, in: q), let i = Fmt.months.firstIndex(of: m[1].lowercased()) {
            var y = year
            if let given = Int(m[2]) { y = given } else if m[2].lowercased() == "i fjor" { y = year - 1 } else if m[2].isEmpty && i + 1 > month { y = year - 1 }
            let p = Period.month(containing: c.date(from: DateComponents(year: y, month: i + 1, day: 1, hour: 12))!)
            return (p, "i \(Fmt.months[i]) \(y)", strip(#"\bi?\s*("# + names + #")\b\s*(20\d{2}|i fjor|i år)?"#))
        }
        let simple: [(String, () -> (Period, String))] = [
            (#"\bi dag\b"#, { (Period.days(now, now), "i dag") }),
            (#"\bi går\b"#, { (Period.days(day(-1), day(-1)), "i går") }),
            (#"\b(denne uka|denne uken)\b"#, {
                let s = c.dateInterval(of: .weekOfYear, for: now)!; return (Period(start: s.start, end: s.end), "denne uka") }),
            (#"\b(forrige uke|sist uke|i forrige uke)\b"#, {
                let s = c.dateInterval(of: .weekOfYear, for: day(-7))!; return (Period(start: s.start, end: s.end), "forrige uke") }),
            (#"\b(denne måneden|denne mnd|hittil denne måneden)\b"#, { (Period.month(containing: now), "denne måneden") }),
            (#"\b(i )?(forrige måned|sist måned|forrige mnd)\b"#, { (Period.month(containing: now).shifted(months: -1), "forrige måned") }),
            (#"\b(i fjor|forrige år)\b"#, { (Period.year(year - 1), "i fjor") }),
            (#"\b(i år|hittil i år|dette året)\b"#, { (Period.year(year), "i år") }),
            (#"\b(i sommer|i fjor sommer)\b"#, {
                let y = month >= 6 ? year : year - 1
                return (Period.days(c.date(from: DateComponents(year: y, month: 6, day: 1))!, c.date(from: DateComponents(year: y, month: 8, day: 31))!), "sommeren \(y)") }),
            (#"\b(siste måned|siste måneden)\b"#, { (Period.days(day(-30), now), "de siste 30 dagene") }),
            (#"\b(siste uke|siste uka)\b"#, { (Period.days(day(-7), now), "de siste 7 dagene") }),
            (#"\b(siste år|siste året)\b"#, { (Period.days(day(-365), now), "det siste året") })
        ]
        for (p, f) in simple where Rx.test(p, q) { let r = f(); return (r.0, r.1, strip(p)) }
        if let m = Rx.first(#"\bi?\s*(20\d{2})\b"#, in: q), let y = Int(m[1]) { return (Period.year(y), "i \(y)", strip(#"\bi?\s*20\d{2}\b"#)) }
        return nil
    }

    private static let stop: Set<String> = [
        "hvor", "mye", "mange", "har", "jeg", "vi", "brukt", "bruker", "brukte", "kjøpt", "kjøpte", "kjøper", "på", "hos", "i", "fra", "til", "er", "det", "den",
        "de", "en", "et", "ei", "hva", "når", "sist", "siste", "gang", "var", "som", "med", "av", "for", "penger", "kroner", "kr", "totalt", "sum", "summen", "koster", "kostet",
        "kostnad", "billigst", "billigste", "dyrest", "dyreste", "mest", "pris", "prisen", "vis", "meg", "finn", "alle", "kvittering", "kvitteringer", "kvitteringen",
        "antall", "mengde", "stk", "stykk", "gikk", "gått", "blitt", "ble", "og", "min", "mine", "mitt", "handlet", "handle", "handla", "betalt", "prosjekt", "prosjektet",
        "butikk", "butikken", "kategori", "kategorien", "der", "så", "langt", "hittil", "noe", "ut", "inn", "denne", "dette", "ha", "kan", "du", "si", "om", "vært", "ting", "varer", "vare"
    ]

    static func answer(_ question: String, data d: AppData, now: Date = Date()) -> Answer {
        var q = " " + question.lowercased().replacingOccurrences(of: "?", with: " ") + " "
        var period: Period?, when = ""
        if let p = Self.period(in: q, now: now) { period = p.0; when = p.1; q = p.2 }
        let suffix = when.isEmpty ? "totalt" : when

        let wantsQty = Rx.test(#"hvor mange|antall|mengde|hvor mye .* (har jeg )?kjøp"#, q)
        let wantsWhen = Rx.test(#"\bnår\b|\bsist(e)?\b"#, q)
        let wantsCheap = Rx.test(#"billigst|beste? pris|lavest pris"#, q)
        let wantsTop = Rx.test(#"\bmest\b|størst|dyrest"#, q)

        var text = " " + TextTools.normalize(q) + " "
        // Butikk
        var store: String?
        for s in Set(d.receipts.map(\.store)).sorted(by: { $0.count > $1.count }) {
            let n = TextTools.normalize(s)
            if n.count >= 2 && text.contains(" " + n + " ") { store = s; text = text.replacingOccurrences(of: " " + n + " ", with: " "); break }
        }
        if store == nil, let known = Stores.detect(in: [text]), let s = Set(d.receipts.map(\.store)).first(where: { $0 == known.name }),
           known.keys.contains(where: { text.contains(" " + $0.replacingOccurrences(of: "=", with: "") + " ") }) {
            store = s
            for k in known.keys { text = text.replacingOccurrences(of: " " + k.replacingOccurrences(of: "=", with: "") + " ", with: " ") }
        }
        // Prosjekt
        var project: Project?
        for p in d.projects.sorted(by: { $0.name.count > $1.name.count }) {
            let n = TextTools.normalize(p.name)
            let strong = n.split(separator: " ").map(String.init).filter { $0.count >= 4 && !["oppussing", "prosjekt"].contains($0) }
            if n.count >= 3 && text.contains(" " + n + " ") {
                project = p; text = text.replacingOccurrences(of: " " + n + " ", with: " "); break
            }
            if let hit = strong.first(where: { w in text.split(separator: " ").contains { Matcher.sameWord(String($0), w) } }) {
                project = p
                text = " " + text.split(separator: " ").filter { !Matcher.sameWord(String($0), hit) && $0 != "oppussing" && $0 != "oppussingen" }.joined(separator: " ") + " "
                break
            }
        }
        let words = text.split(separator: " ").map(String.init).filter { !stop.contains($0) }
        let subject = words.joined(separator: " ")
        let place = (store.map { " hos \($0)" } ?? "") + (project.map { " i «\($0.name)»" } ?? "")

        // Uten emne: totalsum eller toppliste
        if words.isEmpty {
            let list = d.receipts.filter { (period?.contains($0.date) ?? true) && (store == nil || $0.store == store) && (project == nil || $0.touches(project!.id)) }
            let entries = store == nil ? d.entries.filter { !$0.isIncome && (period?.contains($0.date) ?? true) && (project == nil || $0.projectID == project!.id) } : []
            let sum = list.reduce(0) { a, r in a + (project.map { r.amount(in: $0.id) } ?? r.total) } + entries.reduce(0) { $0 + $1.amount }
            if wantsTop {
                var cats: [String: Ore] = [:]
                for r in list { cats[d.category(r.categoryID).name, default: 0] += project.map { r.amount(in: $0.id) } ?? r.total }
                for e in entries { cats[d.category(e.categoryID).name, default: 0] += e.amount }
                let top = cats.sorted { $0.value > $1.value }
                guard let first = top.first else { return none(suffix) }
                return Answer(headline: first.key, detail: "Der brukte du mest \(suffix)\(place): \(Fmt.kr(first.value)).", period: period,
                              rows: top.prefix(6).map { ($0.key, Fmt.kr($0.value)) })
            }
            if list.isEmpty && entries.isEmpty { return none(suffix) }
            if wantsWhen, let r = list.max(by: { $0.date < $1.date }) {
                return Answer(headline: Fmt.date(r.date), detail: "Sist du handlet\(place) var hos \(r.store), for \(Fmt.kr(r.total)).", period: period, receipts: [r.id])
            }
            return Answer(headline: Fmt.kr(sum), detail: "Så mye har du brukt \(suffix)\(place), fordelt på \(list.count + entries.count) kjøp og betalinger.", period: period,
                          receipts: list.sorted { $0.date > $1.date }.prefix(30).map(\.id))
        }

        // Vare: alle ordene må passe
        let all = d.purchases(in: period, project: project?.id, store: store)
        let map = Dictionary(d.products.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        func hits(_ p: Product) -> Bool {
            let have = Set(TextTools.normalize(TextTools.expand(p.name + " " + p.aliases.joined(separator: " "))).split(separator: " ").map(String.init))
            let ask = TextTools.normalize(TextTools.expand(subject)).split(separator: " ").map(String.init)
            return ask.allSatisfy { a in
                have.contains { h in Matcher.sameWord(h, a) || (a.count >= 4 && h.hasPrefix(a))
                    || (a.count >= 6 && TextTools.distance(a, h, limit: 1) <= 1) }
            }
        }
        // Kategori, for eksempel «mat» eller «transport»
        if let cat = d.categories.first(where: { c in
            let names = TextTools.normalize(c.name).split(separator: " ").map(String.init).filter { $0 != "og" }
            return !c.isIncome && words.allSatisfy { w in names.contains { Matcher.sameWord($0, w) } }
        }) {
            let list = d.receipts.filter { $0.categoryID == cat.id && (period?.contains($0.date) ?? true) && (store == nil || $0.store == store) && (project == nil || $0.touches(project!.id)) }
            let entries = store == nil ? d.entries.filter { $0.categoryID == cat.id && !$0.isIncome && (period?.contains($0.date) ?? true) && (project == nil || $0.projectID == project!.id) } : []
            let sum = list.reduce(0) { a, r in a + (project.map { r.amount(in: $0.id) } ?? r.total) } + entries.reduce(0) { $0 + $1.amount }
            if sum > 0 {
                var stores: [String: Ore] = [:]
                for r in list { stores[r.store, default: 0] += project.map { r.amount(in: $0.id) } ?? r.total }
                for e in entries { stores[e.title, default: 0] += e.amount }
                return Answer(headline: Fmt.kr(sum), detail: "Så mye har du brukt på \(cat.name.lowercased()) \(suffix)\(place).", period: period,
                              rows: stores.sorted { $0.value > $1.value }.prefix(6).map { ($0.key, Fmt.kr($0.value)) }, receipts: list.sorted { $0.date > $1.date }.prefix(30).map(\.id))
            }
        }
        let groupNames = Set(d.products.map(\.group))
        let exactGroup = groupNames.first { g in
            TextTools.normalize(g).split(separator: " ").map(String.init).contains { n in words.count == 1 && Matcher.sameWord(n, words[0]) }
        }
        var bought: [Purchase] = []
        var title = subject, group: String?, product: UUID?
        if let g = exactGroup {
            bought = all.filter { map[$0.line.productID!]?.group == g }; group = g; title = g.lowercased()
        }
        if bought.isEmpty {
            let ids = Set(d.products.filter(hits).map(\.id))
            bought = all.filter { ids.contains($0.line.productID!) }
            if ids.count == 1 { product = ids.first; title = map[ids.first!]!.name }
            if !bought.isEmpty { group = nil }
        }
        if bought.isEmpty, let g = Catalog.classify(subject), groupNames.contains(g) {
            bought = all.filter { map[$0.line.productID!]?.group == g }; group = g; title = g.lowercased()
        }
        guard !bought.isEmpty else {
            return Answer(headline: "Fant ingenting", detail: "Jeg fant ingen kjøp av «\(subject)» \(suffix)\(place).", period: period, found: false)
        }
        let sum = bought.reduce(0) { $0 + $1.line.total }
        let amount = Analytics.quantityText(Analytics.quantities(bought))
        let ids = Array(NSOrderedSet(array: bought.sorted { $0.date > $1.date }.map(\.receiptID))) as? [UUID] ?? []
        let rows = Dictionary(grouping: bought, by: { $0.line.productID! }).map { id, l in (map[id]!, l) }
            .sorted { $0.1.reduce(0) { $0 + $1.line.total } > $1.1.reduce(0) { $0 + $1.line.total } }
            .prefix(8).map { p, l in (title: p.name, value: Analytics.quantityText(Analytics.quantities(l)) + " · " + Fmt.kr(l.reduce(0) { $0 + $1.line.total })) }

        if wantsCheap, let best = Analytics.storePrices(bought).first {
            let list = Analytics.storePrices(bought)
            return Answer(headline: best.store, detail: list.count > 1 ? "Der var \(title) billigst sist du kjøpte: \(Fmt.kr(best.price)) per \(bought.first!.line.unit)."
                            : "Du har bare kjøpt \(title) der, til \(Fmt.kr(best.price)).", period: period,
                          rows: list.map { ($0.store, Fmt.kr($0.price) + " · " + Fmt.shortDate($0.date)) }, receipts: ids, product: product, group: group)
        }
        if wantsWhen, let last = bought.max(by: { $0.date < $1.date }) {
            return Answer(headline: Fmt.date(last.date), detail: "Sist du kjøpte \(title) var hos \(last.store): \(Fmt.qty(last.line.quantity, last.line.unit)) for \(Fmt.kr(last.line.total)).",
                          period: period, rows: rows, receipts: [last.receiptID], product: product, group: group)
        }
        if wantsQty {
            return Answer(headline: amount, detail: "Så mye \(title) har du kjøpt \(suffix)\(place), for \(Fmt.kr(sum)).", period: period, rows: rows, receipts: ids, product: product, group: group)
        }
        return Answer(headline: Fmt.kr(sum), detail: "Så mye har du brukt på \(title) \(suffix)\(place). Det var \(amount).", period: period, rows: rows, receipts: ids, product: product, group: group)
    }

    private static func none(_ suffix: String) -> Answer {
        Answer(headline: "Fant ingenting", detail: "Det er ikke ført noe \(suffix) som passer til spørsmålet.", found: false)
    }
}
