import Foundation

// MARK: - Oppskrifter

/// Mengde og enhet: 400 g, 2 stk, 1 pose.
struct Measure: Codable, Hashable {
    var q: Double
    var u: String
}

struct Ingredient: Codable, Hashable, Identifiable {
    /// needed må være med. extra er tilbehør du kan velge. basic er noe de fleste har hjemme.
    enum Kind: String, Codable { case needed, extra, basic }
    var id = UUID()
    var name: String
    var amount: Measure? = nil
    var kind: Kind = .needed
    /// Varer som gjør samme nytten, så det fortsatt blir den samme retten.
    var swaps: [String]? = nil
}

struct RecipeVariant: Hashable {
    var name: String
    var minutes: Int
    var items: [Ingredient]
    var steps: [String]
}

/// En rett, enten fra kokeboken i appen eller laget av brukeren.
struct Dish: Identifiable, Hashable {
    var id: String
    var name: String
    var emoji: String
    var type: String
    var variants: [RecipeVariant]
    var portions = 4
    var isOwn = false
    var minutes: Int { variants.map(\.minutes).filter { $0 > 0 }.min() ?? 0 }
}

/// Oppskrift brukeren har skrevet selv.
struct OwnRecipe: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var emoji = "🍽️"
    var type = "Mine retter"
    var minutes = 0
    var portions = 4
    var items: [Ingredient] = []
    var steps: [String] = []
    var by: String? = nil
}

/// Middagen en bestemt dag, med valgene som er gjort.
struct Meal: Codable, Identifiable, Hashable {
    var id = UUID()
    /// 20270105. Et tall og ikke et tidspunkt, så dagen aldri flytter seg med tidssonen.
    var day: Int
    var title: String
    var emoji = "🍽️"
    var dish: String? = nil
    var variant: Int? = nil
    var portions = 4
    /// Byttede varer: «Spaghetti» til «Penne».
    var swaps: [String: String]? = nil
    /// Tilbehør som er valgt.
    var extras: [String]? = nil
    /// Varer i oppskriften du ikke vil ha med.
    var skipped: [String]? = nil
    /// Brukeren velger varene selv. Da kommer ingen varer fra oppskriften.
    var manual: Bool? = nil
    /// Varer brukeren har lagt til selv. Gjelder uansett hvor mange som spiser.
    var items: [Ingredient]? = nil
    var shopped: Bool? = nil
    var note: String? = nil
    var by: String? = nil

    var key: String { dish ?? "navn-" + TextTools.normalize(title) }
}

/// Hvor mye en middag trenger av en vare på handlelisten.
struct NeedPart: Codable, Hashable, Identifiable {
    var id = UUID()
    var meal: UUID
    var title: String
    var amount: Measure? = nil
}

enum Cookbook {
    static let types = ["Pasta", "Kjøtt", "Kylling", "Fisk", "Taco og pizza", "Gryter", "Supper", "Vegetar", "Salat og lett", "Pannekaker og grøt", "Norsk tradisjon"]
    static let dishes: [Dish] = parse(RecipeText.all)
    private static let byID = Dictionary(uniqueKeysWithValues: dishes.map { ($0.id, $0) })
    static func dish(_ id: String) -> Dish? { byID[id] }

