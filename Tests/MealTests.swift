import XCTest
#if canImport(FullKontroll)
@testable import FullKontroll
#endif

final class MealTests: XCTestCase {
    private func start() -> AppData { var d = AppData(); let p = Project(name: "Dagligdags"); d.projects = [p]; d.everydayProjectID = p.id; return d }

    func testCookbookIsComplete() {
        let all = Cookbook.dishes
        XCTAssertGreaterThanOrEqual(all.count, 60); XCTAssertEqual(Set(all.map(\.id)).count, all.count); XCTAssertEqual(Set(all.map(\.name)).count, all.count)
        var bad: [String] = []
        for d in all {
            if !Cookbook.types.contains(d.type) { bad.append("\(d.name): type \(d.type)") }
            if d.variants.isEmpty { bad.append("\(d.name): tom") }
            for v in d.variants {
                let at = "\(d.name) (\(v.name))", words = TextTools.normalize(v.steps.joined(separator: " "))
                if !["Hjemmelaget", "Med ferdigprodukt"].contains(v.name) { bad.append(at) }
                if v.steps.count < 2 || v.minutes < 5 { bad.append(at + ": steg eller tid") }
                if !v.items.contains(where: { $0.kind == .needed }) { bad.append(at + ": ingen varer") }
                if Set(v.items.map(\.name)).count != v.items.count { bad.append(at + ": samme vare to ganger") }
                for i in v.items {
                    if i.kind != .basic && i.amount == nil { bad.append("\(at): \(i.name) uten mengde") }
                    if (i.swaps ?? []).contains(i.name) { bad.append("\(at): \(i.name) byttes med seg selv") }
                    // Alt du må kjøpe, må også brukes i fremgangsmåten.
                    let stem = TextTools.normalize(i.name).split(separator: " ").map(String.init)
                    if i.kind == .needed, !stem.contains(where: { w in words.contains(w.prefix(4)) || ["buljong", "suppe", "gryte", "kål", "løk", "ris", "nudler", "tomat", "pizza", "salat", "nuggets", "koteletter", "ost"].contains { w.hasSuffix($0) && words.contains($0.prefix(4)) } }),
                       !(Groceries.section(i.name).name == "Frukt og grønt" && words.contains("grønnsak")), !(i.name.contains("masala") && words.contains("krydder")), !(i.name.hasSuffix("blanding") && words.contains("grønnsak")) { bad.append("\(at): \(i.name) brukes ikke i stegene") }
                }
            }
        }
        XCTAssertTrue(bad.isEmpty, "\n" + bad.joined(separator: "\n"))
        XCTAssertGreaterThan(all.filter { $0.variants.count == 2 }.count, 35)
    }

    func testEveryIngredientHasAPlaceInTheShop() {
        let names = Set(Cookbook.dishes.flatMap(\.variants).flatMap(\.items).flatMap { [$0.name] + ($0.swaps ?? []) })
        let lost = names.filter { Groceries.section($0).name == "Annet" }.sorted()
        XCTAssertTrue(lost.isEmpty, lost.joined(separator: ", "))
        XCTAssertEqual(Set(Groceries.all.map(TextTools.normalize)).count, Groceries.all.count); XCTAssertGreaterThan(Groceries.all.count, 300)
        print("GJETTET " + names.filter { n in !Groceries.all.contains(n) }.sorted().map { $0 + ": " + Groceries.section($0).name }.joined(separator: "; "))
        XCTAssertEqual(Groceries.suggestions("melk").first, "Melk"); XCTAssertEqual(Groceries.section("TINE RØMME 35% 300G").name, "Meieri, ost og egg")
    }

