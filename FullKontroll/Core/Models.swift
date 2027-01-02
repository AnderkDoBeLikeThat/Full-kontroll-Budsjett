import Foundation

/// All beløp lagres som hele øre, slik at summer alltid stemmer.
typealias Ore = Int

// MARK: - Butikktype

enum StoreType: String, Codable, CaseIterable, Identifiable {
    case dagligvare, byggevare, elektronikk, interior, klaer, apotek, drivstoff, servering
    case sport, hage, bil, vin, bok, dyr, netthandel, tjeneste, annet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dagligvare: return "Dagligvarebutikk"
        case .byggevare: return "Byggevarehandel"
        case .elektronikk: return "Elektronikk"
        case .interior: return "Møbler og interiør"
        case .klaer: return "Klær og sko"
        case .apotek: return "Apotek og helse"
        case .drivstoff: return "Bensinstasjon og lading"
        case .servering: return "Kafé og restaurant"
        case .sport: return "Sport og fritid"
        case .hage: return "Hage og blomster"
        case .bil: return "Bil og verktøy"
        case .vin: return "Vinmonopol"
        case .bok: return "Bok og leker"
        case .dyr: return "Dyrebutikk"
        case .netthandel: return "Netthandel"
        case .tjeneste: return "Tjenester og regninger"
        case .annet: return "Andre butikker"
        }
    }

    var symbol: String {
        switch self {
        case .dagligvare: return "cart.fill"
        case .byggevare: return "hammer.fill"
        case .elektronikk: return "tv.fill"
        case .interior: return "sofa.fill"
        case .klaer: return "tshirt.fill"
        case .apotek: return "cross.case.fill"
        case .drivstoff: return "fuelpump.fill"
        case .servering: return "fork.knife"
        case .sport: return "figure.run"
        case .hage: return "leaf.fill"
        case .bil: return "wrench.and.screwdriver.fill"
        case .vin: return "wineglass.fill"
        case .bok: return "book.fill"
        case .dyr: return "pawprint.fill"
        case .netthandel: return "shippingbox.fill"
        case .tjeneste: return "doc.text.fill"
        case .annet: return "bag.fill"
        }
    }

    var defaultCategory: String {
        switch self {
        case .dagligvare: return "mat"
        case .byggevare, .hage: return "bolig"
        case .elektronikk: return "elektronikk"
        case .interior: return "interior"
        case .klaer: return "klaer"
        case .apotek: return "helse"
        case .drivstoff, .bil: return "transport"
        case .servering: return "ute"
        case .sport, .bok: return "fritid"
        case .vin: return "alkohol"
        case .dyr: return "dyr"
        case .tjeneste: return "regninger"
        case .netthandel, .annet: return "annet"
        }
    }
}

// MARK: - Kategori

struct BudgetCategory: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var symbol: String
    var color: Int
    var isIncome: Bool = false

    static let defaults: [BudgetCategory] = [
        .init(id: "mat", name: "Mat og dagligvarer", symbol: "cart.fill", color: 0),
        .init(id: "bolig", name: "Bygg og oppussing", symbol: "hammer.fill", color: 1),
        .init(id: "hus", name: "Husleie og lån", symbol: "house.fill", color: 2),
        .init(id: "regninger", name: "Strøm og regninger", symbol: "bolt.fill", color: 3),
        .init(id: "transport", name: "Transport og bil", symbol: "car.fill", color: 4),
        .init(id: "ute", name: "Kafé og restaurant", symbol: "fork.knife", color: 5),
        .init(id: "interior", name: "Møbler og interiør", symbol: "sofa.fill", color: 6),
        .init(id: "klaer", name: "Klær og sko", symbol: "tshirt.fill", color: 7),
        .init(id: "helse", name: "Helse og velvære", symbol: "heart.fill", color: 8),
        .init(id: "barn", name: "Barn", symbol: "figure.and.child.holdinghands", color: 9),
        .init(id: "fritid", name: "Fritid og sport", symbol: "figure.run", color: 10),
        .init(id: "elektronikk", name: "Elektronikk", symbol: "tv.fill", color: 11),
        .init(id: "abonnement", name: "Abonnementer", symbol: "repeat", color: 6),
        .init(id: "dyr", name: "Dyr", symbol: "pawprint.fill", color: 1),
        .init(id: "reise", name: "Reise", symbol: "airplane", color: 4),
        .init(id: "alkohol", name: "Vin og øl", symbol: "wineglass.fill", color: 7),
        .init(id: "gaver", name: "Gaver", symbol: "gift.fill", color: 8),
        .init(id: "annet", name: "Annet", symbol: "square.grid.2x2.fill", color: 11),
        .init(id: "lonn", name: "Lønn", symbol: "banknote.fill", color: 0, isIncome: true),
        .init(id: "stotte", name: "Støtte og trygd", symbol: "building.columns.fill", color: 2, isIncome: true),
        .init(id: "inntekt", name: "Annen inntekt", symbol: "plus.circle.fill", color: 10, isIncome: true)
    ]
}

