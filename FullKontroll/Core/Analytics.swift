import Foundation

struct Period: Hashable {
    var start: Date
    /// Første øyeblikk etter perioden.
    var end: Date
    func contains(_ d: Date) -> Bool { d >= start && d < end }

    static func days(_ from: Date, _ to: Date) -> Period {
        let c = Fmt.calendar
        let a = c.startOfDay(for: min(from, to)), b = c.startOfDay(for: max(from, to))
        return Period(start: a, end: c.date(byAdding: .day, value: 1, to: b)!)
    }

    /// Budsjettmåneden som inneholder `date`, når måneden starter på dag `startDay`.
    static func month(containing date: Date, startDay: Int = 1) -> Period {
        let c = Fmt.calendar
        var comp = c.dateComponents([.year, .month], from: date)
        comp.day = min(max(startDay, 1), 28)
        var start = c.date(from: comp)!
        if date < start { start = c.date(byAdding: .month, value: -1, to: start)! }
        return Period(start: start, end: c.date(byAdding: .month, value: 1, to: start)!)
    }

    static func year(_ y: Int) -> Period {
        let c = Fmt.calendar
        return Period(start: c.date(from: DateComponents(year: y, month: 1, day: 1))!,
                      end: c.date(from: DateComponents(year: y + 1, month: 1, day: 1))!)
    }

    func shifted(months: Int) -> Period {
        let c = Fmt.calendar
        return Period(start: c.date(byAdding: .month, value: months, to: start)!, end: c.date(byAdding: .month, value: months, to: end)!)
    }

    var lastDay: Date { Fmt.calendar.date(byAdding: .day, value: -1, to: end)! }
    var dayCount: Int { Fmt.calendar.dateComponents([.day], from: start, to: end).day ?? 0 }
    var title: String { Fmt.shortDate(start) + " – " + Fmt.shortDate(lastDay) }
}

struct Purchase: Identifiable, Hashable {
    var id: UUID { line.id }
    var receiptID: UUID
    var store: String
    var date: Date
    var line: ReceiptLine
}

struct ProductStat: Identifiable {
    var product: Product
    var purchases: [Purchase]
    var id: UUID { product.id }
    var total: Ore { purchases.reduce(0) { $0 + $1.line.total } }
    var quantities: [(unit: String, amount: Double)] { Analytics.quantities(purchases) }
    var stores: Int { Set(purchases.map(\.store)).count }
    var withoutPrice: Int { purchases.filter { !$0.line.hasPrice }.count }
}

struct GroupStat: Identifiable {
    var group: ProductGroup
    var products: [ProductStat]
    var id: String { group.name }
    var total: Ore { products.reduce(0) { $0 + $1.total } }
    var purchases: [Purchase] { products.flatMap(\.purchases) }
    var quantities: [(unit: String, amount: Double)] { Analytics.quantities(purchases) }
}

struct StorePrice: Identifiable {
    var store: String
    var price: Ore
    var date: Date
    var id: String { store }
}

enum Analytics {
    /// Mengde per enhet, størst først. Kilo og stykk legges aldri sammen.
    static func quantities(_ p: [Purchase]) -> [(unit: String, amount: Double)] {
        var d: [String: Double] = [:]
        for x in p {
            var u = x.line.unit, q = x.line.quantity
            if u == "g" { u = "kg"; q /= 1000 }
            if u == "hg" { u = "kg"; q /= 10 }
            d[u, default: 0] += q
        }
        return d.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map { (unit: $0.key, amount: $0.value) }
    }

    static func quantityText(_ q: [(unit: String, amount: Double)]) -> String {
        q.prefix(3).map { Fmt.qty($0.amount, $0.unit) }.joined(separator: " + ")
    }

    /// Siste pris per butikk, billigst først. Bare den vanligste enheten sammenlignes.
    static func storePrices(_ p: [Purchase]) -> [StorePrice] {
        let units = Dictionary(grouping: p, by: \.line.unit)
        guard let unit = units.max(by: { $0.value.count < $1.value.count })?.key else { return [] }
        var last: [String: StorePrice] = [:]
        for x in p where x.line.unit == unit && x.line.total > 0 {
            if let o = last[x.store], o.date > x.date { continue }
            last[x.store] = StorePrice(store: x.store, price: x.line.unitPrice, date: x.date)
        }
        return last.values.sorted { $0.price == $1.price ? $0.store < $1.store : $0.price < $1.price }
    }
}

