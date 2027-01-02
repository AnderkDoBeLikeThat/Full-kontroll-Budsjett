import SwiftUI

/// Oppstart med eksempeldata, bare i utviklingsbygg. Brukes til skjermbilder og tester.
@MainActor
enum Demo {
    static var route: Route?
    static var question: String?
    static var sheet: (String, Product)?
    static var pantry = false, picking = false, recipe = false

    static func store() -> Store {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-demo") else { return Store() }
        let screen = args.indices.contains(i + 1) ? args[i + 1] : "hjem"
        if screen == "start" { return Store(demo: AppData()) }
        if screen == "tom" { var d = AppData(); d.settings.onboarded = true; return Store(demo: d) }
        let s = Store(demo: DemoData.make())
        let d = s.data
        switch screen {
        case "kvitteringer": s.tab = .receipts
        case "varer": s.tab = .items
        case "prosjekter": s.tab = .projects
        case "kvittering": route = .receipt(d.receipts.first { $0.store == "Byggmax" }!.id)
        case "dagligvare": route = .receipt(d.receipts.last { $0.store == "REMA 1000" }!.id)
        case "faktura": route = .receipt(d.receipts.first { $0.kind == .invoice }!.id)
        case "mappe": route = .folder(.byggevare, nil)
        case "vare": route = .product(d.products.first { $0.group == "Fugemasse" && $0.name.lowercased().contains("hvit") }!.id)
        case "romme": route = .product(d.products.first { $0.group == "Rømme" }!.id)
        case "gruppe": route = .group("Fugemasse", nil, nil)
        case "prosjekt": route = .project(d.projects[1].id)
        case "okonomi": route = .economy
        case "budsjett": route = .budget
        case "faste": route = .recurring
        case "sparemal": route = .goals
        case "priser": route = .prices
        case "handleliste": route = .shopping
        case "ukeplan": route = .meals
        case "velgmiddag": route = .meals; picking = true
        case "harjeg": route = .meals; pantry = true
        case "oppskrift": route = .meal(d.mealList.first { $0.dish == "carbonara" && $0.day >= Day.key(Date()) }!.id)
        case "velgselv": route = .meal(d.mealList.first { $0.manual == true }!.id)
        case "oppskrifter": route = .recipes
        case "egenoppskrift": route = .recipes; recipe = true
        case "middagskalender": route = .mealCalendar
        case "rett": route = .mealStats("taco")
        case "innstillinger": route = .settings
        case "husstand": route = .household; s.household.preview()
        case "husstand-av": route = .household
        case "omrade": route = .area(.building, nil, nil)
        case "ukjente": route = .unsorted
        case "ukjent", "finn": sheet = (screen, d.products.first { $0.name.hasPrefix(screen == "finn" ? "Selvbygg" : "Universalsett") }!)
        case "lonn": route = .payslips
        case "lonnsslipp": s.scan = ScanRequest(source: .payslip, images: [ReceiptArt.image(DemoData.payslip, columns: 56).image])
        case "maneder": route = .months
        case "spor": question = "Hvor mye fugemasse har jeg kjøpt i år?"; s.askOpen = true
        case "leggtil": s.scan = ScanRequest()
        case "manuell": s.scan = ScanRequest(source: .manual)
        case "skann": s.scan = ScanRequest(source: .file, images: [ReceiptArt.image(DemoData.scanSample, wear: 1).image])
        case "tvil": s.scan = ScanRequest(source: .file, images: [ReceiptArt.image(DemoData.scanSample.replacingOccurrences(of: "49,90", with: "4 ,  "), wear: 1).image])
        default: break
        }
        return s
        #else
        return Store()
        #endif
    }
}

#if DEBUG
/// Tegner en kvittering som bilde, med litt slitasje.
enum ReceiptArt {
    struct Result { var image: UIImage; var fragments: [TextFragment] }