    static func parse(_ text: String) -> [Dish] {
        var out: [Dish] = []
        for raw in text.split(separator: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let mark = line.first else { continue }
            let p = line.dropFirst().split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            if mark == "@", p.count == 4 { out.append(Dish(id: p[0], name: p[1], emoji: p[2], type: p[3], variants: [])); continue }
            guard let d = out.indices.last else { continue }
            if mark == "#" { out[d].variants.append(RecipeVariant(name: p[0], minutes: p.count > 1 ? Int(p[1]) ?? 0 : 0, items: [], steps: [])); continue }
            guard let v = out[d].variants.indices.last else { continue }
            switch mark {
            case ">": out[d].variants[v].steps.append(line.dropFirst().trimmingCharacters(in: .whitespaces))
            case "-", "+", "*":
                let swaps = p.count > 2 ? p[2].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } : []
                let kind: Ingredient.Kind = mark == "-" ? .needed : mark == "+" ? .extra : .basic
                out[d].variants[v].items.append(Ingredient(id: Household.stableID("\(out[d].id)-\(v)-\(p[0])"), name: p[0], amount: p.count > 1 ? measure(p[1]) : nil, kind: kind, swaps: swaps.isEmpty ? nil : swaps))
            default: break
            }
        }
        return out
    }

    static func measure(_ s: String) -> Measure? {
        let p = s.split(separator: " ", maxSplits: 1).map(String.init)
        guard p.count == 2, let q = Fmt.parseNumber(p[0]), q > 0 else { return nil }
        return Measure(q: q, u: p[1])
    }

    /// «400 g kjøttdeig», «2 løk» eller bare «melk».
    static func item(_ text: String) -> Ingredient? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let units = "kg|g|gram|liter|l|dl|ml|ss|ts|stk|pk|pakker|pakke|poser|pose|bokser|boks|glass|flasker|flaske|beger|bunt|potte|skiver"
        let same = ["gram": "g", "l": "liter", "pakker": "pk", "pakke": "pk", "poser": "pose", "bokser": "boks", "flasker": "flaske", "skiver": "skive"]
        var name = t, amount: Measure?
        if let m = Rx.first(#"^(\d+(?:[.,]\d+)?)\s*(?:("# + units + #")\b\.?)?\s+(.+)$"#, in: t), let q = Fmt.parseNumber(m[1]), q > 0 {
            let u = m[2].lowercased(); amount = Measure(q: q, u: u.isEmpty ? "stk" : same[u] ?? u); name = m[3]
        } else if let m = Rx.first(#"^(.+?)\s+(\d+(?:[.,]\d+)?)\s*("# + units + #")\.?$"#, in: t), let q = Fmt.parseNumber(m[2]), q > 0 {
            let u = m[3].lowercased(); amount = Measure(q: q, u: same[u] ?? u); name = m[1]
        }
        name = name.trimmingCharacters(in: .whitespaces)
        return name.contains(where: \.isLetter) ? Ingredient(name: name.capitalizedFirst, amount: amount) : nil
    }

    // MARK: Mengder

    private static let volume: [String: Double] = ["ml": 1, "ts": 5, "ss": 15, "dl": 100, "l": 1000, "liter": 1000]
    private static let weight: [String: Double] = ["g": 1, "kg": 1000]
    /// Gram per dl for tørre varer og smør, så «50 g» og «2 ss» blir ett tall.
    private static let density: [String: Double] = ["smør": 95, "hvetemel": 60, "sukker": 85, "havregryn": 35, "potetmel": 75, "parmesan": 40]

    /// Legger sammen mengder i samme slags enhet.
    static func sum(_ list: [Measure], of name: String) -> [Measure] {
        var grams = 0.0, ml = 0.0, spoons = true, other: [(String, Double)] = []
        let d = density[TextTools.normalize(name)]
        for m in list {
            let u = m.u.lowercased()
            if let k = weight[u] { grams += m.q * k }
            else if let k = volume[u] { if let d { grams += m.q * k / 100 * d } else { ml += m.q * k; if u != "ss" && u != "ts" { spoons = false } } }
            else if let i = other.firstIndex(where: { $0.0 == u }) { other[i].1 += m.q } else { other.append((u, m.q)) }
        }
        var out = other.map { Measure(q: $0.1, u: $0.0) }
        if grams > 0 { out.append(Measure(q: grams, u: "g")) }
        if ml > 0 { out.append(spoons ? Measure(q: ml < 15 ? ml / 5 : ml / 15, u: ml < 15 ? "ts" : "ss") : Measure(q: ml / 100, u: "dl")) }
        return out
    }

    private static func fraction(_ q: Double) -> String {
        let whole = q.rounded(.down), rest = q - whole
        let f = [(0.25, "¼"), (0.5, "½"), (0.75, "¾")].first { abs($0.0 - rest) < 0.07 }?.1
        if let f { return whole > 0 ? Fmt.number(whole) + f : f }
        return Fmt.number(q, decimals: 1)
    }

    /// «400 g», «½ stk», «1,5 kg». I butikken rundes stykker opp til hele.
    static func text(_ m: Measure, shop: Bool = false) -> String {
        switch m.u {
        case "g":
            if m.q >= 1000 { return Fmt.number(m.q / 1000, decimals: 1) + "\u{00A0}kg" }
            let step = m.q >= 50 ? 10.0 : m.q >= 10 ? 5 : 1
            return Fmt.number(max(1, (m.q / step).rounded(shop ? .up : .toNearestOrAwayFromZero) * step)) + "\u{00A0}g"
        case "dl":
            if m.q >= 10 { return Fmt.number(m.q / 10, decimals: 1) + "\u{00A0}liter" }
            return fraction((m.q * 4).rounded() / 4 == 0 ? 0.25 : (m.q * 4).rounded() / 4) + "\u{00A0}dl"
        case "ss", "ts": return fraction(max(0.25, (m.q * 4).rounded() / 4)) + "\u{00A0}" + m.u
        default:
            let q = shop ? (m.q - 0.01).rounded(.up) : max(0.25, (m.q * 4).rounded() / 4)
            return fraction(max(shop ? 1 : 0.25, q)) + "\u{00A0}" + unit(m.u, q)
        }
    }

    private static func unit(_ u: String, _ q: Double) -> String {
        guard q > 1 else { return u }
        return ["pose": "poser", "boks": "bokser", "terning": "terninger", "flaske": "flasker", "skive": "skiver", "potte": "potter", "bunt": "bunter", "bit": "biter", "beger": "beger"][u] ?? u
    }

    static func text(_ list: [Measure], of name: String, shop: Bool = false) -> String {
        sum(list, of: name).map { text($0, shop: shop) }.joined(separator: " + ")
    }
}

