import XCTest
#if canImport(FullKontroll)
@testable import FullKontroll
#endif

/// Prøver husstanden uten iCloud: en liksom-server med versjoner, og telefoner som er av og på nett.
final class HouseholdTests: XCTestCase {
    final class Server { var records: [String: (data: Data?, version: Int, by: Int)] = [:]; var clock = 0 }

    final class Phone {
        let id: Int, server: Server
        var data: AppData, base: Household.Records = [:], versions: [String: Int] = [:], seen = 0
        init(_ id: Int, _ s: Server, _ d: AppData) { self.id = id; server = s; data = d }
        func fetch() {
            var remote: [String: Data?] = [:]
            for (k, r) in server.records where r.version > seen { remote[k] = .some(r.data); versions[k] = r.version }
            seen = server.clock
            XCTAssertTrue(Household.receive(remote, into: &data, base: &base).isEmpty)
        }
        func push(limit: Int = .max) {
            for (k, v) in Household.changes(Household.split(data), since: base).sorted(by: { $0.key < $1.key }).prefix(limit) {
                let now = server.records[k]
                if let now, now.version != versions[k] ?? 0 {
                    // Serveren har en nyere utgave: flett først, prøv igjen i neste runde.
                    Household.receive([k: now.data], into: &data, base: &base); versions[k] = now.version
                    continue
                }
                server.clock += 1
                server.records[k] = (v, server.clock, id); versions[k] = server.clock; base[k] = v
            }
        }
        func sync() { fetch(); push() }
    }

    private func start() -> AppData {
        var d = AppData(); let p = Project(name: "Dagligdags"); d.projects = [p]; d.everydayProjectID = p.id; return d
    }
    private func receipt(_ d: inout AppData, _ store: String, _ items: [(String, Ore)], project: UUID? = nil, day: Int = 0) -> UUID {
        var r = Receipt(projectID: project ?? d.everydayProjectID!, store: store, date: Date(timeIntervalSince1970: 1_780_000_000 + Double(day) * 86400), total: items.reduce(0) { $0 + $1.1 })
        r.lines = items.map { ReceiptLine(raw: $0.0, name: $0.0, total: $0.1) }
        d.link(&r); d.receipts.append(r); return r.id
    }
    private func settle(_ phones: [Phone], rounds: Int = 12) { for _ in 0..<rounds { phones.forEach { $0.sync() } } }
    private func same(_ a: Phone, _ b: Phone, file: StaticString = #filePath, line: UInt = #line) {
        let x = Household.split(a.data), y = Household.split(b.data)
        XCTAssertEqual(Set(x.keys), Set(y.keys), file: file, line: line)
        for k in x.keys where x[k] != y[k] { XCTFail("\(k): \(String(decoding: x[k]!, as: UTF8.self)) / \(y[k].map { String(decoding: $0, as: UTF8.self) } ?? "-")", file: file, line: line); return }
    }
    private func pair() -> (Server, Phone, Phone) {
        let s = Server(), a = Phone(1, s, start()); a.sync()
        let b = Phone(2, s, AppData()); b.data.projects = []; b.data.categories = []; b.fetch(); settle([a, b], rounds: 2)
        return (s, a, b)
    }

    func testSplitAndRebuild() {
        var d = start(); _ = receipt(&d, "KIWI", [("MELK 1L", 2190)]); d.budgets = ["mat": 5000]; d.customGroups = ["Båt og sjø"]; d.settings.monthStart = 12
        var e = AppData(); e.categories = []; var base: Household.Records = [:]
        XCTAssertTrue(Household.receive(Household.split(d).mapValues { .some($0) }, into: &e, base: &base).isEmpty)
        XCTAssertEqual(Household.split(d), Household.split(e)); XCTAssertTrue(Household.changes(Household.split(e), since: base).isEmpty)
    }

    func testBothPhonesKeepTheirReceipts() {
        let (_, a, b) = pair()
        _ = receipt(&a.data, "KIWI", [("MELK 1L", 2190)]); _ = receipt(&b.data, "REMA 1000", [("MELK 1L", 2090)], day: 1)
        settle([a, b]); same(a, b)
        XCTAssertEqual(a.data.receipts.count, 2); XCTAssertEqual(a.data.products.count, 1)
        XCTAssertEqual(b.data.receipts.flatMap(\.lines).reduce(0) { $0 + $1.total }, 4280)
    }