    static func image(_ text: String, wear: Int = 0, seed: UInt64 = 7, columns: Int = 40, fontName: String = "Menlo") -> Result {
        let lines = text.components(separatedBy: "\n")
        let size: CGFloat = 26, font = UIFont(name: fontName, size: size) ?? .monospacedSystemFont(ofSize: size, weight: .regular)
        let cw = ("0" as NSString).size(withAttributes: [.font: font]).width
        let widest = max(columns, lines.map(\.count).max() ?? columns)
        let w = CGFloat(widest) * cw + 90, step = size * 1.42, h = CGFloat(lines.count) * step + 150
        var rng = Lcg(state: seed)
        var frags: [TextFragment] = []
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        var img = UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { c in
            UIColor(red: 0.975, green: 0.97, blue: 0.955, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
            let ink = UIColor(white: wear > 1 ? 0.38 : wear > 0 ? 0.24 : 0.12, alpha: 1)
            for (i, l) in lines.enumerated() {
                let y = 70 + CGFloat(i) * step
                var from = l.startIndex
                for m in Rx.all(#"\S+(?: \S+)*"#, in: l) {
                    let found = l.range(of: m[0], range: from..<l.endIndex)
                    let at = found.map { l.distance(from: l.startIndex, to: $0.lowerBound) } ?? 0
                    from = found?.upperBound ?? from
                    let x = 45 + CGFloat(at) * cw, tw = CGFloat(m[0].count) * cw
                    (m[0] as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: [.font: i == 0 ? UIFont(name: "Menlo-Bold", size: size) ?? font : font, .foregroundColor: ink])
                    frags.append(TextFragment(text: m[0], box: Box(x: x / w, y: y / h, w: tw / w, h: size * 1.15 / h)))
                }
            }
            if wear > 0 {
                for _ in 0..<(wear * 260) { UIColor(white: rng.next() < 0.5 ? 0.55 : 1, alpha: 0.35).setFill(); c.fill(CGRect(x: rng.next() * w, y: rng.next() * h, width: 1 + rng.next() * 2, height: 1 + rng.next() * 2)) }
                for _ in 0..<(wear * 2) { UIColor(white: 0.6, alpha: 0.13).setFill(); c.fill(CGRect(x: 0, y: rng.next() * h, width: w, height: 2 + rng.next() * 5)) }
            }
        }
        if wear > 1 { img = rotated(img, by: (rng.next() - 0.5) * 0.05 * Double(wear - 1)) }
        return Result(image: img, fragments: frags)
    }

    private static func rotated(_ i: UIImage, by a: Double) -> UIImage {
        let s = CGSize(width: i.size.width * 1.08, height: i.size.height * 1.05), f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: s, format: f).image { c in
            UIColor(red: 0.42, green: 0.36, blue: 0.3, alpha: 1).setFill(); c.fill(CGRect(origin: .zero, size: s))
            c.cgContext.translateBy(x: s.width / 2, y: s.height / 2); c.cgContext.rotate(by: a)
            i.draw(in: CGRect(x: -i.size.width / 2, y: -i.size.height / 2, width: i.size.width, height: i.size.height))
        }
    }

    struct Lcg { var state: UInt64; mutating func next() -> Double { state = state &* 6364136223846793005 &+ 1442695040888963407; return Double(state >> 33) / Double(1 << 31) } }
}

enum DemoData {
    static let scanSample = """
    KIWI 505 TORSHOV
    Vogts gate 64, 0477 Oslo
    Org.nr 000 000 000 MVA
    Salgskvittering 88213  \(Fmt.shortDate(Date())) 16:42

    TINE RØMME 35% 300G   15%     28,90
    KJØTTDEIG 14% 400G    15%     59,90
    TOMATER KLASE         15%
      0,612 kg x 49,90 kr/kg      30,54
    COCA-COLA 1,5L        15%     65,80
      2 x 32,90
    PANT                           6,00
    GROVBRØD              15%     49,90
    TOALETTPAPIR 8PK      25%     54,90
    RABATT                       -10,00
    ------------------------------------
    SUM 9 varer                  285,94
    BankAxept                    285,94
    """

    static let payslip = """
    Nordlys Bygg AS
    Lønnsslipp for denne måneden
    Ansatt: Kari Nordmann
    Utbetalingsdato        \(Fmt.shortDate(Date()))

                         Denne periode     Hittil i år
    Fastlønn                 45 000,00      540 000,00
    Overtid                   3 200,00       21 000,00
    Bruttolønn               48 200,00      561 000,00
    Skattetrekk             -14 460,00     -168 000,00
    Netto utbetalt           33 740,00      393 000,00
    """