// MARK: - Dager

enum Day {
    static func key(_ d: Date) -> Int { let c = Fmt.calendar.dateComponents([.year, .month, .day], from: d); return c.year! * 10_000 + c.month! * 100 + c.day! }
    static func date(_ k: Int) -> Date { Fmt.calendar.date(from: DateComponents(year: k / 10_000, month: k / 100 % 100, day: k % 100, hour: 12)) ?? Date() }
    static func add(_ k: Int, _ n: Int) -> Int { key(Fmt.calendar.date(byAdding: .day, value: n, to: date(k))!) }
    /// Mandag til søndag i uken som inneholder dagen.
    static func week(of k: Int) -> [Int] { let w = (Fmt.calendar.component(.weekday, from: date(k)) + 5) % 7; return (0..<7).map { add(k, $0 - w) } }
    static func weekNumber(_ k: Int) -> Int { Fmt.calendar.component(.weekOfYear, from: date(k)) }
    static let names = ["søndag", "mandag", "tirsdag", "onsdag", "torsdag", "fredag", "lørdag"]
    static func name(_ k: Int) -> String { names[Fmt.calendar.component(.weekday, from: date(k)) - 1] }
    /// «i dag», «i morgen» eller «fredag 8. jan».
    static func title(_ k: Int, today: Int) -> String {
        if k == today { return "i dag" }; if k == add(today, 1) { return "i morgen" }; if k == add(today, -1) { return "i går" }
        return name(k) + " " + Fmt.dayMonth(date(k))
    }
}

// MARK: - Middager i dataene

struct MealCount: Identifiable, Hashable { var id: String; var title: String; var emoji: String; var count: Int; var last: Int }

/// En vare til middagene, før du har krysset av hva du har.
struct PantryRow: Identifiable, Hashable {
    var id: String { TextTools.normalize(name) }
    var name: String
    var parts: [NeedPart]
    var basic: Bool
    var text: String { Cookbook.text(parts.compactMap(\.amount), of: name, shop: true) }
}

extension AppData {
    var mealList: [Meal] { get { meals ?? [] } set { meals = newValue.isEmpty ? nil : newValue } }
    var recipeList: [OwnRecipe] { get { recipes ?? [] } set { recipes = newValue.isEmpty ? nil : newValue } }