extension Receipt {
    /// Fakturaer hører til måneden de forfaller, kvitteringer til dagen du handlet.
    var budgetDate: Date { kind == .invoice ? (invoice?.due ?? date) : date }

    func amount(in project: UUID) -> Ore {
        let moved = lines.filter { $0.projectID != nil && $0.projectID != projectID }
        if project == projectID { return total - moved.reduce(0) { $0 + $1.total } }
        return moved.filter { $0.projectID == project }.reduce(0) { $0 + $1.total }
    }

    func touches(_ project: UUID) -> Bool { projectID == project || lines.contains { $0.projectID == project } }
}

struct BudgetStatus: Identifiable {
    var category: BudgetCategory
    var budget: Ore
    var spent: Ore
    var id: String { category.id }
    var left: Ore { budget - spent }
    var fraction: Double { budget > 0 ? Double(spent) / Double(budget) : 0 }
}

struct MonthSummary {
    var period: Period
    var spent: Ore
    var income: Ore
    var upcoming: Ore
    var upcomingIncome: Ore
    /// Hva som er igjen etter alt som er brukt og alle faste poster som kommer.
    var free: Ore?
    var perDay: Ore?
    var daysLeft: Int
    /// Anslått forbruk ved månedens slutt med samme tempo.
    var forecast: Ore?
}

struct Upcoming: Identifiable {
    enum Source { case recurring(UUID), invoice(UUID) }
    var id: String
    var title: String
    var amount: Ore
    var date: Date
    var isIncome: Bool
    var source: Source
}

extension AppData {
    func category(_ id: String) -> BudgetCategory {
        categories.first { $0.id == id } ?? BudgetCategory(id: id, name: "Annet", symbol: "square.grid.2x2.fill", color: 11)
    }
    func project(_ id: UUID?) -> Project? { projects.first { $0.id == id } }
    func product(_ id: UUID?) -> Product? { products.first { $0.id == id } }

    // MARK: Varer

    func purchases(in period: Period? = nil, project: UUID? = nil, store: String? = nil) -> [Purchase] {
        var out: [Purchase] = []
        for r in receipts {
            if let period, !period.contains(r.date) { continue }
            if let store, r.store != store { continue }
            for l in r.lines where !l.isDeposit && l.productID != nil {
                if let project, (l.projectID ?? r.projectID) != project { continue }
                out.append(Purchase(receiptID: r.id, store: r.store, date: r.date, line: l))
            }
        }
        return out
    }

