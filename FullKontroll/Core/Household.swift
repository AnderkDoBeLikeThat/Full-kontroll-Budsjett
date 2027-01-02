import Foundation

/// Verdi i JSON. Brukes til å sammenligne og flette poster felt for felt.
indirect enum JSONValue: Codable, Hashable {
    case null, bool(Bool), int(Int), double(Double), string(String), array([JSONValue]), object([String: JSONValue])

    init(from d: Decoder) throws {
        let c = try d.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Int.self) { self = .int(v) }
        else if let v = try? c.decode(Double.self) { self = .double(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
    func encode(to e: Encoder) throws {
        var c = e.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let v): try c.encode(v)
        case .int(let v): try c.encode(v)
        case .double(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        }
    }
    var id: String? { if case .object(let o) = self, case .string(let s)? = o["id"] { return s }; return nil }
}

/// Deler dataene i små poster og fletter endringer fra flere telefoner.
///
/// Hver telefon husker hvordan posten så ut da den sist var lik for alle (`base`). Da kan appen se
/// hvem som har endret hva, og beholde begge endringene i stedet for at den siste overskriver den første.
enum Household {
    typealias Records = [String: Data]

    enum Kind: String, CaseIterable {
        case project, receipt, product, pair, category, entry, recurring, budget, goal, shopping, group, shared, meal, recipe
    }

    /// Innstillinger som gjelder hele husstanden. Lås, varsler og resten er personlig.
    struct Shared: Codable, Hashable { var monthStart: Int; var everydayProjectID: UUID? }
    private struct Named<T: Codable>: Codable { var key: String; var value: T }

    // MARK: Poster

    private static func encoder() -> JSONEncoder { let e = JSONEncoder(); e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]; return e }

    /// Navn i iCloud må være enkle tegn, så egne navn blir gjort om til heksadesimaler.
    static func name(_ k: Kind, _ id: String) -> String {
        let plain = id.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 90) || ($0 >= 97 && $0 <= 122) || $0 == 45 }
        let safe = plain ? id : "x" + id.utf8.prefix(100).map { String(format: "%02x", $0) }.joined()
        return k.rawValue + "_" + safe
    }
    static func kind(_ name: String) -> Kind? { name.split(separator: "_").first.flatMap { Kind(rawValue: String($0)) } }

    static func split(_ d: AppData) -> Records { records(d.sharedOnly) }

    private static func records(_ d: AppData) -> Records {
        let e = encoder()
        var out: Records = [:]
        func put<T: Encodable>(_ k: Kind, _ id: String, _ v: T) { if let raw = try? e.encode(v) { out[name(k, id)] = raw } }
        for x in d.projects { put(.project, x.id.uuidString, x) }
        for x in d.receipts { put(.receipt, x.id.uuidString, x) }
        for x in d.products { put(.product, x.id.uuidString, x) }
        for x in d.notSame { put(.pair, x.a.uuidString + "-" + x.b.uuidString, x) }
        for x in d.categories { put(.category, x.id, x) }
        for x in d.entries { put(.entry, x.id.uuidString, x) }
        for x in d.recurring { put(.recurring, x.id.uuidString, x) }
        for (k, v) in d.budgets { put(.budget, k, Named(key: k, value: v)) }
        for x in d.goals { put(.goal, x.id.uuidString, x) }
        for x in d.shopping { put(.shopping, x.id.uuidString, x) }
        for x in d.mealList { put(.meal, x.id.uuidString, x) }
        for x in d.recipeList { put(.recipe, x.id.uuidString, x) }
        for x in d.customGroups { put(.group, x, Named(key: x, value: true)) }
        put(.shared, "alt", Shared(monthStart: d.settings.monthStart, everydayProjectID: d.everydayProjectID))
        return out
    }

    /// Legger inn eller fjerner én post i dataene. Returnerer `false` hvis den ikke kunne leses.
    @discardableResult
    static func set(_ name: String, _ raw: Data?, in d: inout AppData) -> Bool {
        guard let kind = kind(name) else { return false }
        let dec = JSONDecoder()
        func put<T: Codable & Identifiable>(_ path: WritableKeyPath<AppData, [T]>, _ id: (T) -> String) -> Bool {
            let at = d[keyPath: path].firstIndex { Self.name(kind, id($0)) == name }
            guard let raw else { if let at { d[keyPath: path].remove(at: at) }; return true }
            guard let v = try? dec.decode(T.self, from: raw) else { return false }
            if let at { d[keyPath: path][at] = v } else { d[keyPath: path].append(v) }
            return true
        }
        switch kind {
        case .project: return put(\.projects) { $0.id.uuidString }
        case .receipt:
            let old = d.receipts.first { Self.name(.receipt, $0.id.uuidString) == name }
            guard put(\.receipts, { $0.id.uuidString }) else { return false }
            d.keepPrivate(old, name)
        case .product: return put(\.products) { $0.id.uuidString }
        case .category: return put(\.categories) { $0.id }
        case .entry:
            guard put(\.entries, { $0.id.uuidString }) else { return false }
            let hidden = d.privateProjects
            if !hidden.isEmpty, let i = d.entries.firstIndex(where: { Self.name(.entry, $0.id.uuidString) == name }), let p = d.entries[i].projectID, hidden.contains(p) { d.entries[i].projectID = nil }
        case .recurring: return put(\.recurring) { $0.id.uuidString }
        case .goal: return put(\.goals) { $0.id.uuidString }
        case .shopping: return put(\.shopping) { $0.id.uuidString }
        case .meal: return put(\.mealList) { $0.id.uuidString }
        case .recipe: return put(\.recipeList) { $0.id.uuidString }
        case .pair:
            let at = d.notSame.firstIndex { Self.name(.pair, $0.a.uuidString + "-" + $0.b.uuidString) == name }
            guard let raw else { if let at { d.notSame.remove(at: at) }; return true }
            guard let v = try? dec.decode(ProductPair.self, from: raw) else { return false }
            if at == nil { d.notSame.append(v) }
        case .budget:
            guard let raw else { if let k = d.budgets.keys.first(where: { Self.name(.budget, $0) == name }) { d.budgets[k] = nil }; return true }
            guard let v = try? dec.decode(Named<Ore>.self, from: raw) else { return false }
            d.budgets[v.key] = v.value
        case .group:
            guard let raw else { d.customGroups.removeAll { Self.name(.group, $0) == name }; return true }
            guard let v = try? dec.decode(Named<Bool>.self, from: raw) else { return false }
            if !d.customGroups.contains(v.key) { d.customGroups.append(v.key) }
        case .shared:
            guard let raw else { return true }
            guard let v = try? dec.decode(Shared.self, from: raw) else { return false }
            d.settings.monthStart = min(28, max(1, v.monthStart)); d.everydayProjectID = v.everydayProjectID
        }
        return true
    }

    // MARK: Fletting

    /// Poster som er endret her siden sist alle var like. `nil` betyr slettet.
    static func changes(_ local: Records, since base: Records) -> [String: Data?] {
        var out: [String: Data?] = [:]
        for (k, v) in local where base[k] != v { out[k] = .some(v) }
        for k in base.keys where local[k] == nil { out[k] = .some(nil) }
        return out
    }

    /// Fletter én post. Returnerer `nil` når den skal være slettet.
    static func merge(_ name: String, base: Data?, local: Data?, remote: Data?) -> Data? {
        if local == remote || remote == base { return local }
        if local == base { return remote }
        // Én slettet og én endret: endringen gjelder, så ingen mister det de nettopp skrev.
        guard let local else { return remote }
        guard let remote else { return local }
        let dec = JSONDecoder()
        guard let l = try? dec.decode(JSONValue.self, from: local), let r = try? dec.decode(JSONValue.self, from: remote) else { return remote }
        let b = base.flatMap { try? dec.decode(JSONValue.self, from: $0) }
        let m = merge(b, l, r, field: "", kind: kind(name))
        return (try? encoder().encode(m)) ?? remote
    }

    private static func merge(_ b: JSONValue?, _ l: JSONValue, _ r: JSONValue, field: String, kind: Kind?) -> JSONValue {
        switch (field, kind, l, r) {
        case ("saved", .goal?, .int(let x), .int(let y)):
            // To som sparer samtidig: begge beløpene teller. Uten felles utgangspunkt vet vi ikke hva som er nytt.
            if case .int(let z)? = b { return .int(max(0, x + y - z)) }
            return r
        case ("posted", .recurring?, .int(let x), .int(let y)): return .int(max(x, y))
        default: break
        }
        if l == r || r == b { return l }
        if l == b { return r }
        switch (l, r) {
        case (.object(let x), .object(let y)):
            var base: [String: JSONValue] = [:]
            if case .object(let z)? = b { base = z }
            var out: [String: JSONValue] = [:]
            for k in Set(x.keys).union(y.keys) {
                switch (x[k], y[k]) {
                case let (p?, q?): out[k] = merge(base[k], p, q, field: k, kind: kind)
                case let (p?, nil): if base[k] != p { out[k] = p }          // nytt her, eller endret her og fjernet der
                case let (nil, q?): if base[k] != q { out[k] = q }
                case (nil, nil): break
                }
            }
            return .object(out)
        case (.array(let x), .array(let y)):
            var base: [JSONValue] = []
            if case .array(let z)? = b { base = z }
            return .array(merge(list: base, x, y, kind: kind))
        default:
            // Samme felt endret begge steder. Den som deler sist, har det nyeste. Er vi nye her, gjelder husstanden.
            return b == nil ? r : l
        }
    }

    private static func merge(list base: [JSONValue], _ l: [JSONValue], _ r: [JSONValue], kind: Kind?) -> [JSONValue] {
        guard (base + l + r).allSatisfy({ $0.id != nil }) else {
            // Lister med tekst, som navn på varer og bildefiler.
            var out = r.filter { v in l.contains(v) || !base.contains(v) }
            for v in l where !out.contains(v) && !base.contains(v) { out.append(v) }
            return out
        }
        func find(_ id: String, _ a: [JSONValue]) -> JSONValue? { a.first { $0.id == id } }
        var out: [JSONValue] = []
        for q in r {
            let b = find(q.id!, base)
            if let p = find(q.id!, l) { out.append(merge(b, p, q, field: "", kind: kind)) }
            else if b == nil || b != q { out.append(q) }                    // ny der, eller slettet her og endret der
        }
        for p in l where find(p.id!, r) == nil && find(p.id!, base) != p { out.append(p) }
        return out
    }

    /// Tar imot poster fra de andre telefonene. `base` blir det som nå ligger i iCloud.
    /// Returnerer navnene på poster som ikke kunne leses, for eksempel fra en nyere utgave av appen.
    @discardableResult
    static func receive(_ remote: [String: Data?], into d: inout AppData, base: inout Records) -> Set<String> {
        guard !remote.isEmpty else { return [] }
        let local = split(d), hidden = d.privateNames
        var unread: Set<String> = []
        for (name, raw) in remote {
            // Det du har gjort privat, forblir ditt. Ligger det fortsatt i iCloud, blir det fjernet derfra.
            if hidden.contains(name) { base[name] = raw; continue }
            let merged = merge(name, base: base[name], local: local[name], remote: raw)
            if merged != local[name], !set(name, merged, in: &d) { unread.insert(name); continue }
            base[name] = raw
        }
        d.heal()
        return unread
    }

    // MARK: Bli med

    /// Når noen blir med: husstandens data gjelder. Egne ting kan tas med, uten dobbeltføring.
    static func join(mine: AppData, household: AppData, bringMine: Bool) -> AppData {
        var out = household
        out.settings = mine.settings
        out.settings.monthStart = household.settings.monthStart
        // Private prosjekter blir alltid med, og er fortsatt bare dine.
        let hidden = mine.privateProjects
        out.projects.removeAll { hidden.contains($0.id) }
        let secret = Set(mine.receipts.filter { hidden.contains($0.projectID) }.map(\.id)), own = Set(mine.entries.filter { $0.projectID.map(hidden.contains) ?? false }.map(\.id))
        out.receipts.removeAll { secret.contains($0.id) }; out.entries.removeAll { own.contains($0.id) }
        var mine = mine
        if !bringMine {
            guard !hidden.isEmpty else { out.heal(); return out }
            mine.projects.removeAll { !hidden.contains($0.id) }; mine.receipts.removeAll { !secret.contains($0.id) }; mine.entries.removeAll { !own.contains($0.id) }
            for i in mine.receipts.indices { for j in mine.receipts[i].lines.indices { if let p = mine.receipts[i].lines[j].projectID, !hidden.contains(p) { mine.receipts[i].lines[j].projectID = nil } } }
            let used = Set(mine.receipts.flatMap(\.lines).compactMap(\.productID))
            mine.products.removeAll { !used.contains($0.id) }; mine.notSame.removeAll { !used.contains($0.a) || !used.contains($0.b) }
            mine.recurring = []; mine.budgets = [:]; mine.goals = []; mine.shopping = []; mine.customGroups = []; mine.meals = nil; mine.recipes = nil
            let cats = Set(mine.receipts.map(\.categoryID) + mine.entries.map(\.categoryID)); mine.categories.removeAll { !cats.contains($0.id) }
        }
        func same(_ a: String, _ b: String) -> Bool { TextTools.normalize(a) == TextTools.normalize(b) }

        var projects: [UUID: UUID] = [:]
        for p in mine.projects {
            if hidden.contains(p.id) { out.projects.append(p); continue }
            if let id = mine.everydayProjectID, p.id == id, let e = household.everydayProjectID { projects[p.id] = e }
            else if let o = household.projects.first(where: { $0.id == p.id || same($0.name, p.name) }) { projects[p.id] = o.id }
            else { out.projects.append(p) }
        }
        var categories: [String: String] = [:]
        for c in mine.categories where !out.categories.contains(where: { $0.id == c.id }) {
            if let o = household.categories.first(where: { same($0.name, c.name) && $0.isIncome == c.isIncome }) { categories[c.id] = o.id } else { out.categories.append(c) }
        }
        out.products += mine.products.filter { p in !out.products.contains { $0.id == p.id } }
        out.notSame += mine.notSame.filter { !out.notSame.contains($0) }
        for var r in mine.receipts where !out.receipts.contains(where: { $0.id == r.id }) && (secret.contains(r.id) || out.duplicate(of: r) == nil) {
            r.projectID = projects[r.projectID] ?? r.projectID
            r.categoryID = categories[r.categoryID] ?? r.categoryID
            for i in r.lines.indices { if let p = r.lines[i].projectID { r.lines[i].projectID = projects[p] ?? p } }
            out.receipts.append(r)
        }
        // Samme faste post hos begge, for eksempel husleien, skal bare telle én gang.
        var posts: [UUID: UUID] = [:]
        for var r in mine.recurring where !out.recurring.contains(where: { $0.id == r.id }) {
            if let o = household.recurring.first(where: { same($0.title, r.title) && $0.amount == r.amount && $0.isIncome == r.isIncome && $0.interval == r.interval }) { posts[r.id] = o.id; continue }
            r.categoryID = categories[r.categoryID] ?? r.categoryID
            out.recurring.append(r)
        }
        for var e in mine.entries where !out.entries.contains(where: { $0.id == e.id }) {
            if let r = e.recurringID, let o = posts[r] {
                if household.entries.contains(where: { $0.recurringID == o && Fmt.calendar.isDate($0.date, inSameDayAs: e.date) }) { continue }
                e.recurringID = o
            }
            e.projectID = e.projectID.map { projects[$0] ?? $0 }
            e.categoryID = categories[e.categoryID] ?? e.categoryID
            out.entries.append(e)
        }
        for (k, v) in mine.budgets { let c = categories[k] ?? k; if out.budgets[c] == nil { out.budgets[c] = v } }
        for g in mine.goals where !out.goals.contains(where: { $0.id == g.id }) { out.goals.append(g) }
        for s in mine.shopping where !out.shopping.contains(where: { $0.id == s.id || (same($0.name, s.name) && $0.done == s.done) }) { out.shopping.append(s) }
        out.recipeList += mine.recipeList.filter { r in !out.recipeList.contains { $0.id == r.id } }
        out.mealList += mine.mealList.filter { m in !out.mealList.contains { $0.id == m.id || ($0.day == m.day && $0.key == m.key) } }
        for g in mine.customGroups where !out.customGroups.contains(g) { out.customGroups.append(g) }
        out.heal()
        return out
    }

    /// Samme ID på alle telefoner for det samme innholdet, så to telefoner ikke lager hver sin utgave.
    static func stableID(_ text: String) -> UUID {
        func fnv(_ seed: UInt64) -> UInt64 {
            var h = seed
            for b in text.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
            h = (h ^ (h >> 32)) &* 0xd6e8feb86659fd93
            return h ^ (h >> 32)
        }
        let a = fnv(0xcbf29ce484222325), b = fnv(0x84222325cbf29ce4)
        func byte(_ v: UInt64, _ i: Int) -> UInt8 { UInt8(truncatingIfNeeded: v >> UInt64(56 - i * 8)) }
        return UUID(uuid: (byte(a, 0), byte(a, 1), byte(a, 2), byte(a, 3), byte(a, 4), byte(a, 5), byte(a, 6) & 0x0f | 0x80, byte(a, 7),
                           byte(b, 0) & 0x3f | 0x80, byte(b, 1), byte(b, 2), byte(b, 3), byte(b, 4), byte(b, 5), byte(b, 6), byte(b, 7)))
    }
}