    func meals(on day: Int) -> [Meal] { mealList.filter { $0.day == day }.sorted { $0.id.uuidString < $1.id.uuidString } }

    var ownDishes: [Dish] {
        recipeList.map { Dish(id: $0.id.uuidString, name: $0.name, emoji: $0.emoji, type: "Mine retter", variants: [RecipeVariant(name: "Min oppskrift", minutes: $0.minutes, items: $0.items, steps: $0.steps)], portions: $0.portions, isOwn: true) }.sorted { $0.name < $1.name }
    }
    func dish(_ id: String?) -> Dish? { id.flatMap { i in Cookbook.dish(i) ?? ownDishes.first { $0.id == i } } }

    func variant(of m: Meal) -> RecipeVariant? { dish(m.dish).flatMap { d in d.variants.indices.contains(m.variant ?? 0) ? d.variants[m.variant ?? 0] : d.variants.first } }

    /// Varene middagen trenger, med valgene og antall personer regnet inn.
    func ingredients(_ m: Meal) -> [Ingredient] {
        var out: [Ingredient] = []
        if m.manual != true, let d = dish(m.dish), let v = variant(of: m) {
            let k = Double(max(1, m.portions)) / Double(max(1, d.portions))
            for var i in v.items where !(m.skipped ?? []).contains(i.name) && (i.kind != .extra || (m.extras ?? []).contains(i.name)) {
                i.amount?.q *= k
                if let s = m.swaps?[i.name] { i.name = s }
                out.append(i)
            }
        }
        return out + (m.items ?? [])
    }

    /// Middager uten varer fra en oppskrift. Der må brukeren legge til varene selv.
    func needsOwnItems(_ m: Meal) -> Bool { ingredients(m).isEmpty }

    /// Alle varene til middagene, samme vare slått sammen.
    func pantry(for meals: [Meal]) -> [PantryRow] {
        var rows: [PantryRow] = []
        for m in meals.sorted(by: { $0.day < $1.day }) {
            for i in ingredients(m) where i.name.contains(where: \.isLetter) {
                let part = NeedPart(meal: m.id, title: m.title, amount: i.amount)
                if let r = rows.firstIndex(where: { $0.id == TextTools.normalize(i.name) }) { rows[r].parts.append(part); if i.kind != .basic { rows[r].basic = false } }
                else { rows.append(PantryRow(name: i.name, parts: [part], basic: i.kind == .basic)) }
            }
        }
        return rows.sorted { (Groceries.order($0.name), $0.name) < (Groceries.order($1.name), $1.name) }
    }

    /// Legger varene du mangler i handlelisten, og merker middagene som handlet for.
    mutating func shop(_ rows: [PantryRow], for meals: [Meal]) {
        let ids = Set(meals.map(\.id))
        for id in ids { unshop(id) }
        for r in rows {
            if let i = shopping.firstIndex(where: { !$0.done && TextTools.normalize($0.name) == r.id }) { shopping[i].parts = (shopping[i].parts ?? []) + r.parts }
            else { var s = ShoppingItem(name: r.name, productID: boughtProduct(r.name)); s.parts = r.parts; s.fromMeals = true; shopping.append(s) }
        }
        for i in mealList.indices where ids.contains(mealList[i].id) { mealList[i].shopped = true }
    }

    /// Tar varene til en middag ut av handlelisten igjen. Det som er krysset av eller lagt til for hånd, blir stående.
    mutating func unshop(_ meal: UUID) {
        for i in shopping.indices where !shopping[i].done { if let p = shopping[i].parts, p.contains(where: { $0.meal == meal }) { let left = p.filter { $0.meal != meal }; shopping[i].parts = left.isEmpty ? nil : left } }
        shopping.removeAll { !$0.done && $0.fromMeals == true && $0.parts == nil }
        if let i = mealList.firstIndex(where: { $0.id == meal }) { mealList[i].shopped = nil }
    }