// MARK: - Prosjekt

struct Project: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String = "folder.fill"
    var color: Int = 0
    var budget: Ore? = nil
    var note: String = ""
    var created = Date()
    var archived = false
    /// Bare på denne telefonen. Deles aldri med husstanden.
    var isPrivate: Bool? = nil

    /// Navnet i lister der du velger prosjekt.
    var label: String { isPrivate == true ? name + " (privat)" : name }

    static let symbols = ["cart.fill", "hammer.fill", "bed.double.fill", "stairs", "shower.fill", "house.fill",
                          "paintbrush.fill", "leaf.fill", "car.fill", "airplane", "gift.fill", "party.popper.fill",
                          "figure.and.child.holdinghands", "pawprint.fill", "sofa.fill", "tent.fill", "sailboat.fill",
                          "book.fill", "heart.fill", "folder.fill"]
}

// MARK: - Kvittering

enum ReceiptKind: String, Codable { case receipt, invoice }

/// Utsnitt av bildet i normaliserte koordinater (0–1, origo øverst til venstre).
struct Box: Codable, Hashable {
    var x: Double, y: Double, w: Double, h: Double
    var maxX: Double { x + w }
    var maxY: Double { y + h }
    var midY: Double { y + h / 2 }

    func union(_ o: Box) -> Box {
        let nx = min(x, o.x), ny = min(y, o.y)
        return Box(x: nx, y: ny, w: max(maxX, o.maxX) - nx, h: max(maxY, o.maxY) - ny)
    }
}

struct ReceiptLine: Codable, Identifiable, Hashable {
    var id = UUID()
    var raw: String
    var name: String
    var quantity: Double = 1
    var unit: String = "stk"
    /// Sluttsum for linjen etter rabatt.
    var total: Ore
    var discount: Ore = 0
    var isDeposit = false
    var ean: String? = nil
    var productID: UUID? = nil
    /// Overstyrer prosjektet til kvitteringen for bare denne varen.
    var projectID: UUID? = nil
    var page: Int = 0
    var box: Box? = nil
    /// Varen er ført uten at brukeren vet hva den kostet.
    var priceUnknown: Bool? = nil
    /// Prisen er hentet fra et tidligere kjøp.
    var estimated: Bool? = nil
    /// Gruppen brukeren valgte ved skanning. Flyttes til varen når kvitteringen lagres.
    var group: String? = nil

    var hasPrice: Bool { priceUnknown != true }
    var unitPrice: Ore {
        quantity > 0 ? Int((Double(total) / quantity).rounded()) : total
    }
}

extension ReceiptLine {
    /// Samme vare til samme pris på flere linjer, slått inn hver for seg. Vises som én vare med riktig antall.
    /// Linjene lagres som de er, så ingenting går tapt.
    static func grouped(_ lines: [ReceiptLine]) -> [(line: ReceiptLine, count: Int)] {
        var out: [(line: ReceiptLine, count: Int)] = []
        for l in lines {
            func same(_ o: ReceiptLine) -> Bool {
                !l.isDeposit && !o.isDeposit && l.unit == "stk" && o.unit == "stk" && l.total > 0 && o.total > 0 && l.hasPrice == o.hasPrice && l.unitPrice == o.unitPrice && l.projectID == o.projectID
                    && TextTools.normalize(l.name) == TextTools.normalize(o.name)
            }
            guard let i = out.firstIndex(where: { same($0.line) }) else { out.append((l, 1)); continue }
            out[i].line.quantity += l.quantity; out[i].line.total += l.total; out[i].line.discount += l.discount
            if let a = out[i].line.box, let b = l.box, out[i].line.page == l.page { out[i].line.box = a.union(b) }
            out[i].count += 1
        }
        return out
    }
}

struct InvoiceInfo: Codable, Hashable {
    var number: String? = nil
    var kid: String? = nil
    var account: String? = nil
    var due: Date? = nil
    var paid = false
}

struct Receipt: Codable, Identifiable, Hashable {
    var id = UUID()
    var kind: ReceiptKind = .receipt
    var projectID: UUID
    var store: String
    var storeType: StoreType = .annet
    var categoryID: String = "annet"
    var date: Date
    var total: Ore
    var vat: Ore? = nil
    var lines: [ReceiptLine] = []
    var pages: [String] = []
    var text: String = ""
    var note: String = ""
    var invoice: InvoiceInfo? = nil
    var returnBy: Date? = nil
    var warrantyUntil: Date? = nil
    var created = Date()
    /// Hvem i husstanden som la den inn.
    var by: String? = nil