    func testDifferentFieldsOnSameReceiptBothSurvive() {
        let (_, a, b) = pair()
        _ = receipt(&a.data, "KIWI", [("MELK 1L", 2190), ("BRØD", 3990)]); settle([a, b])
        a.data.receipts[0].note = "Til hytta"; a.data.receipts[0].lines[0].quantity = 2
        b.data.receipts[0].categoryID = "ute"; b.data.receipts[0].lines[1].total = 4190; b.data.receipts[0].lines.append(ReceiptLine(raw: "PANT", name: "Pant", total: 200))
        settle([a, b]); same(a, b)
        let r = a.data.receipts[0]
        XCTAssertEqual(r.note, "Til hytta"); XCTAssertEqual(r.categoryID, "ute"); XCTAssertEqual(r.lines.map(\.total), [2190, 4190, 200]); XCTAssertEqual(r.lines[0].quantity, 2)
    }

    func testSavingsAddUpAndRecurringIsPostedOnce() {
        let (_, a, b) = pair()
        a.data.goals = [Goal(name: "Sofa", target: 100_000)]
        a.data.recurring = [Recurring(title: "Husleie", amount: 1_000_000, categoryID: "hus", start: Date(timeIntervalSince1970: 1_780_000_000))]
        settle([a, b])
        a.data.goals[0].saved += 5_000; b.data.goals[0].saved += 7_000
        let now = Date(timeIntervalSince1970: 1_780_000_000 + 86400 * 40)
        a.data.postRecurring(now: now); b.data.postRecurring(now: now)
        settle([a, b]); same(a, b)
        XCTAssertEqual(a.data.goals[0].saved, 12_000); XCTAssertEqual(a.data.entries.count, 2); XCTAssertEqual(b.data.recurring[0].posted, 2)
    }

    func testDeleteAgainstEditKeepsTheEdit() {
        let (_, a, b) = pair()
        let one = receipt(&a.data, "KIWI", [("MELK 1L", 2190)]); _ = receipt(&a.data, "KIWI", [("OST", 9900)], day: 3); settle([a, b])
        a.data.receipts.removeAll { $0.id == one }; settle([a, b]); same(a, b); XCTAssertEqual(b.data.receipts.count, 1)
        a.data.receipts.removeAll(); b.data.receipts[0].note = "Viktig"
        settle([a, b]); same(a, b); XCTAssertEqual(a.data.receipts.first?.note, "Viktig")
    }

    func testDeletedProjectDoesNotLoseReceipts() {
        let (_, a, b) = pair()
        let p = Project(name: "Kjeller"); a.data.projects.append(p); settle([a, b])
        a.data.projects.removeAll { $0.id == p.id }; _ = receipt(&b.data, "Byggmax", [("TEC7 HVIT", 15900)], project: p.id)
        settle([a, b]); same(a, b); XCTAssertEqual(a.data.receipts[0].projectID, a.data.everydayProjectID)
    }