    /// Lagrer en middag. Er varene endret etter at de ble lagt i handlelisten, må de legges til på nytt. Returnerer om det skjedde.
    @discardableResult
    mutating func put(_ m: Meal) -> Bool {
        guard let i = mealList.firstIndex(where: { $0.id == m.id }) else { mealList.append(m); return false }
        func bare(_ x: Meal) -> [String] { ingredients(x).map { "\($0.name)|\($0.amount.map { "\($0.q)\($0.u)" } ?? "")" } }
        let changed = mealList[i].shopped == true && bare(mealList[i]) != bare(m)
        mealList[i] = m
        if changed { unshop(m.id) }
        return changed
    }

    /// Sletter en egen oppskrift. Middager som bruker den, beholder varene sine.
    mutating func delete(recipe id: UUID) {
        for i in mealList.indices where mealList[i].dish == id.uuidString { let kept = ingredients(mealList[i]); mealList[i].items = kept; mealList[i].manual = true }
        recipeList.removeAll { $0.id == id }
    }

    mutating func remove(meal id: UUID) { unshop(id); mealList.removeAll { $0.id == id } }

    /// Varen slik du har kjøpt den før, for å kunne vise pris. Alle ordene må stemme, og den må være samme slags vare.
    func boughtProduct(_ name: String) -> UUID? {
        guard let g = Catalog.classify(name, store: .dagligvare) else { return nil }
        let words = TextTools.normalize(name).split(separator: " ").map(String.init)
        let fits = products.filter { $0.group == g && { n in words.allSatisfy { w in n.contains { $0 == w || ($0.hasPrefix(w) && $0.count <= w.count + 2) } } }(TextTools.normalize($0.name).split(separator: " ").map(String.init)) }
        guard fits.count > 1 else { return fits.first?.id }
        let last = receipts.sorted { $0.date > $1.date }.flatMap(\.lines).compactMap(\.productID).first { id in fits.contains { $0.id == id } }
        return last ?? fits.first?.id
    }

    /// Hvor mange pakker du trenger, når størrelsen på pakken er kjent.
    func packs(_ i: ShoppingItem) -> Double {
        guard let p = product(i.productID), let parts = i.parts, !parts.isEmpty else { return i.quantity }
        let need = Cookbook.sum(parts.compactMap(\.amount), of: i.name), size = Matcher.signature(p.name).sizes
        var n = i.quantity
        for m in need {
            if m.u == "g", let s = size["g"]?.max(), s > 0 { n = max(n, (m.q / Double(s) - 0.05).rounded(.up)) }
            if m.u == "dl", let s = size["ml"]?.max(), s > 0 { n = max(n, (m.q * 100 / Double(s) - 0.05).rounded(.up)) }
            if m.u == "stk", let s = size["stk"]?.max(), s > 0 { n = max(n, (m.q / Double(s) - 0.05).rounded(.up)) }
        }
        return min(n, 50)
    }

    // MARK: Handleliste

    /// Står varen på listen fra før, økes antallet når du ber om flere. Ellers skjer ingenting.
    mutating func addToList(_ name: String, product: UUID? = nil, quantity: Double = 1, amount: Measure? = nil) {
        let n = TextTools.normalize(name)
        guard !n.isEmpty else { return }
        if let i = shopping.firstIndex(where: { !$0.done && TextTools.normalize($0.name) == n }) {
            if quantity > 1 { shopping[i].quantity = max(shopping[i].quantity, quantity) }
            shopping[i].fromMeals = nil; return
        }
        shopping.append(ShoppingItem(name: name, quantity: quantity, productID: product ?? boughtProduct(name)))
    }

    /// «2 melk», «400 g kjøttdeig» eller «melk».
    mutating func addTyped(_ text: String) {
        guard let i = Cookbook.item(text) else { return }
        if let a = i.amount, !["stk", "pk"].contains(a.u) { addToList("\(i.name) \(Cookbook.text(a))", product: boughtProduct(i.name)) }
        else { addToList(i.name, quantity: i.amount?.q ?? 1) }
    }

    mutating func clearShopping() {
        shopping = []
        for i in mealList.indices { mealList[i].shopped = nil }
    }

