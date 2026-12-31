import Foundation

extension Stores {
    /// Ett navn per butikk, uansett store og små bokstaver, «AS» bak eller avdeling.
    static func canonical(_ name: String, among known: [String] = []) -> String {
        let trimmed = Rx.replace(#"\s+"#, in: name, with: " ").trimmingCharacters(in: .whitespaces)
        func key(_ s: String) -> String { Rx.replace(#"\s(as|asa|avd|avdeling)$"#, in: TextTools.normalize(s), with: "") }
        let k = key(trimmed)
        guard !k.isEmpty else { return trimmed }
        for s in all where key(s.name) == k || s.keys.contains(where: { $0.trimmingCharacters(in: CharacterSet(charactersIn: "=")) == k }) { return s.name }
        // «OBS BYGG LAGUNEN» er Obs BYGG. Navnet på kjeden må stå først.
        let chain = all.flatMap { s in s.keys.filter { !$0.hasPrefix("=") && (k + " ").hasPrefix($0 + " ") }.map { (s.name, $0.count) } }.max { $0.1 < $1.1 }
        if let chain { return chain.0 }
        func tight(_ s: String) -> String { key(s).replacingOccurrences(of: " ", with: "") }
        let t = tight(trimmed)
        if known.contains(trimmed) { return trimmed }
        return known.first { tight($0) == t } ?? known.first { t.count >= 8 && !t.contains(where: \.isNumber) && TextTools.distance(tight($0), t, limit: 1) <= 1 } ?? trimmed
    }
}

extension AppData {
    var storeNames: [String] { Array(Set(receipts.map(\.store))).sorted() }

    /// Gir butikken nytt navn på alle kvitteringene. Finnes navnet fra før, blir de én butikk.
    mutating func renameStore(_ old: String, to new: String) {
        let new = Stores.canonical(new, among: storeNames.filter { $0 != old })
        guard !new.isEmpty else { return }
        let type = receipts.last { $0.store == new }?.storeType ?? Stores.type(of: new)
        for i in receipts.indices where receipts[i].store == old {
            receipts[i].store = new
            if let type { receipts[i].storeType = type }
        }
    }

    /// Første ord som sier noe om hva varen er.
    private static func headWord(_ name: String) -> String? {
        let s = Matcher.signature(name)
        return TextTools.normalize(name).split(separator: " ").map(String.init).first { $0.count >= 4 && $0.allSatisfy(\.isLetter) && !s.colors.contains($0) && !s.brands.contains($0) && !s.variants.contains($0) }
    }

    /// Gruppe brukeren selv har valgt for en lignende vare.
    func learnedGroup(_ name: String) -> String? {
        guard let w = Self.headWord(name) else { return nil }
        return products.first { $0.edited && !Catalog.looseGroups.contains($0.group) && Self.headWord($0.name) == w }?.group
    }

    func guessGroup(_ name: String, _ store: StoreType) -> String { Catalog.classify(name, store: store) ?? learnedGroup(name) ?? Catalog.fallback(store) }

    /// Varer appen ikke vet hva er.
    var unsorted: [Product] { products.filter { Catalog.looseGroups.contains($0.group) && !$0.edited }.sorted { $0.name < $1.name } }

    /// Brukeren retter en vare. Andre ukjente varer av samme slag følger med. Returnerer hvor mange.
    @discardableResult
    mutating func teach(_ p: Product) -> Int {
        guard let i = products.firstIndex(where: { $0.id == p.id }) else { return 0 }
        products[i].name = p.name; products[i].group = p.group; products[i].edited = true
        guard !Catalog.looseGroups.contains(p.group), let w = Self.headWord(p.name) else { return 0 }
        var n = 0
        for j in products.indices where j != i && !products[j].edited && Catalog.looseGroups.contains(products[j].group) && Self.headWord(products[j].name) == w {
            products[j].group = p.group; n += 1
        }
        return n
    }

    /// Retter det eldre utgaver leste eller sorterte feil. Rører aldri noe brukeren selv har endret, og aldri summer.
    mutating func improve() {
        if version < 2 { improveNames() }
        guard version < 3 else { return }
        version = 3
        // «Rosenkæl» er «Rosenkål».
        for i in products.indices where !products[i].edited { products[i].name = Spelling.fix(products[i].name) }
        for i in receipts.indices {
            if receipts[i].kind == .receipt { receipts[i].text = Spelling.fix(receipts[i].text) }
            for j in receipts[i].lines.indices where !receipts[i].lines[j].raw.isEmpty { receipts[i].lines[j].name = Spelling.fix(receipts[i].lines[j].name) }
        }
        // Beløp som havnet på feil vare, og flere kjente varer.
        for i in receipts.indices where receipts[i].kind == .receipt && !receipts[i].text.isEmpty { var r = receipts[i]; if Self.rebuild(&r) { link(&r); receipts[i] = r } }
        var types: [UUID: StoreType] = [:]
        for r in receipts { for l in r.lines { if let p = l.productID, types[p] == nil { types[p] = r.storeType } } }
        for i in products.indices where !products[i].edited {
            if let g = Catalog.classify(products[i].name, store: types[products[i].id]) ?? learnedGroup(products[i].name) { products[i].group = g }
        }
        mergeEqual()
        removeUnusedProducts()
    }

    /// Bygger varelisten på nytt fra teksten når beløpene sto på feil vare. Bare når den nye listen blir summen på øret.
    static func rebuild(_ r: inout Receipt) -> Bool {
        guard !r.lines.isEmpty else { return false }
        let p = ReceiptParser.parse(text: r.text, now: r.created.addingTimeInterval(86400 * 400))
        guard p.exact, p.total == r.total, !p.lines.contains(where: { ReceiptParser.isCount($0.name) }) else { return false }
        func same(_ a: String, _ b: String) -> Bool { TextTools.distance(TextTools.normalize(a), TextTools.normalize(b), limit: 6) <= max(1, a.count / 5) }
        let names = r.lines.filter { !ReceiptParser.isCount($0.name) }
        let shifted = names.contains { o in p.lines.contains { same($0.name, o.name) } && !p.lines.contains { same($0.name, o.name) && ($0.total == o.total || $0.total + $0.discount == o.total) } }
        guard names.count < r.lines.count || shifted else { return false }
        // Har brukeren gitt en vare et annet navn, røres ikke kvitteringen.
        guard names.allSatisfy({ o in p.lines.contains { same($0.name, o.name) } }) else { return false }
        var left = r.lines
        r.lines = p.lines.map { n in
            var l = n; l.box = left.first { $0.total == n.total }?.box; l.page = left.first { $0.total == n.total }?.page ?? 0
            if let k = left.firstIndex(where: { same($0.name, n.name) }) {
                l.id = left[k].id; l.name = left[k].name; l.productID = left[k].productID; l.projectID = left[k].projectID; l.ean = l.ean ?? left[k].ean
                if l.box == nil { l.box = left[k].box; l.page = left[k].page }
                left[k].name = ""
            }
            return l
        }
        return true
    }

    private mutating func improveNames() {
        for i in products.indices { if let n = Catalog.renamed[products[i].group] { products[i].group = n } }

        for i in receipts.indices {
            var r = receipts[i]
            if r.kind == .receipt, !r.pages.isEmpty, !r.text.isEmpty { Self.reread(&r) }
            r.store = Stores.canonical(r.store, among: receipts.prefix(i).map(\.store))
            if r.store == "Obs", Rx.test(#"\bbygg\b"#, r.text) || Catalog.storeType(fromGroups: r.lines.compactMap { Catalog.classify($0.name) }) == .byggevare {
                r.store = "Obs BYGG"
                r.storeType = .byggevare
                if r.categoryID == StoreType.dagligvare.defaultCategory { r.categoryID = StoreType.byggevare.defaultCategory }
            }
            receipts[i] = r
        }

        // Grupper som ble gjettet, regnes ut på nytt ut fra butikken varen er kjøpt i.
        var types: [UUID: StoreType] = [:]
        for r in receipts { for l in r.lines { if let p = l.productID, types[p] == nil { types[p] = r.storeType } } }
        for i in products.indices where !products[i].edited {
            let t = types[products[i].id]
            products[i].group = Catalog.classify(products[i].name, store: t) ?? learnedGroup(products[i].name) ?? Catalog.fallback(t ?? .annet)
        }
        for i in receipts.indices { var r = receipts[i]; link(&r); receipts[i] = r }
        mergeEqual()
        removeUnusedProducts()
    }

    /// Slår sammen varer som nå er helt klart like.
    mutating func mergeEqual() {
        let blocked = Set(notSame)
        for (g, list) in Dictionary(grouping: products, by: \.group) where list.count > 1 && !Catalog.looseGroups.contains(g) {
            let sorted = list.sorted { $0.id.uuidString < $1.id.uuidString }
            var gone: Set<UUID> = []
            for (n, a) in sorted.enumerated() where !gone.contains(a.id) {
                for b in sorted.dropFirst(n + 1) where !gone.contains(b.id) && !blocked.contains(ProductPair(a.id, b.id)) && Matcher.compare(a, b) == .same {
                    let (from, to) = b.edited && !a.edited ? (a.id, b.id) : (b.id, a.id)
                    mergeProducts(from, into: to); gone.insert(from)
                    if from == a.id { break }
                }
            }
        }
    }

    /// Leser teksten fra kvitteringen på nytt og henter antall og navn som manglet.
    private static func reread(_ r: inout Receipt) {
        let p = ReceiptParser.parse(text: r.text, now: r.created.addingTimeInterval(86400 * 400))
        guard p.exact, p.total == r.total else { return }
        for i in r.lines.indices {
            let l = r.lines[i]
            if let m = p.lines.first(where: { $0.total == l.total && TextTools.distance(TextTools.normalize($0.name), TextTools.normalize(l.name), limit: 6) <= max(1, l.name.count / 4) }) {
                if l.quantity == 1, m.quantity > 1 { r.lines[i].quantity = m.quantity; r.lines[i].unit = m.unit }
            } else if ReceiptParser.isInfo(l.name), let m = p.lines.first(where: { m in m.total == l.total && !r.lines.contains { $0.name == m.name } }) {
                r.lines[i].name = m.name; r.lines[i].raw = m.raw; r.lines[i].productID = nil
                if l.quantity == 1 { r.lines[i].quantity = m.quantity; r.lines[i].unit = m.unit }
            }
        }
    }
}