    func testPrivateProjectStaysHere() {
        let (s, a, b) = pair()
        let p = Project(name: "Gaver", isPrivate: true); a.data.projects.append(p)
        let r = receipt(&a.data, "Gullfunn", [("HALSKJEDE GULL", 99_900)], project: p.id); _ = receipt(&a.data, "KIWI", [("MELK 1L", 2190)])
        a.data.entries.append(Entry(title: "Overraskelse", amount: 500, categoryID: "gaver", projectID: p.id, date: Date()))
        settle([a, b]); same(a, b)
        let sent = s.records.values.compactMap(\.data).map { String(decoding: $0, as: UTF8.self) }.joined().lowercased()
        for w in ["gullfunn", "halskjede", "overraskelse", p.id.uuidString.lowercased(), r.uuidString.lowercased()] { XCTAssertFalse(sent.contains(w), w) }
        XCTAssertEqual(b.data.receipts.count, 1); XCTAssertEqual(a.data.receipts.count, 2); XCTAssertEqual(a.data.project(p.id)?.isPrivate, true)
        // Gjør felles, og så privat igjen.
        a.data.projects[1].isPrivate = nil; settle([a, b]); same(a, b); XCTAssertEqual(b.data.receipts.count, 2); XCTAssertEqual(b.data.entries.count, 1); XCTAssertEqual(b.data.projects.count, 2)
        a.data.projects[1].isPrivate = true; settle([a, b]); same(a, b)
        XCTAssertEqual(b.data.receipts.count, 1); XCTAssertEqual(b.data.projects.count, 1); XCTAssertFalse(b.data.products.contains { $0.name.lowercased().contains("halskjede") })
        XCTAssertEqual(a.data.receipts.count, 2); XCTAssertEqual(a.data.entries.count, 1); XCTAssertEqual(a.data.receipts.first { $0.id == r }?.projectID, p.id)
        // Alt hentes på nytt, som etter en feil: fortsatt privat.
        a.base = [:]; a.seen = 0; settle([a, b]); same(a, b); XCTAssertEqual(a.data.project(p.id)?.isPrivate, true); XCTAssertEqual(b.data.receipts.count, 1)
    }

    func testPrivateChoiceNeverTakesOthersReceipts() {
        let (_, a, b) = pair()
        let p = Project(name: "Bil"); a.data.projects.append(p); settle([a, b])
        // B legger inn en kvittering i samme øyeblikk som A gjør prosjektet privat.
        a.data.projects[1].isPrivate = true; let r = receipt(&b.data, "Biltema", [("OLJE", 29_900)], project: p.id); b.data.receipts[0].by = "Ola"
        settle([a, b]); same(a, b); XCTAssertEqual(b.data.receipts.map(\.id), [r]); XCTAssertEqual(b.data.receipts[0].projectID, b.data.everydayProjectID)
        a.data.receipts[0].projectID = p.id; XCTAssertEqual(a.data.others(in: p.id), ["Ola"])
    }

    func testPrivateLineOnSharedReceipt() {
        let (_, a, b) = pair()
        let p = Project(name: "Gaver", isPrivate: true); a.data.projects.append(p); _ = receipt(&a.data, "KIWI", [("MELK 1L", 2190), ("SJOKOLADE", 4990)])
        a.data.receipts[0].lines[1].projectID = p.id; settle([a, b]); same(a, b)
        XCTAssertNil(b.data.receipts[0].lines[1].projectID)
        b.data.receipts[0].note = "Hei"; b.data.receipts[0].lines[1].quantity = 2; settle([a, b]); same(a, b)
        XCTAssertEqual(a.data.receipts[0].note, "Hei"); XCTAssertEqual(a.data.receipts[0].lines[1].quantity, 2); XCTAssertEqual(a.data.receipts[0].lines[1].projectID, p.id)
    }

    func testJoinKeepsPrivateProjects() {
        var h = start(); _ = receipt(&h, "KIWI", [("MELK 1L", 2190)]); h.projects.append(Project(name: "Gaver"))
        var m = start(); let p = Project(name: "Gaver", isPrivate: true); m.projects.append(p); _ = receipt(&m, "KIWI", [("MELK 1L", 2190)], project: p.id); _ = receipt(&m, "REMA 1000", [("BRØD", 3990)], day: 2)
        for bring in [true, false] {
            let j = Household.join(mine: m, household: h, bringMine: bring)
            XCTAssertEqual(j.projects.count, 3); XCTAssertEqual(j.receipts.filter { $0.projectID == p.id }.count, 1); XCTAssertEqual(j.receipts.count, bring ? 3 : 2)
            XCTAssertEqual(j.sharedOnly.receipts.count, bring ? 2 : 1)
        }
    }

