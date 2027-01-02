import Foundation

/// Det som skiller en vare fra en annen: merke, størrelse, farge og så videre.
struct Signature {
    var group: String?
    var key: String
    var words: Set<String> = []
    var brands: Set<String> = []
    var colors: Set<String> = []
    var variants: Set<String> = []
    var numbers: Set<String> = []
    var sizes: [String: Set<Int>] = [:]
    var dims: [Int] = []
    var percent: Set<Int> = []

    var attributes: Int { brands.count + colors.count + sizes.count + (dims.isEmpty ? 0 : 1) + percent.count + numbers.count }
}

enum Match: Int { case different, maybe, same }

enum Matcher {
    private static let brands: Set<String> = [
        "tine", "q", "synnøve", "røros", "rørosmeieriet", "coop", "xtra", "änglamark", "ænglamark", "rema", "eldorado",
        "firstprice", "prior", "gilde", "nordfjord", "stabburet", "mills", "toro", "mutti", "barilla", "orkla", "idun",
        "heinz", "freia", "nidar", "maarud", "kims", "sørlandschips", "ringnes", "hansa", "coca", "pepsi", "solo",
        "friele", "evergood", "lambi", "tec7", "sikaflex", "casco", "bostik", "essve", "mapei", "weber", "jotun", "beckers",
        "butinox", "gyproc", "norgips", "glava", "rockwool", "huntonit", "fibo", "biltema", "jula", "motip", "tesa", "bona",
        "philips", "osram", "elko", "bosch", "dewalt", "makita", "ryobi", "milwaukee", "hikoki", "zalo", "omo", "jif", "ajax",
        "pampers", "libero", "colgate", "solidox", "duracell", "varta", "finish", "first", "folkets", "unikgod", "prima",
        "soudal", "danalim", "dana", "tremco", "illbruck", "sika", "wavin", "uponor", "purus", "geberit", "landlord", "gjøl",
        "kiwi", "meny", "jacobs", "änglamark", "grans", "hatting", "bakehuset", "wasa", "norvegia", "jarlsberg"
    ]
    private static let colors: Set<String> = [
        "hvit", "svart", "grå", "beige", "brun", "transparent", "rød", "blå", "grønn", "gul", "sølv", "gull", "antrasitt",
        "manhattan", "krom", "eik", "lysegrå", "mørkegrå", "sort", "rosa", "lilla", "oransje"
    ]
    /// Ord som gjør at to varer ikke er like hvis bare den ene har dem.
    private static let variants: Set<String> = [
        "lett", "light", "zero", "max", "økologisk", "laktosefri", "glutenfri", "sukkerfri", "usukret", "våtrom", "brann",
        "akryl", "silikon", "sanitær", "impregnert", "ute", "inne", "bad", "mini", "xl", "ekstra", "grov", "fin", "medium",
        "sterk", "mild", "salt", "usaltet", "røkt", "skummet", "hel", "rustfri", "galvanisert", "koffeinfri", "varm", "robust",
        "royal", "grunnet", "beiset", "malt", "ubehandlet", "vegansk", "varmebehandlet", "rask", "gulv", "tak", "vegg", "kryddet", "naturell"
    ]
    private static let generic: Set<String> = [
        "plate", "plater", "fugemasse", "tube", "patron", "stk", "pk", "pakke", "pose", "boks", "flaske", "beger", "av", "og", "i",
        "med", "til", "for", "den", "ca", "a", "ass", "assortert", "tilbud", "kampanje", "medlem", "norsk", "norske", "norge",
        "pr", "per", "kl", "1", "type", "ny", "original", "std", "standard", "bygg", "multi", "fug", "løsvekt", "vekt", "kg", "l",
        "normal", "vanlig", "gran", "justert", "c24", "normalgips", "standardgips", "rett", "kant", "rk", "tg4", "tg2", "not", "fjær", "sidemalt", "storfe"
    ]

    private static var cache: [String: Signature] = [:]
    private static let lock = NSLock()