    func testChoicesAndShoppingList() {
        var d = start(); d.settings.mealPortions = 2
        var m = d.newMeal(Cookbook.dish("carbonara")!, day: 20270104); m.swaps = ["Spaghetti": "Penne"]; m.extras = ["Purreløk"]; d.put(m)
        let t = d.newMeal(Cookbook.dish("tomatsuppe")!, day: 20270105); d.put(t)
        let i = d.ingredients(m)
        XCTAssertTrue(i.contains { $0.name == "Penne" && $0.amount == Measure(q: 200, u: "g") }); XCTAssertFalse(i.contains { $0.name == "Spaghetti" || $0.name == "Persille" }); XCTAssertTrue(i.contains { $0.name == "Purreløk" })
        let rows = d.pantry(for: [m, t])
        XCTAssertEqual(rows.first { $0.name == "Egg" }?.text, "4\u{00A0}stk"); XCTAssertEqual(rows.first { $0.name == "Purreløk" }?.text, "1\u{00A0}stk"); XCTAssertTrue(rows.first { $0.name == "Salt" }!.basic)
        // Har egg fra før, og løk sto på listen allerede.
        d.shopping = [ShoppingItem(name: "løk")]
        d.shop(rows.filter { !$0.basic && $0.name != "Egg" }, for: [m, t])
        XCTAssertFalse(d.shopping.contains { $0.name == "Egg" || $0.name == "Salt" }); XCTAssertEqual(d.shopping.filter { TextTools.normalize($0.name) == "løk" }.count, 1)
        XCTAssertTrue(d.mealList.allSatisfy { $0.shopped == true })
        // Bytter tilbake til spagetti: varene må velges på nytt, og resten av listen er urørt.
        m = d.mealList[0]; m.swaps = nil; XCTAssertTrue(d.put(m)); XCTAssertNil(d.mealList[0].shopped); XCTAssertFalse(d.shopping.contains { $0.name == "Penne" }); XCTAssertTrue(d.shopping.contains { $0.name == "Hakkede tomater" })
        m = d.mealList[1]; m.note = "Hei"; XCTAssertFalse(d.put(m))
        d.remove(meal: t.id); XCTAssertEqual(d.shopping.map(\.name), ["løk"]); XCTAssertNil(d.shopping[0].parts)
    }

    func testOwnMealsGiveNoProducts() {
        var d = start(); d.put(Meal(day: 20270104, title: "Hos mormor")); XCTAssertTrue(d.needsOwnItems(d.mealList[0])); XCTAssertTrue(d.pantry(for: d.mealList).isEmpty)
        var t = d.newMeal(Cookbook.dish("taco")!, day: 20270108); t.manual = true; d.put(t); XCTAssertTrue(d.needsOwnItems(t))
        t.items = [Ingredient(name: "Kyllingdeig", amount: Measure(q: 1, u: "pk"))]; d.put(t); XCTAssertEqual(d.pantry(for: [t]).map(\.name), ["Kyllingdeig"])
        d.recipeList = [OwnRecipe(name: "Mammas gryte", portions: 2, items: [Ingredient(name: "Poteter", amount: Measure(q: 400, u: "g"))])]
        let o = d.newMeal(d.ownDishes[0], day: 20270109); XCTAssertEqual(d.ingredients(o).first?.amount?.q, 800)
        d.put(o); d.delete(recipe: d.recipeList[0].id); XCTAssertEqual(d.ingredients(d.mealList.last!).first?.amount?.q, 800); XCTAssertTrue(d.recipeList.isEmpty)
    }

    func testAmounts() {
        func s(_ l: [(Double, String)], _ n: String = "x") -> String { Cookbook.text(l.map { Measure(q: $0.0, u: $0.1) }, of: n, shop: true).replacingOccurrences(of: "\u{00A0}", with: " ") }
        XCTAssertEqual(s([(400, "g"), (700, "g")]), "1,1 kg"); XCTAssertEqual(s([(7, "dl"), (8, "dl")]), "1,5 liter"); XCTAssertEqual(s([(2, "ss"), (1, "ts")]), "2¼ ss"); XCTAssertEqual(s([(50, "g"), (2, "ss")], "Smør"), "80 g")
        XCTAssertEqual(s([(0.5, "stk"), (1, "stk")]), "2 stk"); XCTAssertEqual(s([(1, "pose"), (1, "pose")]), "2 poser"); XCTAssertEqual(Cookbook.text(Measure(q: 0.5, u: "stk")), "½\u{00A0}stk"); XCTAssertEqual(s([(1, "glass"), (2, "ss")]), "1 glass + 2 ss")
    }