    func testJoinWithOwnData() {
        var h = start(); _ = receipt(&h, "KIWI", [("MELK 1L", 2190)]); h.recurring = [Recurring(title: "Husleie", amount: 100, categoryID: "hus", start: Date())]; h.settings.monthStart = 12
        var m = start(); _ = receipt(&m, "KIWI", [("MELK 1L", 2190)]); _ = receipt(&m, "REMA 1000", [("BRØD", 3990)], day: 2)
        m.recurring = [Recurring(title: "husleie", amount: 100, categoryID: "hus", start: Date())]; m.settings.lock = true
        let j = Household.join(mine: m, household: h, bringMine: true)
        XCTAssertEqual(j.receipts.count, 2); XCTAssertEqual(j.projects.count, 1); XCTAssertEqual(j.recurring.count, 1)
        XCTAssertTrue(j.receipts.allSatisfy { $0.projectID == h.everydayProjectID }); XCTAssertTrue(j.settings.lock); XCTAssertEqual(j.settings.monthStart, 12)
        XCTAssertEqual(Household.join(mine: m, household: h, bringMine: false).receipts.count, 1)
    }

    /// Tre telefoner gjør tilfeldige ting, av og på nett. Til slutt skal alle vise det samme, og ingen kvittering være borte.
    func testRandomHouseholdsAlwaysAgree() {
        for seed in 0..<40 {
            var rng = Samples.Random(state: UInt64(seed * 977 + 5)); for _ in 0..<4 { _ = rng.next() }
            func pick(_ n: Int) -> Int { min(n - 1, Int(rng.next() * Double(n))) }
            let (s, a, b) = pair(); let c = Phone(3, s, AppData()); c.data.projects = []; c.data.categories = []; c.fetch()
            let phones = [a, b, c]
            var made: Set<UUID> = [], deleted: Set<UUID> = []
            for step in 0..<60 {
                let p = phones[pick(3)]
                switch pick(11) {
                case 0, 1, 2:
                    let g = Samples.make(pick(400)); var r = Receipt(projectID: p.data.everydayProjectID!, store: g.store, date: Date(timeIntervalSince1970: 1_780_000_000 + Double(step) * 3600), total: g.total)
                    r.lines = g.lines.map { ReceiptLine(raw: $0.0, name: $0.0, quantity: $0.1, total: $0.2) }; p.data.link(&r); p.data.receipts.append(r); made.insert(r.id)
                case 3: if !p.data.receipts.isEmpty { let i = pick(p.data.receipts.count); deleted.insert(p.data.receipts[i].id); p.data.receipts.remove(at: i); p.data.removeUnusedProducts() }
                case 4: if !p.data.receipts.isEmpty { p.data.receipts[pick(p.data.receipts.count)].note = "n\(step)" }
                case 5: p.data.projects.append(Project(name: "P\(step)")); if !p.data.receipts.isEmpty { p.data.receipts[pick(p.data.receipts.count)].projectID = p.data.projects.last!.id }
                case 6: if p.data.projects.count > 1 { p.data.projects.remove(at: pick(p.data.projects.count)); p.data.heal() }
                case 7: p.data.budgets["mat"] = pick(9) * 1000; p.data.shopping.append(ShoppingItem(name: "v\(step)")); p.data.put(p.data.newMeal(Cookbook.dishes[pick(Cookbook.dishes.count)], day: 20270104 + pick(7))); let m = p.data.mealList[pick(p.data.mealList.count)]; if pick(3) == 0 { p.data.remove(meal: m.id) } else { p.data.shop(p.data.pantry(for: [m]), for: [m]) }
                case 10:
                    // Privat fram og tilbake. Bare egne prosjekter, slik appen også krever.
                    if let i = p.data.projects.indices.first(where: { i in p.data.projects[i].id != p.data.everydayProjectID && !p.data.receipts.contains { $0.projectID == p.data.projects[i].id } }) { p.data.projects[i].isPrivate = p.data.projects[i].isPrivate == true ? nil : true }
                case 8: if p.data.products.count > 1 { p.data.mergeProducts(p.data.products[0].id, into: p.data.products[1].id) }
                default: rng.next() < 0.5 ? p.fetch() : p.push(limit: 1 + pick(6))
                }
            }
            settle(phones); same(a, b); same(b, c)
            let left = Set(phones.flatMap { $0.data.receipts.map(\.id) })
            XCTAssertTrue(made.subtracting(deleted).isSubset(of: left), "frø \(seed)")
            let ids = Set(a.data.products.map(\.id))
            XCTAssertTrue(a.data.receipts.flatMap(\.lines).allSatisfy { $0.productID.map { ids.contains($0) } ?? true }, "frø \(seed)")
        }
    }
}