extension AppData {
    /// Retter opp sammenhenger etter fletting. Gir samme svar på alle telefoner som har samme data.
    mutating func heal() {
        // Finnes ikke et prosjekt lenger, havner tingene i det daglige.
        // Det daglige er alltid felles.
        if projects.allSatisfy({ $0.isPrivate == true }) {
            projects += [Project(id: Household.stableID("prosjekt-dagligdags"), name: "Dagligdags", symbol: "cart.fill", color: 0, created: Date(timeIntervalSinceReferenceDate: 0))]
        }
        let known = Set(projects.map(\.id)), open = known.subtracting(privateProjects)
        if everydayProjectID.map({ !open.contains($0) }) ?? true {
            everydayProjectID = projects.filter { $0.isPrivate != true }.min { ($0.created, $0.id.uuidString) < ($1.created, $1.id.uuidString) }?.id
        }
        let everyday = everydayProjectID!
        for i in receipts.indices {
            if !known.contains(receipts[i].projectID) { receipts[i].projectID = everyday }
            for j in receipts[i].lines.indices { if let p = receipts[i].lines[j].projectID, !known.contains(p) { receipts[i].lines[j].projectID = nil } }
        }
        for i in entries.indices { if let p = entries[i].projectID, !known.contains(p) { entries[i].projectID = nil } }

        // Samme vare laget på to telefoner blir én.
        let blocked = Set(notSame)
        var owner: [String: UUID] = [:]
        for p in products.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            var target: UUID?
            for a in p.aliases { if let o = owner[a], o != p.id, !blocked.contains(ProductPair(o, p.id)) { target = o; break } }
            if let target { mergeProducts(p.id, into: target) }
            for a in p.aliases where owner[a] == nil { owner[a] = target ?? p.id }
        }
        // En vare kan være ryddet bort på én telefon mens en annen brukte den.
        let ids = Set(products.map(\.id))
        for i in receipts.indices.sorted(by: { receipts[$0].id.uuidString < receipts[$1].id.uuidString })
        where receipts[i].lines.contains(where: { l in l.productID.map { !ids.contains($0) } ?? false }) {
            var r = receipts[i]; link(&r); receipts[i] = r
        }
        for i in shopping.indices { if let p = shopping[i].productID, !ids.contains(p) { shopping[i].productID = nil } }
    }
}