    static func make() -> AppData {
        let c = Fmt.calendar, now = Date()
        func ago(_ days: Int) -> Date { c.date(bySettingHour: 12, minute: 0, second: 0, of: c.date(byAdding: .day, value: -days, to: now)!)! }
        var d = AppData()
        d.settings.onboarded = true
        let home = Project(name: "Dagligdags", symbol: "cart.fill", color: 0)
        let cellar = Project(name: "Oppussing av kjeller", symbol: "stairs", color: 1, budget: 6_500_000)
        let bed = Project(name: "Soverommet", symbol: "bed.double.fill", color: 6, budget: 2_000_000)
        let trip = Project(name: "Gaver", symbol: "gift.fill", color: 4, budget: 1_500_000, isPrivate: true)
        d.projects = [home, cellar, bed, trip]; d.everydayProjectID = home.id

        func add(_ text: String, _ project: Project, _ days: Int, paid: Bool = true, dueIn: Int? = nil) {
            let art = ReceiptArt.image(text.replacingOccurrences(of: "{D}", with: Fmt.shortDate(ago(days))).replacingOccurrences(of: "{F}", with: Fmt.shortDate(c.date(byAdding: .day, value: dueIn ?? 0, to: now)!)), wear: 1, seed: UInt64(days + 3))
            let p = ReceiptParser.parse(fragments: art.fragments, now: now)
            var r = Receipt(projectID: project.id, store: p.store ?? "Ukjent", storeType: p.storeType, categoryID: p.storeType.defaultCategory, date: p.date ?? ago(days), total: p.total ?? 0)
            r.kind = p.kind; r.vat = p.vat; r.lines = p.lines; r.text = p.text; r.invoice = p.kind == .invoice ? p.invoice : nil; r.invoice?.paid = paid
            if let n = Storage.saveImage(art.image) { r.pages = [n] }
            d.link(&r); d.receipts.append(r)
        }
        func shop(_ head: String, _ lines: [(String, Int, Double)]) -> String {
            var out = "\(head)\nKvittering   {D}  14:05\n\n", sum = 0
            for l in lines {
                let price = Int((l.2 * 100).rounded()), t = price * l.1; sum += t
                let name = l.0, amount = Fmt.plain(t)
                if l.1 > 1 { out += name + "\n" + pad("  \(l.1) stk x \(Fmt.plain(price))", amount) + "\n" } else { out += pad(name, amount) + "\n" }
            }
            return out + "\n" + pad("SUM", Fmt.plain(sum)) + "\n" + pad("BankAxept", Fmt.plain(sum)) + "\nTakk for handelen"
        }
        func pad(_ a: String, _ b: String) -> String { a + String(repeating: " ", count: max(2, 40 - a.count - b.count)) + b }

        add(shop("BYGGMAX ALNABRU", [("OSB-3 PLATE 12X1220X2440MM", 8, 249), ("TEC7 FUGEMASSE HVIT 310ML", 4, 159), ("GIPSPLATE 13X1200X2400MM", 14, 119), ("GIPSSKRUER 1000STK", 2, 149)]), cellar, 96)
        add(shop("OBS BYGG HAUGENSTUA", [("Osb plate 12 mm 1220x2440", 4, 269), ("Tec 7 hvit 310 ml", 6, 179), ("Silikon transparent 300ml", 2, 79), ("Glava isolasjon 98mm", 5, 329), ("Selvbygg sort", 2, 599), ("Tappestykke sort", 2, 149), ("Universalsett 20mm", 1, 59), ("48x98 impregnert", 6, 129), ("48x98 gran c24", 10, 89), ("48x68 hvit", 4, 99)]), cellar, 61)
        add(shop("BILTEMA", [("Avløpsrør 110 mm 2 m", 2, 189), ("Avløpsbend 110 mm 45", 3, 49.9), ("Arbeidshansker str 10", 2, 39.9), ("Maskeringstape 38mm", 3, 29.9)]), cellar, 40)
        add(shop("MAXBO SKØYEN", [("LADY PURE COLOR 2,7L HVIT", 2, 799), ("MALERRULL 25CM", 1, 129), ("SPARKELMASSE 5L", 1, 249), ("TEC7 SVART 310ML", 1, 189)]), bed, 12)
        add(shop("CLAS OHLSON", [("LED-PÆRE E27 3PK", 2, 99.9), ("Skjøteledning 3m", 1, 149)]), bed, 9)
        let food: [(Int, String, Double)] = [(118, "REMA 1000 SAGENE", 25.9), (88, "KIWI 505 TORSHOV", 26.9), (57, "REMA 1000 SAGENE", 26.9), (33, "COOP EXTRA STORO", 29.9), (13, "KIWI 505 TORSHOV", 28.9), (4, "REMA 1000 SAGENE", 27.9)]
        for (i, f) in food.enumerated() {
            add(shop(f.1, [("TINE RØMME 35% 300G", 1 + i % 2, f.2), ("KJØTTDEIG 14% 400G", 1, 54.9 + Double(i)), ("GROVBRØD", 1, 34.9 + Double(i) * 2), ("COCA-COLA 1,5L", 2, 31.9), ("NORVEGIA 1KG", 1, 129 + Double(i) * 3), ("BANANER", 1, 21.5)] + (i == 5 ? [("ROSENKÅL 400G", 1, 29.9), ("ROSENKÅL 400G", 1, 29.9), ("POTET 1,5KG KOKEFAST", 2, 34.9)] : [])), home, f.0)
        }
        add(shop("CIRCLE K SINSEN", [("BLYFRI 95", 1, 742.3)]), home, 7)
        add(shop("PEPPES PIZZA", [("Pizza stor", 1, 329), ("Brus 0,5L", 3, 59)]), home, 10)
        add(shop("ELKJØP LØRENSKOG", [("Støvsuger trådløs", 1, 2990)]), home, 18)
        add("""
        Rørlegger Hansen AS                FAKTURA
        Fakturanummer:   20417
        Fakturadato:     {D}
        Forfallsdato:    {F}
        Beskrivelse        Antall    Pris     Beløp
        Arbeidstimer rørlegger   4 timer  1 150,00  4 600,00
        Avløpsrør 110 mm         2 stk      199,00    398,00
        Å betale                              4 998,00
        Kontonummer: 8601.11.17947
        KID: 1234567897
        """, cellar, 11, paid: false, dueIn: 5)
        if let i = d.receipts.firstIndex(where: { $0.store == "Elkjøp" }) { d.receipts[i].returnBy = c.date(byAdding: .day, value: 5, to: now); d.receipts[i].warrantyUntil = c.date(byAdding: .year, value: 5, to: d.receipts[i].date) }

        let m = Period.month(containing: now).start
        func day(_ n: Int, _ back: Int) -> Date { c.date(byAdding: .hour, value: 12, to: c.date(byAdding: .day, value: n - 1, to: c.date(byAdding: .month, value: -back, to: m)!)!)! }
        d.recurring = [
            Recurring(title: "Lønn", amount: 3_640_000, isIncome: true, categoryID: "lonn", start: day(12, 4)),
            Recurring(title: "Husleie", amount: 1_250_000, categoryID: "hus", start: day(1, 4)),
            Recurring(title: "Tibber strøm", amount: 98_400, categoryID: "regninger", start: day(20, 4)),
            Recurring(title: "Mobilabonnement", amount: 34_900, categoryID: "abonnement", start: day(3, 4), remind: true),
            Recurring(title: "Netflix", amount: 15_900, categoryID: "abonnement", start: day(8, 4)),
            Recurring(title: "Bilforsikring", amount: 184_500, categoryID: "transport", interval: .quarter, start: day(5, 4))
        ]
        for n in 1...3 { d.addPayslip(Entry(title: "Lønn fra Nordlys Bygg AS", amount: 3_640_000 + n * 21_000, isIncome: true, categoryID: "lonn", date: day(12, n), payslip: Payslip(employer: "Nordlys Bygg AS", gross: 5_200_000 + n * 30_000, tax: 1_560_000 + n * 9_000))) }
        d.budgets = ["mat": 550_000, "ute": 80_000, "transport": 150_000, "bolig": 1_200_000]
        d.goals = [Goal(name: "Ny sofa", symbol: "sofa.fill", color: 6, target: 1_800_000, saved: 720_000, deadline: c.date(byAdding: .month, value: 5, to: now)), Goal(name: "Bufferkonto", symbol: "umbrella.fill", color: 2, target: 5_000_000, saved: 3_100_000)]
        let sour = d.products.first { $0.group == "Rømme" }, meat = d.products.first { $0.group == "Kjøttdeig" }
        d.shopping = [ShoppingItem(name: sour?.name ?? "Rømme", quantity: 2, productID: sour?.id), ShoppingItem(name: meat?.name ?? "Kjøttdeig", productID: meat?.id), ShoppingItem(name: "Kaffe"), ShoppingItem(name: "Batterier", done: true)]
        // Middager: fortid til kalenderen, og en uke fram i tid. Datoene følger dagen i dag.
        let today = Day.key(now)
        d.recipeList = [OwnRecipe(name: "Mammas kyllinggryte", emoji: "🥘", minutes: 45, items: ["600 g kyllingfilet", "2 dl fløte", "1 stk purreløk", "4 dl ris"].compactMap { Cookbook.item($0) }, steps: ["Brun kyllingen i smør.", "Ha i purreløk og fløte, og la det småkoke i 25 minutter.", "Server med ris."])]
        var seed = ReceiptArt.Lcg(state: 42); _ = seed.next()
        for n in stride(from: 75, through: 1, by: -1) where n % 9 != 0 { let k = Day.add(today, -n); d.put(d.newMeal(Fmt.calendar.component(.weekday, from: Day.date(k)) == 6 ? Cookbook.dish("taco")! : d.suggestMeal(for: k) { seed.next() }, day: k)) }
        var first = d.newMeal(Cookbook.dish("carbonara")!, day: today); first.swaps = ["Spaghetti": "Penne"]; first.extras = ["Purreløk"]; d.put(first)
        d.shop(d.pantry(for: [first]).filter { !$0.basic && $0.name != "Egg" }, for: [first])
        for (n, id) in ["tomatsuppe", "taco", "d:", "fiskegrateng"].enumerated() where !id.hasPrefix("d") { d.put(d.newMeal(Cookbook.dish(id)!, day: Day.add(today, n + 1))) }
        d.put(Meal(day: Day.add(today, 3), title: "Restefest", manual: true))
        return d
    }
}
#endif