    /// Navnet slik appen husker det fra kvitteringer.
    static func key(_ name: String) -> String { TextTools.normalize(TextTools.expand(name)) }

    static func signature(_ name: String) -> Signature {
        lock.lock()
        if let s = cache[name] { lock.unlock(); return s }
        lock.unlock()
        let s = build(name)
        lock.lock(); cache[name] = s; lock.unlock()
        return s
    }

    private static func millimetres(_ v: Double, _ unit: String) -> Int {
        Int((unit == "cm" ? v * 10 : unit == "m" ? v * 1000 : v).rounded())
    }

    private static func build(_ name: String) -> Signature {
        var t = key(name)
        var sig = Signature(group: Catalog.classify(name), key: t)
        t = Rx.replace(#"\bosb\s?-?\s?3?\s?(plater?|platen)?\b"#, in: t, with: "osb ")
        t = Rx.replace(#"\bgips(plater?|platen)\b"#, in: t, with: "gips ")
        t = Rx.replace(#"\bk\s?-?\s?virke\b"#, in: t, with: "konstruksjonsvirke")
        t = Rx.replace(#"\bgn\s?(\d+)\b"#, in: t, with: "gips $1 mm")
        t = Rx.replace(#"\b(?:standard|normal)gips(?:plater?)?\b"#, in: t, with: "gips ")
        t = Rx.replace(#"\b(gulvspon|spon)(plater?|platen)\b"#, in: t, with: "$1 ")
        t = Rx.replace(#"\bfirst price\b"#, in: t, with: "firstprice")
        t = Rx.replace(#"\bcoca cola\b"#, in: t, with: "coca")
        t = Rx.replace(#"\b(hvit|svart|sort|grå|brun|rød)(?:malt|lakkert|beiset|grunnet)\b"#, in: t, with: "$1")
        t = Rx.replace(#"\b(?:trykk|cu\s?-?\s?|royal)impregnert\b"#, in: t) { $0[0].hasPrefix("royal") ? "royal" : "impregnert" }
        t = Rx.replace(#"\bsort\b"#, in: t, with: "svart")
        t = Rx.replace(#"(\d)\s*x\s*(?=\d)"#, in: t, with: "$1x")
        // Mål: 12x1220x2440 mm
        if let m = Rx.first(#"(?<![\d.])(\d+(?:\.\d+)?(?:x\d+(?:\.\d+)?)+)\s?(mm|cm|m)?(?![a-zæøå])"#, in: t) {
            let v = m[1].split(separator: "x").compactMap { Double($0) }
            if !Rx.test(#"\d\s?(ml|cl|dl|l|g|kg|pk)\b"#, String(t[(t.range(of: m[0])!.lowerBound)...].prefix(m[0].count + 4))) {
                sig.dims = v.map { millimetres($0, m[2]) }
                // «122x244» betyr centimeter for plater
                if m[2].isEmpty, sig.dims.count == 3, sig.dims[1] < 300, sig.dims[2] < 400, sig.dims[1] > 50 {
                    sig.dims[1] *= 10; sig.dims[2] *= 10
                }
                t = t.replacingOccurrences(of: m[0], with: " ")
            }
        }
        for m in Rx.all(#"(?<![\d.a-zæøå])(?:(\d+)x)?(\d+(?:\.\d+)?)\s?(kg|g|ml|cl|dl|l|mm|cm|m|stk|pk|w|v|ah)(?![a-zæøå0-9])"#, in: t) {
            guard let v = Double(m[2]) else { continue }
            var kind = "", value = 0.0
            switch m[3] {
            case "kg": kind = "g"; value = v * 1000
            case "g": kind = "g"; value = v
            case "ml": kind = "ml"; value = v
            case "cl": kind = "ml"; value = v * 10
            case "dl": kind = "ml"; value = v * 100
            case "l": kind = "ml"; value = v * 1000
            case "mm", "cm", "m": kind = "mm"; value = Double(millimetres(v, m[3]))
            case "stk", "pk": kind = "stk"; value = v
            default: kind = m[3]; value = v
            }
            sig.sizes[kind, default: []].insert(Int(value.rounded()))
            if let n = Double(m[1]), n > 1 { sig.sizes["stk", default: []].insert(Int(n)) }
            t = t.replacingOccurrences(of: m[0], with: " ")
        }
        for m in Rx.all(#"(\d+(?:\.\d+)?)\s?%"#, in: t) {
            sig.percent.insert(Int((Double(m[1]) ?? 0) * 10))
            t = t.replacingOccurrences(of: m[0], with: " ")
        }
        // «12 mm 1220x2440» og «12x1220x2440» er samme mål.
        if sig.dims.count == 2, sig.dims.allSatisfy({ $0 >= 300 }), let mm = sig.sizes["mm"], mm.count == 1, mm.first! < 80 {
            sig.dims.insert(mm.first!, at: 0); sig.sizes["mm"] = nil
        }
        for w in t.split(separator: " ").map(String.init) {
            if generic.contains(w) { continue }
            if brands.contains(w) { sig.brands.insert(w); continue }
            if colors.contains(w) { sig.colors.insert(w); continue }
            if variants.contains(w) { sig.variants.insert(w); continue }
            if w.allSatisfy({ $0.isNumber || $0 == "." }) { sig.numbers.insert(w); continue }
            for v in ["laktosefri", "våtrom", "økologisk", "lett"] where w.count > v.count + 2 && w.hasPrefix(v) { sig.variants.insert(v) }
            sig.words.insert(stem(w))
        }
        return sig
    }

    static func stem(_ w: String) -> String {
        for s in ["ene", "er", "en", "et", "e", "r"] where w.count - s.count >= 4 && w.hasSuffix(s) { return String(w.dropLast(s.count)) }
        return w
    }

    /// «kjeller» og «kjelleren» er samme ord.
    static func sameWord(_ a: String, _ b: String) -> Bool {
        a == b || stem(a) == stem(b) || (min(a.count, b.count) >= 4 && abs(a.count - b.count) <= 3 && (a.hasPrefix(b) || b.hasPrefix(a)))
    }

    /// Plater er samme vare selv om butikkene bruker ulike navn og merker.
    private static let plates: Set<String> = ["Gipsplater", "OSB-plater", "Sponplater"]
    private static let anyBrand: Set<String> = plates.union(["Konstruksjonsvirke", "Isolasjon", "Kryssfiner"])

    /// Trelast: hver dimensjon og behandling er sin egen vare. «48x68 hvit» er ikke «48x68».
    private static let timber: Set<String> = ["Konstruksjonsvirke", "Kledning og panel", "Terrassebord", "Lister og foringer"]

    static func compare(_ a: Signature, _ b: Signature) -> Match {
        if a.key == b.key { return .same }
        if let x = a.group, let y = b.group, x != y { return .different }
        if (a.group == nil) != (b.group == nil) { return .different }

        // Motstrid i noe som skiller varer
        if !a.percent.isEmpty, !b.percent.isEmpty, a.percent != b.percent { return .different }
        if !a.colors.isEmpty, !b.colors.isEmpty, a.colors.isDisjoint(with: b.colors) { return .different }
        if let g = a.group, timber.contains(g), a.colors.isEmpty != b.colors.isEmpty { return .different }
        let free = a.group.map { anyBrand.contains($0) } ?? false
        if !free, !a.brands.isEmpty, !b.brands.isEmpty, a.brands.isDisjoint(with: b.brands) { return .different }
        if a.variants != b.variants { return .different }
        if !a.numbers.isEmpty, !b.numbers.isEmpty, a.numbers.isDisjoint(with: b.numbers) { return .different }
        for (k, v) in a.sizes { if let w = b.sizes[k], v.isDisjoint(with: w) { return .different } }
        var sizeAgrees = a.sizes.contains { k, v in !(b.sizes[k]?.isDisjoint(with: v) ?? true) }
        if !a.dims.isEmpty, !b.dims.isEmpty {
            let s = a.dims.count <= b.dims.count ? a.dims : b.dims
            let l = a.dims.count <= b.dims.count ? b.dims : a.dims
            var rest = l
            for d in s {
                guard let i = rest.firstIndex(where: { abs($0 - d) <= max(1, d / 100) }) else { return .different }
                rest.remove(at: i)
            }
            sizeAgrees = true
        } else if let mm = a.dims.isEmpty ? a.sizes["mm"] : b.sizes["mm"], !(a.dims.isEmpty && b.dims.isEmpty) {
            let d = a.dims.isEmpty ? b.dims : a.dims
            if mm.contains(where: { d.contains($0) }) { sizeAgrees = true } else { return .different }
        }

        // Ord som er igjen
        let small = a.words.count <= b.words.count ? a.words : b.words
        let large = a.words.count <= b.words.count ? b.words : a.words
        var rest = large
        var hits = 0
        for w in small {
            if let m = rest.first(where: { $0 == w || (w.count >= 5 && $0.count >= 5 && TextTools.distance($0, w, limit: 1) <= 1)
                || (min(w.count, $0.count) >= 4 && ($0.hasPrefix(w) || w.hasPrefix($0))) }) {
                rest.remove(m); hits += 1
            }
        }
        if hits < small.count { return hits > 0 && a.group != nil && small.count > 1 && hits * 2 >= small.count ? .maybe : .different }
        if a.group == nil && hits == 0 { return .different }

        if let g = a.group, plates.contains(g), rest.count <= 1 { return .same }
        let brandAgrees = !a.brands.isDisjoint(with: b.brands)
        let missingColor = a.colors.isEmpty != b.colors.isEmpty
        let missingBrand = !free && a.brands.isEmpty != b.brands.isEmpty
        let missingPercent = a.percent.isEmpty != b.percent.isEmpty
        let evidence = (sizeAgrees ? 1 : 0) + (brandAgrees ? 1 : 0) + (hits > 0 ? 1 : 0)
            + (!a.colors.isDisjoint(with: b.colors) ? 1 : 0) + (a.percent == b.percent && !a.percent.isEmpty ? 1 : 0)
        if evidence == 0 {
            return a.attributes == 0 && b.attributes == 0 && rest.isEmpty && a.group != nil ? .same : .maybe
        }
        if missingColor || missingPercent { return .maybe }
        if missingBrand && !sizeAgrees { return .maybe }
        // Et ekstra ord betyr ofte en annen vare. Da spør appen, bortsett fra når både merke og størrelse er like.
        if rest.count > (sizeAgrees && (brandAgrees || free) ? 1 : 0) { return .maybe }
        return .same
    }

    static func compare(_ a: Product, _ b: Product) -> Match {
        if !Set(a.eans).isDisjoint(with: b.eans) { return .same }
        if a.group != b.group { return .different }
        return compare(signature(a.name), signature(b.name))
    }
}

// MARK: - Kobling mellom varelinjer og varer

extension AppData {
    /// Finner varen en linje hører til, eller lager en ny.
    mutating func resolveProduct(name: String, ean: String?, store: StoreType) -> UUID {
        let key = Matcher.key(name)
        if let ean, let i = products.firstIndex(where: { $0.eans.contains(ean) }) {
            if !products[i].aliases.contains(key) { products[i].aliases.append(key) }
            return products[i].id
        }
        if let i = products.firstIndex(where: { $0.aliases.contains(key) }) {
            if let ean { products[i].eans.append(ean) }
            return products[i].id
        }
        let group = Catalog.classify(name, store: store) ?? learnedGroup(name) ?? Catalog.fallback(store)
        let sig = Matcher.signature(name)
        for i in products.indices where products[i].group == group {
            // Har begge strekkode og de er ulike, er det ulike varer i samme butikk – men samme vare kan ha
            // ulik kode i ulike butikker, så navnet avgjør.
            if Matcher.compare(Matcher.signature(products[i].name), sig) == .same {
                products[i].aliases.append(key)
                if let ean { products[i].eans.append(ean) }
                return products[i].id
            }
        }
        // Samme navn gir samme ID, så to telefoner i husstanden ikke lager hver sin vare.
        let stable = Household.stableID("vare-" + key)
        let id = products.contains { $0.id == stable } ? UUID() : stable
        let p = Product(id: id, name: TextTools.pretty(name), group: group, aliases: [key], eans: ean.map { [$0] } ?? [])
        products.append(p)
        return p.id
    }

    mutating func link(_ r: inout Receipt) {
        for i in r.lines.indices {
            if r.lines[i].isDeposit || r.lines[i].total < 0 { r.lines[i].productID = nil; continue }
            if !(r.lines[i].productID.map { id in products.contains { $0.id == id } } ?? false) {
                r.lines[i].productID = resolveProduct(name: r.lines[i].name, ean: r.lines[i].ean, store: r.storeType)
            }
            if let g = r.lines[i].group {
                if var p = product(r.lines[i].productID), p.group != g { p.group = g; teach(p) }
                r.lines[i].group = nil
            }
        }
    }

    mutating func mergeProducts(_ from: UUID, into target: UUID) {
        guard from != target, let i = products.firstIndex(where: { $0.id == from }),
              let j = products.firstIndex(where: { $0.id == target }) else { return }
        let old = products[i]
        products[j].aliases += old.aliases.filter { !products[j].aliases.contains($0) }
        products[j].eans += old.eans.filter { !products[j].eans.contains($0) }
        for r in receipts.indices {
            for l in receipts[r].lines.indices where receipts[r].lines[l].productID == from { receipts[r].lines[l].productID = target }
        }
        for s in shopping.indices where shopping[s].productID == from { shopping[s].productID = target }
        notSame.removeAll { $0.a == from || $0.b == from }
        products.remove(at: i)
    }

    /// Skiller ut ett navn som en egen vare.
    @discardableResult
    mutating func splitProduct(_ id: UUID, alias: String) -> UUID? {
        guard let i = products.firstIndex(where: { $0.id == id }), products[i].aliases.count > 1,
              products[i].aliases.contains(alias) else { return nil }
        products[i].aliases.removeAll { $0 == alias }
        var new = Product(name: TextTools.pretty(alias), group: products[i].group, aliases: [alias])
        for r in receipts.indices {
            for l in receipts[r].lines.indices where receipts[r].lines[l].productID == id
                && Matcher.key(receipts[r].lines[l].name) == alias {
                receipts[r].lines[l].productID = new.id
                if let e = receipts[r].lines[l].ean, !new.eans.contains(e) {
                    new.eans.append(e); products[i].eans.removeAll { $0 == e }
                }
            }
        }
        products.append(new)
        notSame.append(ProductPair(id, new.id))
        return new.id
    }

    mutating func removeUnusedProducts() {
        var used: Set<UUID> = []
        for r in receipts { for l in r.lines { if let p = l.productID { used.insert(p) } } }
        for s in shopping { if let p = s.productID { used.insert(p) } }
        // Varer brukeren selv har rettet beholdes, så appen husker rettelsen.
        products.removeAll { !used.contains($0.id) && !$0.edited }
    }

    /// Varer som ligner, men der appen vil spørre før den slår dem sammen.
    func mergeSuggestions(limit: Int = 12) -> [(Product, Product)] {
        var out: [(Product, Product)] = []
        let blocked = Set(notSame)
        for (_, list) in Dictionary(grouping: products, by: \.group) where list.count > 1 && !Catalog.looseGroups.contains(list[0].group) {
            for i in 0..<(list.count - 1) {
                for j in (i + 1)..<list.count where !blocked.contains(ProductPair(list[i].id, list[j].id)) {
                    if Matcher.compare(list[i], list[j]) != .different { out.append((list[i], list[j])) }
                }
            }
        }
        return Array(out.sorted { $0.0.name < $1.0.name }.prefix(limit))
    }
}