    var lineSum: Ore { lines.reduce(0) { $0 + $1.total } }
    /// Stemmer varelinjene med totalen (tåler øreavrunding)?
    var balances: Bool { !lines.isEmpty && abs(lineSum - total) <= 100 }
    var isManual: Bool { pages.isEmpty }
}

// MARK: - Varer

struct Product: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var group: String
    /// Navn slik de sto på kvitteringene, normalisert. Brukes til å kjenne igjen varen senere.
    var aliases: [String] = []
    var eans: [String] = []
    /// Satt når brukeren selv har endret navn eller gruppe.
    var edited = false
    /// Varen på nettsiden til butikken.
    var link: String? = nil
}

/// Par av varer brukeren har sagt at ikke er det samme.
struct ProductPair: Codable, Hashable {
    var a: UUID, b: UUID
    init(_ x: UUID, _ y: UUID) {
        if x.uuidString < y.uuidString { a = x; b = y } else { a = y; b = x }
    }
}

// MARK: - Penger inn og ut

struct Entry: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var amount: Ore
    var isIncome = false
    var categoryID: String
    var projectID: UUID? = nil
    var date: Date
    var recurringID: UUID? = nil
    var note: String = ""
    var by: String? = nil
    var payslip: Payslip? = nil
}

enum Interval: String, Codable, CaseIterable, Identifiable {
    case week, twoWeeks, month, quarter, halfYear, year
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: return "Hver uke"
        case .twoWeeks: return "Hver 2. uke"
        case .month: return "Hver måned"
        case .quarter: return "Hvert kvartal"
        case .halfYear: return "Hvert halvår"
        case .year: return "Hvert år"
        }
    }
    var perMonth: Double {
        switch self {
        case .week: return 52.0 / 12
        case .twoWeeks: return 26.0 / 12
        case .month: return 1
        case .quarter: return 1.0 / 3
        case .halfYear: return 1.0 / 6
        case .year: return 1.0 / 12
        }
    }
    /// Dato nummer `n` regnet fra startdatoen. Regnes alltid fra start, så 31. ikke sklir til 28.
    func date(from start: Date, n: Int, calendar: Calendar) -> Date {
        switch self {
        case .week: return calendar.date(byAdding: .day, value: 7 * n, to: start) ?? start
        case .twoWeeks: return calendar.date(byAdding: .day, value: 14 * n, to: start) ?? start
        case .month: return calendar.date(byAdding: .month, value: n, to: start) ?? start
        case .quarter: return calendar.date(byAdding: .month, value: 3 * n, to: start) ?? start
        case .halfYear: return calendar.date(byAdding: .month, value: 6 * n, to: start) ?? start
        case .year: return calendar.date(byAdding: .year, value: n, to: start) ?? start
        }
    }
}

struct Recurring: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var amount: Ore
    var isIncome = false
    var categoryID: String
    var interval: Interval = .month
    var start: Date
    /// Antall forekomster som allerede er ført.
    var posted: Int = 0
    var active = true
    var remind = false

    func next(_ calendar: Calendar) -> Date { interval.date(from: start, n: posted, calendar: calendar) }
    var monthly: Ore { Int((Double(amount) * interval.perMonth).rounded()) }
}

struct Goal: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String = "star.fill"
    var color: Int = 3
    var target: Ore
    var saved: Ore = 0
    var deadline: Date? = nil
}

struct ShoppingItem: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var quantity: Double = 1
    var productID: UUID? = nil
    var done = false
    /// Hva middagene trenger av varen.
    var parts: [NeedPart]? = nil
    /// Laget av middagsplanen, ikke skrevet inn for hånd.
    var fromMeals: Bool? = nil
}

struct AppSettings: Codable, Hashable {
    var onboarded = false
    var lock = false
    var reminders = false
    var smartAI = true
    /// Dagen budsjettmåneden starter, for eksempel lønningsdagen.
    var monthStart = 1
    /// Navnet de andre i husstanden ser.
    var myName: String? = nil
    /// Hvor mange som vanligvis spiser middag.
    var mealPortions: Int? = nil
    var favoriteMeals: [String]? = nil
}

/// Alt brukeren har lagret.
///
/// Nye felt i modellene må være valgfrie (`?`), ellers kan ikke eldre datafiler leses.
struct AppData: Codable {
    var version = 3
    var projects: [Project] = []
    var receipts: [Receipt] = []
    var products: [Product] = []
    var notSame: [ProductPair] = []
    var categories: [BudgetCategory] = BudgetCategory.defaults
    var entries: [Entry] = []
    var recurring: [Recurring] = []
    var budgets: [String: Ore] = [:]
    var goals: [Goal] = []
    var shopping: [ShoppingItem] = []
    var settings = AppSettings()
    var everydayProjectID: UUID? = nil
    /// Egne varegrupper brukeren har laget.
    var customGroups: [String] = []
    /// Middagsplanen og egne oppskrifter.
    var meals: [Meal]? = nil
    var recipes: [OwnRecipe]? = nil
}