    func groupStats(in period: Period? = nil, project: UUID? = nil, store: String? = nil) -> [GroupStat] {
        let map = Dictionary(products.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var stats: [String: [ProductStat]] = [:]
        for (id, list) in Dictionary(grouping: purchases(in: period, project: project, store: store), by: { $0.line.productID! }) {
            guard let p = map[id] else { continue }
            stats[p.group, default: []].append(ProductStat(product: p, purchases: list.sorted { $0.date > $1.date }))
        }
        return stats.map { GroupStat(group: Catalog.info($0.key), products: $0.value.sorted { $0.total == $1.total ? $0.product.name < $1.product.name : $0.total > $1.total }) }
            .sorted { $0.total == $1.total ? $0.id < $1.id : $0.total > $1.total }
    }

    func stat(for product: UUID, in period: Period? = nil) -> ProductStat? {
        guard let p = self.product(product) else { return nil }
        return ProductStat(product: p, purchases: purchases(in: period).filter { $0.line.productID == product }.sorted { $0.date > $1.date })
    }

    // MARK: Prosjekter

    func spent(project: UUID, in period: Period? = nil) -> Ore {
        let r = receipts.filter { period?.contains($0.date) ?? true }.reduce(0) { $0 + $1.amount(in: project) }
        let e = entries.filter { $0.projectID == project && !$0.isIncome && (period?.contains($0.date) ?? true) }.reduce(0) { $0 + $1.amount }
        return r + e
    }

    // MARK: Måned og budsjett

    func spentByCategory(in period: Period) -> [String: Ore] {
        var d: [String: Ore] = [:]
        for r in receipts where period.contains(r.budgetDate) { d[r.categoryID, default: 0] += r.total }
        for e in entries where !e.isIncome && period.contains(e.date) { d[e.categoryID, default: 0] += e.amount }
        return d
    }

    func spent(in period: Period) -> Ore { spentByCategory(in: period).values.reduce(0, +) }
    func income(in period: Period) -> Ore { entries.filter { $0.isIncome && period.contains($0.date) }.reduce(0) { $0 + $1.amount } }

    func budgetStatus(in period: Period) -> [BudgetStatus] {
        let s = spentByCategory(in: period)
        return categories.filter { !$0.isIncome && (budgets[$0.id] ?? 0) > 0 }
            .map { BudgetStatus(category: $0, budget: budgets[$0.id]!, spent: s[$0.id] ?? 0) }
            .sorted { $0.fraction > $1.fraction }
    }

    /// Faste poster som kommer i perioden, men ikke er ført ennå.
    func upcomingRecurring(until end: Date, from now: Date) -> [Upcoming] {
        var out: [Upcoming] = []
        for r in recurring where r.active {
            var n = r.posted
            while n < r.posted + 60 {
                let d = r.interval.date(from: r.start, n: n, calendar: Fmt.calendar)
                if d >= end { break }
                out.append(Upcoming(id: "\(r.id)-\(n)", title: r.title, amount: r.amount, date: d, isIncome: r.isIncome, source: .recurring(r.id)))
                n += 1
            }
        }
        return out.sorted { $0.date < $1.date }
    }

    func unpaidInvoices() -> [Receipt] {
        receipts.filter { $0.kind == .invoice && $0.invoice?.paid == false }
            .sorted { ($0.invoice?.due ?? $0.date) < ($1.invoice?.due ?? $1.date) }
    }

    func upcoming(days: Int, now: Date) -> [Upcoming] {
        let end = Fmt.calendar.date(byAdding: .day, value: days, to: now)!
        let bills = unpaidInvoices().filter { ($0.invoice?.due ?? $0.date) < end }.map {
            Upcoming(id: $0.id.uuidString, title: $0.store, amount: $0.total, date: $0.invoice?.due ?? $0.date, isIncome: false, source: .invoice($0.id))
        }
        return (upcomingRecurring(until: end, from: now) + bills).sorted { $0.date < $1.date }
    }

    /// Regninger like etter månedsskiftet, når det nærmer seg. De må ofte betales av pengene som er igjen nå.
    func billsAfterMonth(_ s: MonthSummary, now: Date) -> Ore {
        guard s.daysLeft <= 10 else { return 0 }
        let next = upcoming(days: s.daysLeft + 7, now: now).filter { $0.date >= s.period.end }
        let pay = next.first { $0.isIncome }?.date ?? .distantFuture
        return next.filter { !$0.isIncome && $0.date < pay }.reduce(0) { $0 + $1.amount }
    }

    func summary(now: Date) -> MonthSummary {
        let p = Period.month(containing: now, startDay: settings.monthStart)
        let c = Fmt.calendar
        let spent = self.spent(in: p), income = self.income(in: p)
        let coming = upcomingRecurring(until: p.end, from: now)
        let out = coming.filter { !$0.isIncome }.reduce(0) { $0 + $1.amount }
        let inn = coming.filter(\.isIncome).reduce(0) { $0 + $1.amount }
        let daysLeft = max(1, c.dateComponents([.day], from: c.startOfDay(for: now), to: p.end).day ?? 1)
        let budget = budgets.filter { k, _ in !category(k).isIncome }.values.reduce(0, +)
        var free: Ore?
        if income + inn > 0 { free = income + inn - spent - out }
        else if budget > 0 { free = budget - spent }
        let gone = max(1, p.dayCount - daysLeft + 1)
        // Faste poster er kjente beløp, så bare resten regnes videre i samme tempo.
        let fixed = entries.filter { !$0.isIncome && $0.recurringID != nil && p.contains($0.date) }.reduce(0) { $0 + $1.amount }
            + receipts.filter { $0.kind == .invoice && p.contains($0.budgetDate) }.reduce(0) { $0 + $1.total }
        let forecast = gone >= 5 ? fixed + out + Int(Double(spent - fixed) / Double(gone) * Double(p.dayCount)) : nil
        return MonthSummary(period: p, spent: spent, income: income, upcoming: out, upcomingIncome: inn, free: free,
                            perDay: free.map { max(0, $0 / daysLeft) }, daysLeft: daysLeft, forecast: forecast)
    }

    /// Fører alle faste poster som har forfalt. Returnerer antallet nye.
    @discardableResult
    mutating func postRecurring(now: Date) -> Int {
        var count = 0
        for i in recurring.indices where recurring[i].active {
            while count < 2000 {
                let d = recurring[i].next(Fmt.calendar)
                if d > now { break }
                let r = recurring[i]
                let id = Household.stableID("fast-\(r.id.uuidString)-\(r.posted)")
                if !entries.contains(where: { $0.id == id }) { entries.append(Entry(id: id, title: r.title, amount: r.amount, isIncome: r.isIncome, categoryID: r.categoryID, date: d, recurringID: r.id)) }
                recurring[i].posted += 1
                count += 1
            }
        }
        return count
    }

    // MARK: Kontroll

    func duplicate(of r: Receipt) -> Receipt? {
        receipts.first { o in
            guard o.id != r.id, o.total == r.total else { return false }
            if let a = o.invoice?.kid, let b = r.invoice?.kid { return a == b && abs(o.date.timeIntervalSince(r.date)) < 86400 * 20 }
            return o.store == r.store && Fmt.calendar.isDate(o.date, inSameDayAs: r.date)
        }
    }

    /// En manuelt eller automatisk ført post som ser ut til å være den samme betalingen.
    func matchingEntry(for r: Receipt) -> Entry? {
        entries.first { !$0.isIncome && $0.amount == r.total && abs($0.date.timeIntervalSince(r.budgetDate)) < 86400 * 4 }
    }

    // MARK: Prisutvikling

    struct PriceChange: Identifiable { var product: Product; var from: Ore; var to: Ore; var since: Date
        var id: UUID { product.id }
        var percent: Double { from > 0 ? (Double(to) / Double(from) - 1) * 100 : 0 } }

    /// Varer kjøpt minst to ganger med minst 14 dagers mellomrom, i samme enhet.
    func priceChanges(since: Date? = nil) -> [PriceChange] {
        var out: [PriceChange] = []
        let map = Dictionary(products.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for (id, list) in Dictionary(grouping: purchases().filter { since == nil || $0.date >= since! }, by: { $0.line.productID! }) {
            let s = list.sorted { $0.date < $1.date }
            guard let p = map[id], let a = s.first, let b = s.last, a.line.unit == b.line.unit,
                  b.date.timeIntervalSince(a.date) >= 86400 * 14, a.line.unitPrice > 0, b.line.unitPrice > 0 else { continue }
            out.append(PriceChange(product: p, from: a.line.unitPrice, to: b.line.unitPrice, since: a.date))
        }
        return out.sorted { abs($0.percent) > abs($1.percent) }
    }

    /// Din egen prisvekst: varene du faktisk kjøper, vektet etter hvor mye du bruker på dem.
    func personalInflation(since: Date? = nil) -> (percent: Double, count: Int)? {
        let c = priceChanges(since: since)
        guard c.count >= 3 else { return nil }
        let totals = Dictionary(grouping: purchases(), by: { $0.line.productID! }).mapValues { $0.reduce(0) { $0 + $1.line.total } }
        var w = 0.0, s = 0.0
        for x in c { let k = Double(max(1, totals[x.id] ?? 1)); w += k; s += k * x.percent }
        return (s / w, c.count)
    }

    /// Siste kjente pris per enhet, billigste butikk først.
    func cheapest(_ product: UUID) -> StorePrice? {
        Analytics.storePrices(purchases().filter { $0.line.productID == product }).first
    }

    // MARK: Søk

    func search(_ text: String) -> [Receipt] {
        let words = TextTools.normalize(text).split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [] }
        let names = Dictionary(products.map { ($0.id, $0.name + " " + $0.group) }, uniquingKeysWith: { a, _ in a })
        return receipts.filter { (r: Receipt) -> Bool in
            var hay: [String] = [r.store, r.note, Fmt.date(r.date), Fmt.plain(r.total), category(r.categoryID).name,
                                 project(r.projectID)?.name ?? "", r.invoice?.number ?? "", r.invoice?.kid ?? ""]
            for l in r.lines { hay.append(l.name); if let p = l.productID, let n = names[p] { hay.append(n) } }
            let n = TextTools.normalize(hay.joined(separator: " "))
            return words.allSatisfy { n.contains($0) }
        }.sorted { $0.date > $1.date }
    }
}

// MARK: - Eksport

enum Export {
    private static func cell(_ s: String) -> String {
        // Hindrer at tekst fra en kvittering tolkes som en formel i regnearket.
        var t = s.replacingOccurrences(of: "\"", with: "\"\"").replacingOccurrences(of: "\n", with: " ")
        if let f = t.first, "=+@\t".contains(f) || (f == "-" && Fmt.parseNumber(t) == nil) { t = "'" + t }
        return "\"" + t + "\""
    }