    /// Dagligvarene du kjøper oftest.
    func oftenBought(limit: Int = 16) -> [String] {
        var n: [UUID: Int] = [:]
        for r in receipts { for p in Set(r.lines.compactMap(\.productID)) { n[p, default: 0] += 1 } }
        return products.filter { (n[$0.id] ?? 0) > 1 && Groceries.section($0.name).name != "Annet" }.sorted { (n[$0.id]!, $1.name) > (n[$1.id]!, $0.name) }.prefix(limit).map(\.name)
    }

    // MARK: Statistikk

    /// Hvor ofte hver rett er spist. Middager fram i tid telles ikke.
    func mealCounts(from: Int, to: Int, today: Int) -> [MealCount] {
        var d: [String: MealCount] = [:]
        for m in mealList.sorted(by: { $0.day < $1.day }) where m.day >= from && m.day <= min(to, today) {
            var c = d[m.key] ?? MealCount(id: m.key, title: m.title, emoji: m.emoji, count: 0, last: m.day)
            c.count += 1; c.last = m.day; c.title = m.title; c.emoji = m.emoji; d[m.key] = c
        }
        return d.values.sorted { ($1.count, $0.title) < ($0.count, $1.title) }
    }

    /// Antall ganger per måned i et år.
    func mealMonths(_ key: String, year: Int, today: Int) -> [Int] {
        var out = Array(repeating: 0, count: 12)
        for m in mealList where m.key == key && m.day / 10_000 == year && m.day <= today { out[m.day / 100 % 100 - 1] += 1 }
        return out
    }

    func lastHad(_ key: String, before day: Int) -> Int? { mealList.filter { $0.key == key && $0.day < day }.map(\.day).max() }

    // MARK: Forslag

    /// Foreslår en rett som passer dagen, og som det er en stund siden sist.
    func suggestMeal(for day: Int, random: () -> Double = { .random(in: 0..<1) }) -> Dish {
        let weekday = Fmt.calendar.component(.weekday, from: Day.date(day)), month = day / 100 % 100
        let near = mealList.filter { abs(Fmt.calendar.dateComponents([.day], from: Day.date($0.day), to: Day.date(day)).day ?? 99) <= 2 }.compactMap { dish($0.dish)?.type }
        let week = Set(mealList.filter { Day.week(of: day).contains($0.day) }.map(\.key)), fishDone = Day.week(of: day).contains { d in meals(on: d).contains { dish($0.dish)?.type == "Fisk" } }
        func weight(_ d: Dish) -> Double {
            if week.contains(d.id) { return 0 }
            if ["ribbe", "pinnekjott"].contains(d.id) && month != 12 { return 0 }
            if d.id == "farikal" && !(9...11).contains(month) { return 0 }
            let weekend = weekday == 1 || weekday == 7
            if !weekend && d.minutes > 60 { return 0 }
            var w = 1.0
            if near.contains(d.type) { w *= 0.15 }
            if d.type == "Pannekaker og grøt" { w *= weekday == 7 ? 1 : 0.3 }
            if weekday == 6 { w *= d.type == "Taco og pizza" ? 6 : 0.7 } else if d.type == "Taco og pizza" { w *= 0.3 }
            if d.type == "Fisk" && !fishDone && !weekend && weekday != 6 { w *= 2 }
            if (settings.favoriteMeals ?? []).contains(d.id) { w *= 4 }
            if d.isOwn { w *= 2 }
            if let l = lastHad(d.id, before: day) { let n = Fmt.calendar.dateComponents([.day], from: Day.date(l), to: Day.date(day)).day ?? 99; w *= n < 8 ? 0.02 : n < 15 ? 0.25 : n < 60 ? 1.5 : 1.2 }
            return w
        }
        let all = (Cookbook.dishes + ownDishes).map { ($0, weight($0)) }, total = all.reduce(0) { $0 + $1.1 }
        var at = random() * total
        for (d, w) in all where w > 0 { at -= w; if at <= 0 { return d } }
        return all.last { $0.1 > 0 }?.0 ?? Cookbook.dishes[0]
    }

    func newMeal(_ d: Dish, day: Int) -> Meal { Meal(day: day, title: d.name, emoji: d.emoji, dish: d.id, portions: settings.mealPortions ?? 4, by: settings.myName) }
}