    func testTypedItems() {
        func t(_ s: String) -> String { Cookbook.item(s).map { "\($0.name)|\($0.amount.map { "\(Fmt.number($0.q)) \($0.u)" } ?? "")" } ?? "-" }
        XCTAssertEqual(["400 g kjøttdeig", "2 løk", "melk", "1,5 dl fløte", "ris 2 poser", "500g ris", " ", "12", "3 glutenfrie brød", "Gulrot 1 kg"].map(t), ["Kjøttdeig|400 g", "Løk|2 stk", "Melk|", "Fløte|1,5 dl", "Ris|2 pose", "Ris|500 g", "-", "-", "Glutenfrie brød|3 stk", "Gulrot|1 kg"])
    }

    func testTypedShopping() {
        var d = start(); for s in ["melk", "3 Melk", "400 g ris", "melk"] { d.addTyped(s) }
        XCTAssertEqual(d.shopping.map(\.name), ["Melk", "Ris 400\u{00A0}g"]); XCTAssertEqual(d.shopping[0].quantity, 3)
        let m = d.newMeal(Cookbook.dish("carbonara")!, day: 20270104); d.put(m); d.shop(d.pantry(for: [m]), for: [m])
        // En vare du også ba om selv, skal stå igjen når middagen fjernes.
        d.addToList("Bacon"); d.remove(meal: m.id); XCTAssertEqual(d.shopping.map(\.name), ["Melk", "Ris 400\u{00A0}g", "Bacon"])
    }

    func testDaysAndStatistics() {
        XCTAssertEqual(Day.week(of: 20270102), [20261228, 20261229, 20261230, 20261231, 20270101, 20270102, 20270103]); XCTAssertEqual(Day.add(20270228, 1), 20270301); XCTAssertEqual(Day.name(20270102), "lørdag"); XCTAssertEqual(Day.weekNumber(20270104), 1)
        var d = start()
        for k in [20261204, 20270108, 20270115, 20270205, 20270212] { d.put(d.newMeal(Cookbook.dish("taco")!, day: k)) }
        d.put(Meal(day: 20270109, title: "Pizza på by'n")); d.put(Meal(day: 20270116, title: "pizza på by'n"))
        let y = d.mealCounts(from: 20270101, to: 20271231, today: 20270206)
        XCTAssertEqual(y.map(\.count), [3, 2]); XCTAssertEqual(y[0].title, "Taco"); XCTAssertEqual(y[0].last, 20270205)
        XCTAssertEqual(d.mealMonths("taco", year: 2027, today: 20270228).prefix(3), [2, 2, 0]); XCTAssertEqual(d.lastHad("taco", before: 20270205), 20270115)
    }

    func testSuggestionsVary() {
        for seed in 0..<30 {
            var rng = Samples.Random(state: UInt64(seed * 7919 + 11)); for _ in 0..<4 { _ = rng.next() }
            var d = start()
            for k in Day.week(of: 20270105) + Day.week(of: 20270112) { let s = d.suggestMeal(for: k) { rng.next() }; d.put(d.newMeal(s, day: k)) }
            for w in [20270105, 20270112] { let keys = Day.week(of: w).flatMap { d.meals(on: $0) }.map(\.key); XCTAssertEqual(Set(keys).count, 7); XCTAssertFalse(keys.contains("pinnekjott") || keys.contains("farikal")) }
        }
    }

    func testPriceFromEarlierPurchase() {
        var d = start(); var r = Receipt(projectID: d.everydayProjectID!, store: "KIWI", storeType: .dagligvare, date: Date(), total: 5_990)
        r.lines = [ReceiptLine(raw: "", name: "Kjøttdeig 14% 400 g", total: 5_990)]; d.link(&r); d.receipts.append(r)
        var b = d.newMeal(Cookbook.dish("bolognese")!, day: 20270104); b.portions = 8; d.put(b); d.shop(d.pantry(for: [b]), for: [b])
        let i = d.shopping.first { $0.name == "Kjøttdeig" }!; XCTAssertEqual(i.productID, d.products[0].id); XCTAssertEqual(d.packs(i), 2)
        // Eldre data uten middager skal fortsatt kunne leses.
        var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(d)) as! [String: Any]; old["meals"] = nil; old["recipes"] = nil
        XCTAssertNoThrow(try JSONDecoder().decode(AppData.self, from: JSONSerialization.data(withJSONObject: old)))
    }
}
