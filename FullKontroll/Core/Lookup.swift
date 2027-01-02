import Foundation

/// Finner den ekte varen på nettsiden til butikken. Bare navnet på varen brukes i søket.
enum Lookup {
    /// Det appen leser fra nettsiden brukeren ser på.
    struct Page: Codable, Equatable {
        struct Link: Codable, Hashable { var text: String; var url: String }
        var url = ""
        var name: String?
        var heading: String?
        var price: String?
        /// Brødsmulesti, for eksempel «Tak, Takpapp og shingel».
        var crumbs: [String] = []
        var links: [Link] = []
    }
    struct Hit: Identifiable, Hashable { var title: String; var url: String; var score: Double; var id: String { url } }

    private static let sites: [String: String] = {
        let t = """
        Obs BYGG=obsbygg.no;Byggmax=byggmax.no;MAXBO=maxbo.no;Byggmakker=byggmakker.no;Montér=monter.no;XL-BYGG=xl-bygg.no;Byggtorget=byggtorget.no;
        Megaflis=megaflis.no;Flisekompaniet=flisekompaniet.no;Fargerike=fargerike.no;Elektroimportøren=elektroimportoren.no;Staypro=staypro.no;
        Biltema=biltema.no;Jula=jula.no;Clas Ohlson=clasohlson.com;Elkjøp=elkjop.no;Power=power.no;Komplett=komplett.no;NetOnNet=netonnet.no;
        IKEA=ikea.com;JYSK=jysk.no;Bohus=bohus.no;Skeidar=skeidar.no;Kid=kid.no;Kitch'n=kitchn.no;Tilbords=tilbords.no;Europris=europris.no;Rusta=rusta.com;Nille=nille.no;
        XXL=xxl.no;Plantasjen=plantasjen.no;Felleskjøpet=felleskjopet.no;Apotek 1=apotek1.no;Vitusapotek=vitusapotek.no;Farmasiet=farmasiet.no;
        Vinmonopolet=vinmonopolet.no;Ark=ark.no;Norli=norli.no;Oda=oda.com;MENY=meny.no;SPAR=spar.no
        """
        var d: [String: String] = [:]
        for p in t.replacingOccurrences(of: "\n", with: "").components(separatedBy: ";") {
            let kv = p.components(separatedBy: "=")
            if kv.count == 2 { d[kv[0].trimmingCharacters(in: .whitespaces)] = kv[1] }
        }
        return d
    }()

    /// Nettsidene det søkes på. Matbutikker uten egne varesider bruker nettbutikker med de samme varene.
    static func domains(_ store: String, type: StoreType) -> [String] {
        if let s = sites[store] { return [s] }
        return type == .dagligvare ? ["oda.com", "meny.no"] : []
    }