// MARK: - Privat eller felles

extension AppData {
    var privateProjects: Set<UUID> { Set(projects.filter { $0.isPrivate == true }.map(\.id)) }

    func isPrivate(_ project: UUID?) -> Bool { projects.contains { $0.id == project && $0.isPrivate == true } }

    /// Dataene slik de andre i husstanden ser dem. Alt som sendes, går gjennom her.
    var sharedOnly: AppData {
        let hidden = privateProjects
        guard !hidden.isEmpty else { return self }
        var d = self
        d.projects.removeAll { $0.isPrivate == true }
        d.receipts.removeAll { hidden.contains($0.projectID) }
        d.entries.removeAll { $0.projectID.map(hidden.contains) ?? false }
        // En vare på en felles kvittering kan ligge i et privat prosjekt. De andre ser varen, men ikke prosjektet.
        for i in d.receipts.indices { for j in d.receipts[i].lines.indices { if let p = d.receipts[i].lines[j].projectID, hidden.contains(p) { d.receipts[i].lines[j].projectID = nil } } }
        func used(_ a: AppData) -> Set<UUID> { Set(a.receipts.flatMap(\.lines).compactMap(\.productID)).union(a.shopping.compactMap(\.productID)) }
        // Varer du bare har kjøpt til private prosjekter, nevnes ikke.
        let secret = used(self).subtracting(used(d))
        d.products.removeAll { secret.contains($0.id) }
        d.notSame.removeAll { secret.contains($0.a) || secret.contains($0.b) }
        return d
    }