    /// Semikolon og komma som desimaltegn, slik norsk Excel venter.
    static func lines(_ d: AppData, project: UUID? = nil, period: Period? = nil) -> String {
        var out = "\u{FEFF}Dato;Butikk;Type;Prosjekt;Gruppe;Vare;Mengde;Enhet;Enhetspris;Sum\r\n"
        for r in d.receipts.sorted(by: { $0.date < $1.date }) where period?.contains(r.date) ?? true {
            for l in r.lines where project == nil || (l.projectID ?? r.projectID) == project {
                let p = d.product(l.productID)
                let cells: [String] = [Fmt.shortDate(r.date), r.store, r.storeType.title, d.project(l.projectID ?? r.projectID)?.name ?? "",
                                       p?.group ?? "", p?.name ?? l.name, plain(l.quantity), l.unit, Fmt.plain(l.unitPrice), Fmt.plain(l.total)]
                out += cells.map { cell($0) }.joined(separator: ";") + "\r\n"
            }
        }
        return out
    }

    static func money(_ d: AppData, project: UUID? = nil, period: Period? = nil) -> String {
        var rows: [(Date, String)] = []
        func add(_ date: Date, _ kind: String, _ name: String, _ cat: String, _ proj: UUID?, _ amount: Ore, _ note: String) {
            let cells: [String] = [Fmt.shortDate(date), kind, name, d.category(cat).name, d.project(proj)?.name ?? "", Fmt.plain(amount), note]
            rows.append((date, cells.map { cell($0) }.joined(separator: ";")))
        }
        for r in d.receipts where period?.contains(r.date) ?? true {
            if let project, !r.touches(project) { continue }
            let a = project.map { r.amount(in: $0) } ?? r.total
            add(r.date, r.kind == .invoice ? "Faktura" : "Kvittering", r.store, r.categoryID, r.projectID, -a, r.note)
        }
        for e in d.entries where period?.contains(e.date) ?? true {
            if let project, e.projectID != project { continue }
            add(e.date, e.isIncome ? "Inntekt" : "Utgift", e.title, e.categoryID, e.projectID, e.isIncome ? e.amount : -e.amount, e.note)
        }
        rows.sort { $0.0 < $1.0 }
        return "\u{FEFF}Dato;Type;Navn;Kategori;Prosjekt;Beløp;Notat\r\n" + rows.map { $0.1 + "\r\n" }.joined()
    }

    private static func plain(_ q: Double) -> String {
        Fmt.number(q).replacingOccurrences(of: "\u{00A0}", with: "").replacingOccurrences(of: "−", with: "-")
    }
}