    /// Søkeord uten rusk fra kvitteringen.
    static func words(_ name: String) -> String {
        TextTools.clean(Rx.replace(#"[^\p{L}\p{N}%/.,+\- ]"#, in: name, with: " "))
    }

    enum Engine: String, CaseIterable, Identifiable { case google = "Google", duck = "DuckDuckGo"; var id: String { rawValue } }

    static func search(_ text: String, store: String, type: StoreType, wide: Bool = false, engine: Engine = .google) -> URL? {
        let d = domains(store, type: type)
        var q = words(text)
        if !wide, !d.isEmpty { q = d.map { "site:" + $0 }.joined(separator: " OR ") + " " + q } else if !store.isEmpty { q += " " + store }
        var c = URLComponents(string: engine == .google ? "https://www.google.com/search" : "https://duckduckgo.com/")!
        c.queryItems = [URLQueryItem(name: "q", value: q)] + (engine == .google ? [URLQueryItem(name: "hl", value: "no"), URLQueryItem(name: "gl", value: "no")] : [URLQueryItem(name: "kl", value: "no-no")])
        return c.url
    }

    static func isSearch(_ url: String) -> Bool { let h = host(url); return h.hasSuffix("duckduckgo.com") || Rx.test(#"(^|\.)google\.[a-z.]{2,6}$"#, h) }
    /// Google ber noen ganger om bevis på at du ikke er en robot. Da brukes den andre søkemotoren.
    static func isBlocked(_ url: String) -> Bool { isSearch(url) && url.contains("/sorry/") }
    static func host(_ url: String) -> String { (URL(string: url)?.host ?? "").lowercased() }

    /// Tar bort navnet på butikken og reklame bak varenavnet.
    static func title(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "\n", with: " ")
        for sep in [" | ", " – ", " — ", " - ", " • "] {
            var parts = t.components(separatedBy: sep)
            while parts.count > 1, let last = parts.last, Rx.test(#"(?i)(\.no|\.com|\bas\b|kjøp|nett|pris|tilbud|obs|bygg|jysk|jula|biltema|maxbo|ikea|elkjøp|power|clas ohlson|oda|meny|spar|\.\.\.|…)"#, last) || parts.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { parts.removeLast() }
            t = parts.joined(separator: sep)
        }
        t = Rx.replace(#"\s*(\.\.\.|…)$"#, in: t, with: "")
        return String(Rx.replace(#"\s+"#, in: t, with: " ").trimmingCharacters(in: .whitespaces).prefix(90))
    }

    /// Hvor mye av navnet på kvitteringen som finnes igjen i tittelen, 0–1.
    static func score(_ title: String, _ name: String) -> Double {
        func list(_ s: String) -> [String] { TextTools.normalize(TextTools.expand(s)).split(separator: " ").map(String.init).filter { ($0.count > 2 || $0.contains(where: \.isNumber)) && !["med", "for", "til", "stk", "per"].contains($0) } }
        let want = list(name), have = list(title)
        guard !want.isEmpty, !have.isEmpty else { return 0 }
        var sum = 0.0, all = 0.0
        for w in want {
            // Lange ord sier mest om hva varen er. Farge og størrelse skiller bare mellom utgaver.
            let weight = w.contains(where: \.isNumber) ? 1.5 : Double(min(8, w.count)) / 2
            all += weight
            if have.contains(w) { sum += weight }
            else if w.count >= 4, have.contains(where: { $0.hasPrefix(w) || $0.hasSuffix(w) || ($0.count >= 4 && w.hasPrefix($0)) }) { sum += weight * 0.85 }
            else if w.count >= 5, have.contains(where: { TextTools.distance($0, w, limit: 1) <= 1 }) { sum += weight * 0.8 }
        }
        return sum / all
    }

    /// Treffene som ligner mest på navnet fra kvitteringen.
    static func hits(_ p: Page, name: String, store: String, type: StoreType, limit: Int = 3) -> [Hit] {
        let d = domains(store, type: type)
        var best: [String: Hit] = [:]
        for l in p.links {
            let h = host(l.url)
            guard !h.isEmpty, !isSearch(l.url), d.isEmpty || d.contains(where: { h == $0 || h.hasSuffix("." + $0) }) else { continue }
            guard !l.text.contains("›"), !l.text.contains("://"), let u = URL(string: l.url), u.path.count > 1 else { continue }
            let t = title(l.text)
            guard t.count >= 4, t.contains(" ") || t.count > 8 else { continue }
            let s = score(t, name)
            let key = h + u.path
            if s >= 0.34, s > (best[key]?.score ?? 0) { best[key] = Hit(title: t, url: l.url, score: s) }
        }
        var seen: Set<String> = []
        return Array(best.values.sorted { ($0.score, $1.title.count, $1.url) > ($1.score, $0.title.count, $0.url) }.filter { seen.insert($0.title.lowercased()).inserted }.prefix(limit))
    }

    /// Navnet på varen når siden viser én vare.
    static func product(_ p: Page) -> String? {
        guard !isSearch(p.url), let u = URL(string: p.url), u.path.count > 1 else { return nil }
        let t = title(p.name ?? p.heading ?? "")
        return t.count >= 3 ? t : nil
    }

    static func price(_ s: String?) -> Ore? {
        guard let s, let m = Rx.first(#"\d[\d\s\x{a0}]*(?:[.,]\d{1,2})?"#, in: s) else { return nil }
        let t = m[0].filter { !$0.isWhitespace && $0 != "\u{00a0}" }.replacingOccurrences(of: ",", with: ".")
        return Double(t).flatMap { $0 > 0 && $0 < 10_000_000 ? Int(($0 * 100).rounded()) : nil }
    }
}

extension AppData {
    /// Kjøpet en vare sist ble funnet på, så brukeren kan se den på kvitteringen.
    func lastPurchase(of product: UUID) -> (receipt: Receipt, line: ReceiptLine)? {
        let all = receipts.flatMap { r in r.lines.filter { $0.productID == product }.map { (receipt: r, line: $0) } }
        // Helst en kvittering med bilde.
        return all.filter { !$0.receipt.pages.isEmpty }.max { $0.receipt.date < $1.receipt.date } ?? all.max { $0.receipt.date < $1.receipt.date }
    }

    /// Brukeren har funnet varen hos butikken. Den får det ekte navnet, og teksten på kvitteringen kjennes igjen neste gang.
    /// Returnerer varen den ble til, for den kan finnes fra før.
    @discardableResult
    mutating func identify(_ id: UUID, name: String, link: String?, crumbs: [String] = []) -> UUID {
        guard var p = product(id) else { return id }
        let type = lastPurchase(of: id)?.receipt.storeType
        let loose = Catalog.looseGroups.contains(p.group)
        if loose || !p.edited {
            // Den smaleste avdelingen hos butikken står sist.
            if let g = Catalog.classify(name, store: type) ?? crumbs.reversed().lazy.compactMap({ Catalog.classify($0, store: type) }).first { p.group = g }
        }
        p.name = name; p.link = link
        let key = Matcher.key(name)
        let same = products.first { $0.id != id && !notSame.contains(ProductPair($0.id, id)) && ((link != nil && $0.link == link) || Matcher.key($0.name) == key) }
        teach(p)
        if let i = products.firstIndex(where: { $0.id == id }) {
            products[i].link = link
            if !products[i].aliases.contains(key) { products[i].aliases.append(key) }
        }
        guard let same else { return id }
        mergeProducts(id, into: same.id)
        if let i = products.firstIndex(where: { $0.id == same.id }) { products[i].name = name; products[i].edited = true; products[i].link = products[i].link ?? link }
        return same.id
    }
}