    /// Navnene på prosjekter, kvitteringer og utgifter som er private her.
    var privateNames: Set<String> {
        let hidden = privateProjects
        guard !hidden.isEmpty else { return [] }
        return Set(hidden.map { Household.name(.project, $0.uuidString) }
            + receipts.filter { hidden.contains($0.projectID) }.map { Household.name(.receipt, $0.id.uuidString) }
            + entries.filter { $0.projectID.map(hidden.contains) ?? false }.map { Household.name(.entry, $0.id.uuidString) })
    }

    /// En felles kvittering er oppdatert av noen andre. Varer du har lagt i et privat prosjekt, blir liggende der.
    fileprivate mutating func keepPrivate(_ old: Receipt?, _ name: String) {
        let hidden = privateProjects
        guard !hidden.isEmpty, let i = receipts.firstIndex(where: { Household.name(.receipt, $0.id.uuidString) == name }) else { return }
        // Lagt i et prosjekt som nettopp ble privat her: den som la den inn, skal ikke miste den.
        if hidden.contains(receipts[i].projectID) { receipts[i].projectID = projects.first { $0.id == everydayProjectID && $0.isPrivate != true }?.id ?? projects.first { $0.isPrivate != true }?.id ?? receipts[i].projectID }
        for j in receipts[i].lines.indices {
            let mine = old?.lines.first { $0.id == receipts[i].lines[j].id }?.projectID
            if let mine, hidden.contains(mine), receipts[i].lines[j].projectID == nil { receipts[i].lines[j].projectID = mine }
            else if let p = receipts[i].lines[j].projectID, hidden.contains(p) { receipts[i].lines[j].projectID = nil }
        }
    }

    /// Hvem andre som har lagt inn noe i prosjektet. Da kan det ikke gjøres privat, for de ville mistet det.
    func others(in project: UUID) -> [String] {
        let by = receipts.filter { $0.projectID == project }.compactMap(\.by) + entries.filter { $0.projectID == project }.compactMap(\.by)
        return Set(by).subtracting([settings.myName].compactMap { $0 }).sorted()
    }

    /// Sletter en kvittering. Varer som bare var private, glemmes helt.
    mutating func delete(receipt id: UUID) {
        guard let r = receipts.first(where: { $0.id == id }) else { return }
        let secret = isPrivate(r.projectID)
        receipts.removeAll { $0.id == id }
        if secret {
            let left = Set(receipts.flatMap(\.lines).compactMap(\.productID)).union(shopping.compactMap(\.productID)), gone = Set(r.lines.compactMap(\.productID)).subtracting(left)
            products.removeAll { gone.contains($0.id) }
        }
        removeUnusedProducts()
    }
}
