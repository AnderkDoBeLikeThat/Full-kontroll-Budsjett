import Foundation

/// Ett stykke tekst funnet i bildet.
struct TextFragment: Hashable {
    var text: String
    var box: Box
    var page: Int = 0
    /// Helning (dy/dx) i normaliserte koordinater, for skjeve bilder.
    var slope: Double = 0
    var confidence: Double = 1
}

struct TextRow {
    var fragments: [TextFragment]
    var page: Int
    var y: Double
    /// Fragmentene skilt med to mellomrom, slik at kolonner kan skilles fra vanlige ordmellomrom.
    var text: String { fragments.map(\.text).joined(separator: "  ") }
    var box: Box { fragments.dropFirst().reduce(fragments[0].box) { $0.union($1.box) } }
}

struct ParsedReceipt {
    var kind: ReceiptKind = .receipt
    var store: String?
    var storeType: StoreType = .annet
    var date: Date?
    var total: Ore?
    var vat: Ore?
    var lines: [ReceiptLine] = []
    var invoice: InvoiceInfo?
    var text = ""
    /// Det appen må spørre brukeren om før den stoler på svaret.
    var doubts: [Doubt] = []
    var passes = 1
    /// Varer der raden med antall ikke lot seg lese.
    var unclear: Set<UUID> = []
    /// Rader som ligner varer, men der prisen ikke lot seg lese.
    var priceless: [String] = []

    var lineSum: Ore { lines.reduce(0) { $0 + $1.total } }
    /// Varene blir summen. Kontantbeløp kan være avrundet til hele kroner.
    var balances: Bool { exact || (total != nil && !lines.isEmpty && total! % 100 == 0 && abs(lineSum - total!) <= 50) }
    /// Varene blir summen på øret. Da er alle beløpene bevist.
    var exact: Bool { total != nil && !lines.isEmpty && abs(lineSum - total!) <= 1 }

    /// Hvor sikker lesingen er. Brukes til å velge det beste av flere forsøk.
    var score: Int {
        (balances ? 100 : 0) + (exact ? 30 : 0) + min(lines.count, 40) * 2 + (store != nil ? 10 : 0) + (date != nil ? 10 : 0)
            + (total != nil ? 15 : 0) + (invoice?.kid != nil ? 5 : 0) + (invoice?.due != nil ? 5 : 0)
    }
}

enum ReceiptParser {
    // MARK: Mønstre

    /// Beløp med to desimaler, eller «99,-».
    static let money = #"(?<![\d.,])(-?\s?(?:\d{1,3}(?:[ .]\d{3})+|\d+)[,.]\s?\d{2}(?!\d)|-?\d+,-)"#
    static let units = "stk|st|kg|kilo|hg|gr|g|ltr|liter|l|lm|lpm|m2|m²|m3|m|pk|pak|pakke|rl|rull|sk|sekk|ps|pos|par|bx|boks|spn|pl|plt|sett|set|time|timer|kwh|mnd|dag|dager|an"
    private static let times = #"(?:x|à|á|@|(?<=\s)\*)"#

    static let subtotalWords = #"^(delsum|subtotal|sub total|mellomsum)"#
    static let totalWords = #"^(sum|total|totalt|totalsum|totalbeløp|tot|å betale|a betale|til betaling|beløp|sluttsum|sum total|kjøp|varekjøp)\b"#
    static let notTotal = #"(mva|rabatt|spart|sparte|bonus|avrund|ekskl|eks\.|excl|grunnlag|netto|poeng|trumf|pant|saldo)"#
    static let payWords = #"^(bank|bankkort|bankaxept|bank axept|kort|visa|mastercard|kontant|kontanter|vipps|betalt|betaling|apple pay|gavekort|klarna|kredittkort|debit|amex|american express)\b"#
    static let ignoreWords = #"(^|\s)(org\.?\s?nr|orgnr|foretaksreg|tlf|telefon|telefax|www\.|http|@|kvittering|salgskvitt|kasse|kassa|kasserer|ekspeditør|betjent|operatør|bong|butikknr|terminal|term:|ref\.?\s?nr|åpent|åpningstid|velkommen|takk for|medlemsnr|kundenr|kopi|aid:|tvr|arc|autorisa|godkjent|antall varer|faktura|adresse|veksel|tilbake|avrunding|øreavrunding|mva-|mva nr|bytterett|byttes|returrett|åpent kjøp|serienr|du har spart|du sparte|totalt spart|trumf|medlemsfordel|medlemsbonus|kjøpeutbytte|poeng|saldo)"#
    static let priceInfo = #"^(før|førpris|ord\.?\s?pris|ordinær|normalpris|veil|veiledende|spar|pris pr|enhetspris|jfr|sammenlign)"#
    static let discountWords = #"(rabatt|avslag|kampanje|medlemstilbud|tilbud|mix\s?&?\s?match|\d\s?for\s?\d|kupong|prisavslag|personalkjøp|-\s?\d{1,2}\s?%)"#
    static let datePattern = #"(?<!\d)(\d{1,2})[./-]\s?(\d{1,2})[./-]\s?(20\d{2}|\d{2})(?!\d)"#

    /// Beskjeder på ordrebekreftelser og digitale kvitteringer. De er aldri en vare.
    private static let infoWords = #"\b(sms|e-?post|for henting|klar til henting|hentes|hentested|hentefrist|hentekode|du (?:mottar|får|kan|vil|har)|vi (?:sender|gir|har)|når (?:det|den|varen|varene|ordren|bestillingen)|ordre(?:nr|nummer|dato|status|bekreftelse|n)?|bestilling(?:en|snummer|sdato|snr)?|på lager|leveringsmåte|leveringsadresse|forventet|sporing|betalingsmåte|kundeservice|kundesenter|spørsmål|personvern|logg inn|last ned|skriv ut|del kvittering|dine? (?:ordre|kvittering|kjøp|bestilling))\b"#
    static func isInfo(_ s: String) -> Bool { Rx.test(infoWords, s) }

    // MARK: Mengde uten gangetegn

    private static let unitNames = "stykker|stykk|" + units
    private static let countLabel = #"(?:antall|ant\.?|mengde|kvantum|qty)\s*[:.]?\s*"#
    private static let price = #"(\d{1,3}(?:[ .]\d{3})+(?:[,.]\d{2})?|\d+[,.]\d{2}|\d+)(?:,-)?"#

    /// «Antall 12 stk 104,37 kr/stk» betyr det samme som «12 stk x 104,37». Skriv om, så resten av appen forstår det.
    static func spellOut(_ s: String) -> String {
        guard Rx.test(#"\d"#, s) else { return s }
        let per = #"\s*(?:kr\.?|nok)?\s*(?:/|pr\.?\s|per\s|pr\.)\s*(?:"# + unitNames + #")\b\.?"#
        let join = #"\s*[,;:|–-]?\s*(?:(?:x|à|á|a|@|\*)\s*)?(?:kr\.?|nok)?\s*"#
        func put(_ m: [String]) -> String {
            let p = m[3].replacingOccurrences(of: " ", with: "")
            let unit = m[2].lowercased().hasPrefix("styk") || m[2].isEmpty ? "stk" : m[2]
            return m[1] + " " + unit + " x " + (Rx.test(#"[,.]\d{2}$"#, p) ? p : p + ",00") + " "
        }
        var t = Rx.replace(#"(?<![\d.,\p{L}])(?:"# + countLabel + #")?(\d{1,4}(?:[.,]\d{1,3})?)\s*("# + unitNames + #")\b\.?"# + join + price + per, in: s) { put($0) }
        t = Rx.replace(#"(?<!\p{L})"# + countLabel + #"(\d{1,4}(?:[.,]\d{1,3})?)()"# + join + price + per, in: t) { put($0) }
        // «Antall: 2 stk» foran resten av raden
        return Rx.replace(#"(?<!\p{L})(?:antall|ant\.?|kvantum)\s*[:.]?\s*(?=\d+\s*(?:"# + unitNames + #")\b)"#, in: t, with: "")
    }

    /// Rad som bare sier hvor mange, eller bare hva én koster.
    static func looseCount(_ s: String) -> (quantity: Double?, unit: String?, price: Ore?)? {
        if let m = Rx.first(#"^\W*(\d{1,4}(?:[.,]\d{1,3})?)\s*(stykker|stykk|stk|st|pk|pak|pakke|rl|rull|sk|sekk|plt|sett|kg|m|lm|m2|m²)\.?\W*$"#, in: s) ?? Rx.first(#"^\W*"# + countLabel + #"(\d{1,4}(?:[.,]\d{1,3})?)\s*("# + unitNames + #")\.?\W*$"#, in: s) ?? Rx.first(#"^\W*"# + countLabel + #"(\d{1,4}(?:[.,]\d{1,3})?)()\W*$"#, in: s),
           let q = Fmt.parseNumber(m[1]), q > 0 { return (q, canonicalUnit(m[2]), nil) }
        let label = #"(?:stykkpris|stk\.?\s?-?pris|enhetspris|pris\s*(?:pr\.?|per|/)\s*(?:enhet|"# + unitNames + #"))\s*:?\s*"#
        let amount = #"(?:kr\.?\s*)?"# + price + #"\s*(?:kr\.?|nok)?"#
        if let m = Rx.first(#"^\W*"# + label + amount + #"\W*$"#, in: s) ?? Rx.first(#"^\W*(?:pris\s*:?\s*)?"# + amount + #"\s*(?:/|pr\.?|per)\s*(?:"# + unitNames + #")\.?\W*$"#, in: s) {
            let p = m[1].replacingOccurrences(of: " ", with: "")
            return (nil, nil, Rx.test(#"[,.]\d{2}$"#, p) ? Self.amount(p) : Int(p.filter(\.isNumber)).map { $0 * 100 })
        }
        return nil
    }

    // MARK: Rader

    /// Setter sammen fragmenter til rader slik de står på papiret.
    static func rows(from fragments: [TextFragment]) -> [TextRow] {
        var out: [TextRow] = []
        for page in Set(fragments.map(\.page)).sorted() {
            let frags = fragments.filter { $0.page == page }.map { f -> TextFragment in
                var g = f; g.text = Spelling.fix(denoise(fixDigits(TextTools.clean(f.text)))); return g
            }.filter { !$0.text.isEmpty }
            guard !frags.isEmpty else { continue }
            let slopes = frags.filter { $0.box.w > 0.15 }.map(\.slope).sorted()
            let slope = slopes.isEmpty ? 0 : slopes[slopes.count / 2]
            func level(_ f: TextFragment) -> Double { f.box.midY - slope * (f.box.x + f.box.w / 2) }
            var pageRows: [TextRow] = []
            for f in frags.sorted(by: { level($0) < level($1) }) {
                let y = level(f)
                if var r = pageRows.last {
                    let h = min(f.box.h, r.fragments.map(\.box.h).min() ?? f.box.h)
                    let overlaps = r.fragments.contains { min($0.box.maxX, f.box.maxX) - max($0.box.x, f.box.x) > 0.5 * min($0.box.w, f.box.w) }
                    if abs(y - r.y) < h * 0.6 && !overlaps {
                        let n = Double(r.fragments.count)
                        r.y = (r.y * n + y) / (n + 1)
                        r.fragments.append(f)
                        pageRows[pageRows.count - 1] = r
                        continue
                    }
                }
                pageRows.append(TextRow(fragments: [f], page: page, y: y))
            }
            for i in pageRows.indices { pageRows[i].fragments.sort { $0.box.x < $1.box.x } }
            // Overlappende bilder av samme lange kvittering: fjern rader som gjentas.
            let k = overlap(out.map(\.text), pageRows.map(\.text))
            out += pageRows.dropFirst(k)
        }
        return out
    }

    private static func overlap(_ a: [String], _ b: [String]) -> Int {
        let limit = min(a.count, b.count)
        guard limit >= 2 else { return 0 }
        let x = a.map { TextTools.normalize($0) }, y = b.map { TextTools.normalize($0) }
        for n in stride(from: limit, through: 2, by: -1) {
            let s = x.suffix(n), p = y.prefix(n)
            let same = zip(s, p).filter { TextTools.distance($0, $1, limit: 2) <= 2 }.count
            if same == n && s.contains(where: { $0.count > 6 }) { return n }
        }
        return 0
    }

    private static func fixDigits(_ s: String) -> String {
        var t = Rx.replace(#"(?<=\d[,.])[oO](?=[\doO]|\b)"#, in: s, with: "0")
        t = Rx.replace(#"(?<=\d)[oO](?=\d|[,.]\d|\b)"#, in: t, with: "0")
        t = Rx.replace(#"(?<=\d),\s(?=\d{2}\b)"#, in: t, with: ",")
        return t
    }

    private static let unitWords = "(?:stk|st|kg|hg|gr|ltr|pk|pak|rl|rull|pos|par|boks|plt|sett|timer|time)"

    /// Fjerner prikker og streker som kommer av støv, bretter og dårlig papir, ikke av skriften.
    static func denoise(_ s: String) -> String {
        var t = String(s.map { "•·●▪■°˙¨\"'`“”„‘~_¤".contains($0) ? " " : $0 })
        t = Rx.replace(#"^[\s.,:;|*!-]+(?=[\p{L}])"#, in: t, with: "")
        t = Rx.replace(#"^[\s.,:;|*!]+(?=[-\d])"#, in: t, with: "")
        // «12.03:2026», «12 03 2026»
        t = Rx.replace(#"(?<!\d)(\d{2})[\s.,:;]{1,2}(\d{2})[\s.,:;]{1,2}(20\d{2})(?!\d)"#, in: t, with: "$1.$2.$3")
        // «592.,90», «592;90», «668:00», «431., 10»
        t = Rx.replace(#"(?<=\d)\s?(?:[.,;:]\s?){2}(?=\d{2}[\s.,:;]*$)"#, in: t, with: ",")
        t = Rx.replace(#"(?<=\d);\s?(?=\d{2}(?!\d))"#, in: t, with: ",")
        t = Rx.replace(#"(?<=\d{3}):(?=\d{2}[\s.,:;]*$)"#, in: t, with: ",")
        // «5. stk x.32,90», «4.STK, à: 329,00», «12 STK a 9,90»
        t = Rx.replace(#"(?<=\d)\s*[.,:;]+\s*(?="# + unitWords + #"\b)"#, in: t, with: " ")
        t = Rx.replace(#"\b("# + unitWords + #")\s*[.,:;]*\s*(x|à|á|a|@|\*)\s*[.,:;]*\s*(?=\d)"#, in: t, with: "$1 $2 ")
        // «12 SIK à 44,90», «5tk x 34,90»
        t = Rx.replace(#"^(\d{1,3})\s?(?!"# + unitWords + #"\b)\p{L}{2,3}\s+(x|à)\s+(?=\d+[,.]\d{2})"#, in: t, with: "$1 stk $2 ")
        t = Rx.replace(#"\b("# + unitWords + #") [aá] (?=\d)"#, in: t, with: "$1 à ")
        t = Rx.replace(#"(?<=\d)\s+x\s*[.,:;]+\s*(?=\d)"#, in: t, with: " x ")
        // «2 stk (29,90)», «2 stk pr 29,90», «2 @ 29,90», «2 stk = 59,80»
        t = Rx.replace(#"^(\d{1,3})\s?(?:"# + unitWords + #"\b\.?\s*(?:\(|-|@|pr\.?\s|per\s)|@)\s*(?:kr\.?\s*)?(\d+[,.]\d{2})\)?$"#, in: t, with: "$1 stk x $2")
        t = Rx.replace(#"^(\d{1,3}\s?"# + unitWords + #"\b\.?)\s*=\s*(?=\d+[,.]\d{2}$)"#, in: t, with: "$1 ")
        t = Rx.replace(#"(?<=\p{L})\*+$"#, in: t, with: "")
        t = Rx.replace(#"(?<=[\d\p{L}%])[\s.,:;|!]+$"#, in: t, with: "")
        t = Rx.replace(#"\s+"#, in: t, with: " ").trimmingCharacters(in: .whitespaces)
        guard t.contains(where: { $0.isLetter || $0.isNumber || $0 == "-" }) else { return "" }
        return fixKeyword(t)
    }

    /// «TOTALI», «SỤM» og «BankAxępt» er ord appen må kjenne igjen selv om en bokstav er feil.
    private static func fixKeyword(_ s: String) -> String {
        let s = Rx.replace(#"^(t[o0]tal)t?\s?nok\b"#, in: s, with: "TOTALT NOK")
        guard let first = s.split(separator: " ").first.map(String.init), first.count >= 3 else { return s }
        let w = first.folding(options: .diacriticInsensitive, locale: nil).lowercased().trimmingCharacters(in: .punctuationCharacters)
        var fixed: String?
        if w == "sum" || w == "5um" || w == "surn" { fixed = "SUM" }
        else if (5...7).contains(w.count), w.hasPrefix("t") || w.hasPrefix("i"), TextTools.distance(w, "total", limit: 1) <= 1 || TextTools.distance(w, "totalt", limit: 1) <= 1 { fixed = w.count == 5 ? "TOTAL" : "TOTALT" }
        else if w.count >= 7, TextTools.distance(w, "bankaxept", limit: 2) <= 2 { fixed = "BankAxept" }
        guard let fixed else { return s }
        return fixed + s.dropFirst(first.count)
    }

    static func amount(_ s: String) -> Ore? {
        var t = s.replacingOccurrences(of: " ", with: "")
        if t.hasSuffix(",-") { t = String(t.dropLast(2)) + ",00" }
        let neg = t.hasPrefix("-")
        t = t.filter { $0.isNumber || $0 == "," || $0 == "." }
        guard t.count >= 3 else { return nil }
        let digits = t.filter(\.isNumber)
        guard let v = Int(digits), v < 1_000_000_000 else { return nil }
        return neg ? -v : v
    }

    // MARK: Hovedinngang

    static func parse(fragments: [TextFragment], now: Date = Date()) -> ParsedReceipt {
        parse(rows: rows(from: fragments), now: now)
    }

    /// For tekst uten posisjoner (tester og innliming).
    static func parse(text: String, now: Date = Date()) -> ParsedReceipt {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var rows: [TextRow] = []
        for (i, l) in lines.enumerated() where !l.trimmingCharacters(in: .whitespaces).isEmpty {
            let total = Double(max(l.count, 48))
            var frags: [TextFragment] = []
            for part in Rx.all(#"\S+(?: \S+)*"#, in: l) {
                let at = l.range(of: part[0]).map { l.distance(from: l.startIndex, to: $0.lowerBound) } ?? 0
                frags.append(TextFragment(text: Spelling.fix(denoise(fixDigits(TextTools.clean(part[0])))),
                                          box: Box(x: Double(at) / total, y: Double(i) / Double(lines.count),
                                                   w: Double(part[0].count) / total, h: 0.8 / Double(lines.count))))
            }
            frags.removeAll { $0.text.isEmpty }
            if !frags.isEmpty { rows.append(TextRow(fragments: frags, page: 0, y: Double(i))) }
        }
        return parse(rows: rows, now: now)
    }

    static func parse(rows: [TextRow], now: Date) -> ParsedReceipt {
        var out = ParsedReceipt()
        out.text = rows.map(\.text).joined(separator: "\n")
        let texts = rows.map(\.text)
        let head = Array(texts.prefix(14))
        let known = Stores.detect(in: head) ?? Stores.detect(in: Array(texts.suffix(6)), shortNames: false)
        out.store = known?.name
        out.storeType = known?.type ?? .annet
        // «Obs» og «BYGG» kan stå på hver sin linje.
        if out.store == "Obs", (head + texts.suffix(6)).contains(where: { Rx.test(#"\bbygg\b"#, $0) }) { out.store = "Obs BYGG"; out.storeType = .byggevare }

        if InvoiceParser.looksLikeInvoice(out.text) {
            InvoiceParser.parse(rows: rows, into: &out, now: now)
        } else {
            let rows = aligned(rows, store: out.storeType)
            out.text = rows.map(\.text).joined(separator: "\n")
            var checks: [UUID: Double] = [:], lost = 0
            let (lines, end) = items(rows, store: out.storeType, checks: &checks, lost: &lost)
            out.lines = lines
            out.total = findTotal(rows, lineSum: out.lineSum, from: end)
            repair(&out)
            out.unclear = unclearQuantities(rows, lines: out.lines, end: end, store: out.storeType)
            // Antall × pris blir noe annet enn beløpet, og summen beviser det heller ikke: spør.
            if !out.exact { for l in out.lines { if let e = checks[l.id], !agrees(l, e) { out.unclear.insert(l.id) } } }
            out.priceless = priceless(rows, lines: out.lines, end: end)
            out.date = findDate(texts, now: now)
        }
        out.vat = findVAT(texts, total: out.total)
        if out.store == nil {
            // Navnet står over varene, så ingen varelinje kan bli butikk.
            let top = out.kind == .receipt ? head.firstIndex { !Rx.all(money, in: $0).isEmpty } ?? head.count : head.count
            out.store = guessStore(Array(head.prefix(top)))
        }
        if out.store == "Obs", Catalog.storeType(fromGroups: out.lines.compactMap { Catalog.classify($0.name) }) == .byggevare { out.store = "Obs BYGG"; out.storeType = .byggevare }
        if known == nil {
            let groups = out.lines.compactMap { Catalog.classify($0.name) }
            out.storeType = out.kind == .invoice && groups.isEmpty ? .tjeneste : Catalog.storeType(fromGroups: groups)
        }
        return out
    }

    // MARK: Varelinjer

    struct Item {
        var name = ""
        var quantity: Double?
        var unit: String?
        var price: Ore?
        var total: Ore?
        var ean: String?
    }

    /// Deler en rad i navn, mengde, enhetspris og sum.
    static func item(from row: String, invoice: Bool = false, store: StoreType = .annet) -> Item {
        var it = Item()
        var s = spellOut(row)
        if let m = Rx.first(#"(?<!\d)(\d{12,14}|\d{8})(?!\d|[,.]\d)"#, in: s) {
            it.ean = m[1]
            s = s.replacingOccurrences(of: m[1], with: "  ")
        }
        s = Rx.replace(#"^\s*(?:art\.?|vare\.?|varenr\.?)?\s*\d{4,7}\s+(?=\S*[a-zæøå])"#, in: s, with: "")
        // Varenummer foran navnet («19-5522 Avløpsrør», «0026385012 BILLY»)
        s = Rx.replace(#"^\s*(?:\d{2,3}-\d{3,4}|\d{8,14})\s+(?=\S*[a-zæøå])"#, in: s, with: "")
        s = Rx.replace(#"\s*(?:kr\.?|nok)\s*$"#, in: s, with: "")
        // «19,90-» betyr minus 19,90
        // Men i «4 STK à 99,90  399,60-» er streken bare smuss.
        let counted = Rx.test(#"(?:stk|st|pk)\s*"# + times + #"\s*\d"#, s) && !Rx.test(discountWords + "|retur", s)
        s = Rx.replace(#"(\d+(?:[ .]\d{3})*[,.]\d{2})\s?-\s*$"#, in: s, with: counted ? "$1" : "-$1")
        s = Rx.replace(#"([,.]\d{2})\s+[a-zæøå*]\s*$"#, in: s, with: "$1")

        // «2 x 16,45», «0,845 kg x 24,90 kr/kg», «4 STK x 249,00  996,00»
        let qp = #"(?<![\d.,x])(\d+(?:[.,]\d+)?)\s*("# + units + #")?\.?\s*"# + times + #"\s*(?:kr\.?\s*)?"# + money
            + #"(?!\s?(?:l|cl|ml|kg|mm|cm)\b)(?:\s*(?:kr|nok))?(?:\s*(?:/|pr\.?)\s*("# + units + #"))?"#
        let pq = money + #"\s*(?:kr)?\s*"# + times + #"\s*(\d+(?:[.,]\d+)?)\s*("# + units + #")?(?![\d.,])"#
        if let m = Rx.first(qp, in: s), let q = Fmt.parseNumber(m[1]), q > 0, let p = amount(m[3]) {
            let r = (s as NSString).range(of: m[0])
            let after = (s as NSString).substring(from: r.location + r.length)
            it.quantity = q; it.price = p
            it.unit = canonicalUnit(m[2].isEmpty ? m[4] : m[2])
            s = (s as NSString).substring(to: r.location)
            if let t = Rx.all(money, in: after).last.flatMap({ amount($0[1]) }) { it.total = t }
            else if let m2 = Rx.first(money + #"\s*$"#, in: s), let t = amount(m2[1]) {
                // «VARE 32,90 2 x 16,45»
                if near(Double(t), q * Double(p)) { it.total = t; s = cut(s, m2[0]) }
            }
            if it.total == nil && Rx.test(#"[a-zæøå]{2}"#, after) && s.trimmingCharacters(in: .whitespaces).isEmpty {
                s = after
            }
        } else if let m = Rx.first(pq, in: s), let p = amount(m[1]), let q = Fmt.parseNumber(m[2]), q > 0 {
            let r = (s as NSString).range(of: m[0])
            let after = (s as NSString).substring(from: r.location + r.length)
            it.quantity = q; it.price = p; it.unit = canonicalUnit(m[3])
            it.total = Rx.all(money, in: after).last.flatMap { amount($0[1]) }
            s = (s as NSString).substring(to: r.location)
        } else if let m = Rx.first(money + #"\s*$"#, in: s), let t = amount(m[1]) {
            it.total = t
            s = cut(s, m[0])
            s = stripVAT(s)
            // Kolonner: antall, enhet, enhetspris (og eventuelt rabatt- eller mva-beløp) før sum.
            let col = #"(?<![\d.,])(\d+(?:[.,]\d+)?)\s*("# + units + #")?\.?\s+(?:kr\s*)?"# + money + #"\s*(?:kr)?\s*(?:\d{1,2}(?:[.,]\d+)?\s?%?)?\s*$"#
            if let c = Rx.first(col, in: s), let q = Fmt.parseNumber(c[1]), let p = amount(c[3]), q > 0,
               near(q * Double(p), Double(t)) || near(q * Double(p) * 1.25, Double(t)) || near(q * Double(p) * 1.15, Double(t))
                || (!c[2].isEmpty && invoice && q * Double(p) >= Double(t) * 0.4 && q * Double(p) <= Double(t) * 2.5) {
                it.quantity = q; it.price = p; it.unit = canonicalUnit(c[2])
                s = cut(s, c[0])
            } else if let c = Rx.first(money + #"\s*$"#, in: s), let p = amount(c[1]), p > 0 {
                // Bare enhetspris og sum: regn ut antallet hvis det går opp.
                let q = Double(t) / Double(p)
                if q >= 1, abs(q.rounded() - q) < 0.002 { it.quantity = q.rounded(); it.price = p; s = cut(s, c[0]) }
            } else if let c = Rx.first(#"\s{2,}(\d{1,4}(?:[.,]\d+)?)\s*("# + units + #")\.?\s*$"#, in: s),
                      let q = Fmt.parseNumber(c[1]), q > 0 {
                it.quantity = q; it.unit = canonicalUnit(c[2]); s = cut(s, c[0])
            }
        }
        s = stripVAT(s)
        if it.quantity == nil {
            if let m = Rx.first(#"^\s*(\d{1,3})\s?(?:x|stk\.?)\s+(?=[a-zæøå])"#, in: s), let q = Double(m[1]), q > 0 {
                it.quantity = q; s = String(s.dropFirst(m[0].count))
            } else if store == .servering, let m = Rx.first(#"^\s*(\d{1,2})\s+(?=[a-zæøå]{2})"#, in: s), let q = Double(m[1]), q > 0 {
                it.quantity = q; s = String(s.dropFirst(m[0].count))
            }
        }
        // «POTET 2STK 59,80», «2 POTET 59,80», «POTET X2 59,80»: kan også være pakningen. Prisen avgjør, for 59,80 er 2 x 29,90.
        if it.quantity == nil, !invoice, let t = it.total,
           let m = Rx.first(#"\s(\d{1,2})\s?(?:stk|st)\.?\s*$"#, in: s) ?? Rx.first(#"\sx\s?(\d{1,2})\s*$"#, in: s) ?? Rx.first(#"^\s*(\d{1,2})\s+(?=[a-zæøå]{3})"#, in: s), let q = Double(m[1]), likelyCounts(t).contains(q) {
            it.quantity = q; s = s.replacingOccurrences(of: m[0], with: " ")
        }
        it.name = Rx.replace(#"\s+"#, in: s, with: " ").trimmingCharacters(in: CharacterSet(charactersIn: " *-.,:;#=|"))
        return it
    }

    private static func cut(_ s: String, _ tail: String) -> String {
        guard let r = s.range(of: tail, options: .backwards) else { return s }
        return String(s[..<r.lowerBound])
    }

    /// Fjerner mva-satsen på slutten («15%»), men beholder fettprosenten i «RØMME 35%».
    private static func stripVAT(_ s: String) -> String {
        Rx.replace(#"\s+(?:mva\s*)?(?:0|12|15|25)(?:[,.]0{1,2})?\s?%[\s•·.,:*'-]*$"#, in: s, with: "")
    }

    /// Like nok, med rom for øreavrunding.
    static func near(_ a: Double, _ b: Double) -> Bool { b != 0 && abs(a - b) <= max(6, abs(b) * 0.004) }

    static func canonicalUnit(_ u: String) -> String? {
        switch u.lowercased() {
        case "": return nil
        case "st", "stk", "an", "stykk", "stykker": return "stk"
        case "kilo", "kg": return "kg"
        case "g", "gr": return "g"
        case "l", "ltr", "liter": return "l"
        case "lm", "lpm", "m": return "m"
        case "m2", "m²": return "m²"
        case "pk", "pak", "pakke": return "pk"
        case "rl", "rull": return "rull"
        case "sk", "sekk": return "sekk"
        case "ps", "pos": return "pose"
        case "bx", "boks", "spn": return "boks"
        case "pl", "plt": return "plate"
        case "set", "sett": return "sett"
        case "time", "timer": return "timer"
        case "dag", "dager": return "dager"
        case "kwh": return "kWh"
        default: return u.lowercased()
        }
    }

    static func hasName(_ s: String) -> Bool { Rx.test(#"[a-zæøåéü]{2,}"#, s) }

    /// Går gjennom radene ovenfra og bygger varelinjer. Returnerer også raden der varene slutter.
    static func items(_ rows: [TextRow], store: StoreType, invoice: Bool = false, start: Int = 0) -> ([ReceiptLine], Int) {
        var checks: [UUID: Double] = [:], lost = 0
        return items(rows, store: store, invoice: invoice, start: start, checks: &checks, lost: &lost)
    }

    /// `checks` er antall × pris for hver vare der det står. `lost` er rader med antall som ikke passet til noen vare.
    static func items(_ rows: [TextRow], store: StoreType, invoice: Bool = false, start: Int = 0, checks: inout [UUID: Double], lost: inout Int) -> ([ReceiptLine], Int) {
        var lines: [ReceiptLine] = []
        var detailed = false
        var pending: (name: String, ean: String?, row: TextRow)?
        /// Navnene som er sett siden forrige vare. Det siste er ikke alltid det riktige.
        var seen: [(name: String, ean: String?, row: TextRow)] = []
        /// Antall og stykkpris som står på hver sin rad.
        var loose: (quantity: Double?, unit: String?, price: Ore?) = (nil, nil, nil)
        /// Varer der det er usikkert om beløpet gjelder én eller alle. Summen avgjør.
        var unsure: Set<UUID> = []
        /// «POTET 2 x 59,80»: beløpet kan være summen og ikke stykkprisen.
        var maybeSum: [(id: UUID, sum: Ore)] = []
        var positiveDiscounts: [(line: Int, amount: Ore)] = []
        var end = rows.count

        func add(_ it: Item, name: String, ean: String?, total: Ore, row: TextRow, from first: TextRow? = nil) {
            var line = ReceiptLine(raw: name, name: TextTools.pretty(name), total: total)
            line.quantity = it.quantity ?? 1
            line.unit = it.unit ?? "stk"
            line.ean = ean
            line.page = row.page
            line.box = first.map { $0.page == row.page ? $0.box.union(row.box) : row.box } ?? row.box
            line.isDeposit = Rx.test(#"^(\+?\s?pant\b|flaskepant|panteretur|pantretur|flaskeretur|retur pant)|\bpant$"#, name)
            lines.append(line)
            if let q = it.quantity, let p = it.price { checks[line.id] = q * Double(p) }
            detailed = it.quantity != nil
            pending = nil; seen = []; loose = (nil, nil, nil)
        }
        /// Velger det navnet som ligner mest på en vare.
        func bestName() -> (name: String, ean: String?, row: TextRow)? {
            guard let last = pending, seen.count > 1, store != .dagligvare, Catalog.classify(last.name, store: store) == nil else { return pending }
            return seen.dropLast().suffix(4).last { $0.name.contains(" ") && Catalog.classify($0.name, store: store) != nil } ?? last
        }
        func grow(_ i: Int, _ row: TextRow) { if let b = lines[i].box, lines[i].page == row.page { lines[i].box = b.union(row.box) } }
        /// Bruker antall og stykkpris fra egne rader når begge er kjent.
        func useLoose(_ row: TextRow) {
            guard let q = loose.quantity else { return }
            if let p = loose.price {
                let sum = Int((q * Double(p)).rounded())
                if let n = bestName() { add(Item(quantity: q, unit: loose.unit), name: n.name, ean: n.ean, total: sum, row: row, from: n.row) }
                else if let last = lines.indices.last, !detailed || unsure.contains(lines[last].id) {
                    lines[last].quantity = q; lines[last].unit = loose.unit ?? "stk"
                    if p == lines[last].total + lines[last].discount, q > 1 { lines[last].total = sum - lines[last].discount }
                    unsure.remove(lines[last].id); detailed = true; grow(last, row)
                }
                loose = (nil, nil, nil)
            } else if pending == nil, let last = lines.indices.last, !detailed {
                lines[last].quantity = q; lines[last].unit = loose.unit ?? "stk"
                if q > 1 { unsure.insert(lines[last].id) }
                detailed = true; grow(last, row)
            }
        }

        for (i, row) in rows.enumerated() where i >= start {
            let raw = row.text
            let low = TextTools.clean(raw).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " *=:-_"))
            if low.isEmpty { continue }
            if !invoice, let c = looseCount(low) {
                if let q = c.quantity { loose.quantity = q; loose.unit = c.unit }
                if let p = c.price { loose.price = p }
                useLoose(row)
                continue
            }
            // «Sum 980,00» under varen, der den virkelige summen kommer lenger ned
            if !invoice, let m = Rx.first(#"^(?:sum|totalt?|beløp|linjesum|delsum)\s*:?\s*(?:kr\.?\s*)?"# + money + #"\s*(?:kr\.?|nok)?$"#, in: low), let t = amount(m[1]),
               let last = lines.last, detailed, pending == nil, near(Double(last.total), Double(t)),
               rows.dropFirst(i + 1).contains(where: { Rx.test(totalWords, $0.text) && !Rx.test(notTotal, $0.text) && (Rx.all(money, in: $0.text).last.flatMap { amount($0[1]) } ?? 0) > t }) { continue }
            if Rx.test(subtotalWords, low) { pending = nil; continue }
            if Rx.test(totalWords, low), !Rx.test(#"^(beløp|kjøp|tot)\b"#, low) || !lines.isEmpty {
                let isHeader = Rx.all(money, in: raw).isEmpty && lines.isEmpty
                if !isHeader && !(Rx.test(notTotal, low) && lines.isEmpty) { end = i; break }
                continue
            }
            if Rx.test(payWords + #"[\s:.*]*(?:nok|kr)?\s*-?[\d., ]+$"#, low) {
                if lines.isEmpty { continue }   // En betaling er aldri en vare.
                end = i; break
            }
            if Rx.test(#"^mva\b|mva-grunnlag|mva%|herav mva"#, low) {
                if lines.isEmpty { continue }
                end = i; break
            }
            if !invoice && Rx.test(datePattern, raw) && !Rx.test(money + #"\s*$"#, Rx.replace(datePattern, in: raw, with: "")) { continue }
            if Rx.test(ignoreWords, low) || Rx.test(priceInfo, low) { continue }
            if invoice && Rx.test(#"^(netto|nettobeløp|nettosum|grunnlag|ordresum|avgiftsfritt|avgiftspliktig|sum eks|kontonummer|kid\b)"#, low) {
                if lines.isEmpty { continue }
                end = i; break
            }
            if lines.isEmpty && Rx.all(money, in: raw).isEmpty && Stores.detect(in: [raw]) != nil { pending = nil; continue }
            if Rx.test(#"\b\d{4}\s+[a-zæøå]{2,}\s*$"#, low) && Rx.all(money, in: raw).isEmpty && lines.isEmpty { continue }

            var it = item(from: raw, invoice: invoice, store: store)
            if !invoice, isInfo(low) {
                // Beløpet på raden hører til varen over, ikke til beskjeden.
                guard it.total != nil || it.price != nil else { continue }
                it.name = ""
            }
            let isDepositReturn = Rx.test(#"(pant|flaske)\s?-?(e?retur)|retur pant"#, low)

            // Rabatt på forrige vare
            if !isDepositReturn, let t = it.total, !lines.isEmpty, it.quantity == nil || t < 0,
               t < 0 || (Rx.test(discountWords, low) && Catalog.classify(it.name) == nil) {
                let cutBy = abs(t)
                let last = lines.count - 1
                if cutBy <= lines[last].total && !lines[last].isDeposit {
                    lines[last].total -= cutBy
                    lines[last].discount += cutBy
                    if t > 0 { positiveDiscounts.append((last, cutBy)) }
                    if let b = lines[last].box, lines[last].page == row.page { lines[last].box = b.union(row.box) }
                } else {
                    add(Item(), name: hasName(it.name) ? it.name : "Rabatt", ean: nil, total: -cutBy, row: row)
                }
                continue
            }
            if it.total == nil && Rx.test(#"rabatt|avslag|^-?\s?\d{1,2}\s?%$"#, low) { continue }

            if hasName(it.name) && !(onlyAmounts(it.name) && (pending != nil || !lines.isEmpty)) {
                if let t = it.total {
                    add(it, name: it.name, ean: it.ean, total: t, row: row)
                    detailed = it.quantity != nil
                } else if let q = it.quantity, let p = it.price {
                    add(it, name: it.name, ean: it.ean, total: Int((q * Double(p)).rounded()), row: row)
                    if let id = lines.last?.id { maybeSum.append((id, p)) }
                } else {
                    pending = (it.name, it.ean, row); seen.append(pending!); loose = (nil, nil, nil)
                }
                continue
            }
            // Rad uten navn: mengde, pris eller strekkode som hører til en annen rad.
            let bare = Rx.first(#"^\W*(\d{1,4})\s*("# + units + #")\.?\s+(?:kr\.?\s*)?"# + money + #"\s*(?:kr\.?|nok)?\s*$"#, in: spellOut(raw))
            if let p = bestName() {
                if it.quantity == nil, let t = it.total {
                    // «2 stk 149,00» uten gangetegn, eller antallet på raden over
                    if let bare, let q = Double(bare[1]) { it.quantity = q; it.unit = canonicalUnit(bare[2]) } else if let q = loose.quantity { it.quantity = q; it.unit = loose.unit }
                    add(it, name: p.name, ean: it.ean ?? p.ean, total: t, row: row, from: p.row)
                    if (it.quantity ?? 1) > 1, let id = lines.last?.id { unsure.insert(id) }
                } else if let t = it.total ?? it.price.flatMap({ pr in it.quantity.map { Int(($0 * Double(pr)).rounded()) } }) {
                    add(it, name: p.name, ean: it.ean ?? p.ean, total: t, row: row, from: p.row)
                } else if it.ean != nil {
                    pending?.ean = it.ean
                }
            } else if let last = lines.indices.last, it.price == nil, !detailed, let m = bare,
                      let q = Double(m[1]), q > 1, let t = amount(m[3]), near(q * Double(lines[last].total + lines[last].discount), Double(t)) || near(q * Double(t), Double(lines[last].total + lines[last].discount)) {
                // Enhetspris på raden over, mengde og sum her: «GIPSPLATE 119,00 / 8 STK 952,00»
                lines[last].quantity = q; lines[last].unit = canonicalUnit(m[2]) ?? "stk"; lines[last].total = max(t, lines[last].total); detailed = true
                if let b = lines[last].box, lines[last].page == row.page { lines[last].box = b.union(row.box) }
            } else if let last = lines.indices.last, it.price == nil, !detailed, let m = bare, let q = Double(m[1]), q > 1, amount(m[3]) == lines[last].total + lines[last].discount {
                // «2 stk 59,80» under en vare til 59,80. Summen avgjør om det er prisen for én eller alle.
                lines[last].quantity = q; lines[last].unit = canonicalUnit(m[2]) ?? "stk"; unsure.insert(lines[last].id); detailed = true; grow(last, row)
            } else if let last = lines.indices.last {
                if let q = it.quantity, let p = it.price, !detailed {
                    let sum = q * Double(p)
                    let gross = lines[last].total + lines[last].discount
                    checks[lines[last].id] = sum
                    if near(sum, Double(gross)) || (it.total != nil && it.total == gross) {
                        lines[last].quantity = q; lines[last].unit = it.unit ?? "stk"; detailed = true
                    } else if let t = it.total, near(sum, Double(t)) || p == gross {
                        lines[last].total = t; lines[last].quantity = q; lines[last].unit = it.unit ?? "stk"; detailed = true
                    } else if p == gross && it.total == nil {
                        lines[last].total = Int(sum.rounded()); lines[last].quantity = q; lines[last].unit = it.unit ?? "stk"; detailed = true
                    } else if q > 1, spellOut(raw) != raw, Double(p) <= Double(gross) * 1.01 {
                        // Antallet står tydelig, selv om rabatt eller mva gjør at regnestykket ikke går helt opp.
                        lines[last].quantity = q; lines[last].unit = it.unit ?? "stk"; detailed = true
                    } else { continue }
                    if let b = lines[last].box, lines[last].page == row.page { lines[last].box = b.union(row.box) }
                }
                else if let q = it.quantity, let p = it.price, detailed, !near(q * Double(p), Double(lines[last].total + lines[last].discount)) { lost += 1 }
                if let e = it.ean, lines[last].ean == nil { lines[last].ean = e }
            }
        }
        // «Rabatt 10,00» uten minus kan være ren informasjon. Totalen avgjør.
        if !positiveDiscounts.isEmpty, end < rows.count {
            let target = findTotal(rows, lineSum: lines.reduce(0) { $0 + $1.total }, from: end)
            let sum = lines.reduce(0) { $0 + $1.total }
            let extra = positiveDiscounts.reduce(0) { $0 + $1.amount }
            if let target, abs(sum - target) > 100, abs(sum + extra - target) <= 100 {
                for d in positiveDiscounts { lines[d.line].total += d.amount; lines[d.line].discount -= d.amount }
            }
        }
        for m in maybeSum where end < rows.count {
            guard let i = lines.firstIndex(where: { $0.id == m.id }), let target = findTotal(rows, lineSum: 0, from: end) else { continue }
            let sum = lines.reduce(0) { $0 + $1.total }
            if abs(sum - target) > 50, abs(sum - lines[i].total + m.sum - target) <= 50 { lines[i].total = m.sum; checks[m.id] = nil }
        }
        // Gjelder «149,00» én eller alle? Bare ett av svarene gir summen på kvitteringen.
        let open = lines.indices.filter { unsure.contains(lines[$0].id) }
        if !open.isEmpty, end < rows.count, let target = findTotal(rows, lineSum: 0, from: end) {
            let sum = lines.reduce(0) { $0 + $1.total }
            let extra = open.map { Int((Double(lines[$0].total) * (lines[$0].quantity - 1)).rounded()) }
            if abs(sum - target) > 50, let mask = (1..<(1 << min(open.count, 12))).first(where: { m in
                abs(sum + extra.indices.filter { $0 < 12 && m >> $0 & 1 == 1 }.reduce(0) { $0 + extra[$1] } - target) <= 50 }) {
                for (k, i) in open.enumerated() where k < 12 && mask >> k & 1 == 1 { lines[i].total += extra[k] }
            }
        }
        return (lines, end)
    }

    /// Rader som ligner «5 stk x 32,90», men som ikke lot seg lese. Da er antallet på varen over usikkert.
    private static func unclearQuantities(_ rows: [TextRow], lines: [ReceiptLine], end: Int, store: StoreType) -> Set<UUID> {
        var out: Set<UUID> = []
        for (i, r) in rows.enumerated() where i < end {
            guard Rx.test(#"^\W*\d{1,3}\W*\p{L}{0,4}\W*[xàáa@*]\W*\d"#, r.text) || Rx.test(#"\bstk\b\W*\S?\W*\d"#, r.text) else { continue }
            let b = r.box
            if lines.contains(where: { l in l.page == r.page && l.box.map { $0.y - 0.0005 <= b.midY && $0.maxY + 0.0005 >= b.midY } ?? false }) { continue }
            if let above = lines.last(where: { l in l.page == r.page && (l.box?.midY ?? 1) < b.midY }) { out.insert(above.id) }
        }
        // Raden med antall kan være helt borte. Det merkes bare på kvitteringer der andre varer har slike rader.
        // I dagligvarebutikken er 59,80 nesten alltid to av noe, også når det er den eneste.
        guard store == .dagligvare || lines.contains(where: { $0.quantity > 1 }) else { return out }
        let single = lines.filter { $0.quantity == 1 && $0.unit == "stk" && !$0.isDeposit && $0.total > 0 }
        for l in single where l.discount == 0 && !likelyCounts(l.total).isEmpty { out.insert(l.id) }
        guard lines.contains(where: { $0.quantity > 1 }) else { return out }
        let steps = rows.prefix(end).indices.dropFirst().filter { rows[$0].page == rows[$0 - 1].page }.map { ($0, rows[$0].box.midY - rows[$0 - 1].box.midY) }
        if steps.count >= 4 {
            let normal = steps.map(\.1).sorted()[steps.count / 2]
            // Mange store mellomrom er bare måten kvitteringen er laget på.
            let holes = steps.filter { $0.1 > normal * 1.75 }
            if holes.count <= 2 { for (i, _) in holes {
                let b = rows[i - 1].box
                if let l = single.last(where: { l in l.page == rows[i].page && l.box.map { $0.y <= b.midY && $0.maxY >= b.midY } ?? false }) { out.insert(l.id) }
            } }
        }
        return out
    }

    /// Butikkpriser slutter nesten alltid på 90, 50 eller 00 øre. 449,10 for én vare er derfor trolig 9 x 49,90.
    static func likelyCounts(_ total: Ore) -> [Double] {
        guard total > 1000, ![0, 50, 90, 95, 99].contains(total % 100) else { return [] }
        return (2...24).filter { total % $0 == 0 && total / $0 >= 500 && total / $0 % 100 == 90 }.map(Double.init)
    }

    private static func priceless(_ rows: [TextRow], lines: [ReceiptLine], end: Int) -> [String] {
        guard let first = lines.compactMap(\.box?.y).min(), let page = lines.first?.page else { return [] }
        return rows.prefix(end).compactMap { r in
            let b = r.box
            guard r.page > page || b.midY > first, !lines.contains(where: { l in l.page == r.page && l.box.map { $0.y <= b.midY && $0.maxY >= b.midY } ?? false }) else { return nil }
            let low = r.text.lowercased()
            guard !Rx.test(ignoreWords, low), !Rx.test(priceInfo, low), !Rx.test(payWords, low), !Rx.test(discountWords, low), !Rx.test(subtotalWords, low), !Rx.test(datePattern, r.text) else { return nil }
            // Uten resten av en uleselig pris på slutten.
            let name = stripVAT(Rx.replace(#"\s{2,}[\d\s.,:]*$"#, in: r.text, with: "")).trimmingCharacters(in: .whitespaces)
            return name.filter(\.isLetter).count >= 4 && !onlyAmounts(name) ? TextTools.pretty(name) : nil
        }
    }

    /// Er teksten bare mengde og pris, uten varenavn? For eksempel «9 stk à».
    static func onlyAmounts(_ s: String) -> Bool {
        !hasName(Rx.replace(#"(?<!\p{L})(?:"# + units + #"|x|à|á|a|kr|nok)(?!\p{L})"#, in: s, with: " "))
    }

    // MARK: Sum, dato, mva og butikk

    static func findTotal(_ rows: [TextRow], lineSum: Ore, from: Int) -> Ore? {
        var found: [(Ore, Int)] = []
        for i in rows.indices where i >= max(0, from - 1) || from >= rows.count {
            let low = rows[i].text.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: " *=:-_"))
            var rank = 0
            if Rx.test(#"(å betale|til betaling)"#, low) { rank = 4 }
            else if Rx.test(totalWords, low) { rank = 3 }
            else if Rx.test(payWords, low) { rank = 2 }
            if rank == 0 || Rx.test(notTotal, low) || Rx.test(subtotalWords, low) { continue }
            var values = Rx.all(money, in: rows[i].text).compactMap { amount($0[1]) }
            if values.isEmpty, i + 1 < rows.count, !hasName(rows[i + 1].text) {
                values = Rx.all(money, in: rows[i + 1].text).compactMap { amount($0[1]) }
            }
            if values.isEmpty, let m = Rx.first(#"(?<![\d.,])(\d{1,6})\s*(?:kr|nok|,-)?\s*$"#, in: rows[i].text), let k = Int(m[1]), rank >= 3,
               !Rx.test(#"varer|stk|artikler"#, low) { values = [k * 100] }
            if let v = values.last, v > 0 { found.append((v, rank)) }
        }
        if lineSum > 0, let exact = found.first(where: { abs($0.0 - lineSum) <= 50 }) {
            // Avrundet kontantbeløp: bruk det som faktisk ble betalt hvis det finnes.
            return exact.0
        }
        if let top = found.max(by: { $0.1 < $1.1 }) { return found.first { $0.1 == top.1 }?.0 }
        return lineSum > 0 ? lineSum : nil
    }

    /// Prøver små rettelser når varene ikke stemmer med summen.
    private static func repair(_ r: inout ParsedReceipt) {
        guard let total = r.total, !r.lines.isEmpty, abs(r.lineSum - total) > 100 else { return }
        let diff = r.lineSum - total
        // «BOLT 10 199,00» lest som 10 199 kroner.
        for i in r.lines.indices where r.lines[i].total >= 100_000 {
            let small = r.lines[i].total % 100_000
            if small > 0 && abs(r.lines[i].total - small - diff) <= 100 {
                r.lines[i].quantity = Double(r.lines[i].total / 100_000)
                r.lines[i].total = small
                return
            }
        }
        // En rad som ikke er en vare (for eksempel «Medlemspris») har akkurat differansen som beløp.
        let extra = r.lines.indices.filter { abs(r.lines[$0].total - diff) <= 1 && diff > 0 }
        if extra.count == 1, Catalog.classify(r.lines[extra[0]].name) == nil, r.lines.count > 1 { r.lines.remove(at: extra[0]) }
    }

    static func dates(in s: String) -> [Date] {
        var out: [Date] = []
        func make(_ d: Int, _ m: Int, _ y: Int) {
            let year = y < 100 ? 2000 + y : y
            guard (1...12).contains(m), (1...31).contains(d), (2000...2099).contains(year) else { return }
            var c = DateComponents(); c.year = year; c.month = m; c.day = d; c.hour = 12
            if let date = Fmt.calendar.date(from: c), Fmt.calendar.component(.day, from: date) == d { out.append(date) }
        }
        for m in Rx.all(#"(?<!\d)(20\d{2})-(\d{2})-(\d{2})(?!\d)"#, in: s) { make(Int(m[3])!, Int(m[2])!, Int(m[1])!) }
        for m in Rx.all(datePattern, in: s) { make(Int(m[1])!, Int(m[2])!, Int(m[3])!) }
        for m in Rx.all(#"(?<!\d)(\d{1,2})\.?\s?(jan|feb|mar|apr|mai|jun|jul|aug|sep|okt|nov|des)[a-z]*\.?\s?(20\d{2}|\d{2})(?!\d)"#, in: s) {
            let i = Fmt.months.firstIndex { $0.hasPrefix(m[2].lowercased()) } ?? 0
            make(Int(m[1])!, i + 1, Int(m[3])!)
        }
        return out
    }

    static func findDate(_ texts: [String], now: Date) -> Date? {
        var best: (Date, Int)?
        let limit = now.addingTimeInterval(36 * 3600)
        for t in texts {
            for d in dates(in: t) where d <= limit {
                var s = 1
                if Rx.test(#"\d{1,2}[:.]\d{2}(?::\d{2})?\b"#, Rx.replace(datePattern, in: t, with: "")) { s += 2 }
                if Rx.test(#"dato|kvittering|kjøpt|salg"#, t) { s += 2 }
                if Rx.test(#"bytte|retur|frist|gyldig|født|utløp|garanti|best før"#, t) { s -= 3 }
                if now.timeIntervalSince(d) > 86400 * 365 * 8 { s -= 2 }
                if best == nil || s > best!.1 { best = (d, s) }
            }
        }
        return best?.0
    }

    static func findVAT(_ texts: [String], total: Ore?) -> Ore? {
        // Egne rader for mva med ett beløp («Mva 1 083,38», «MVA 15% 20,00»).
        var own: [String: Ore] = [:]
        for t in texts where Rx.test(#"^\W*(herav|hvorav|sum)?\s*mva\b"#, t) {
            let v = Rx.all(money, in: t).compactMap { amount($0[1]) }
            if v.count == 1, v[0] > 0 { own[Rx.first(#"(\d{2})\s?%"#, in: t)?[1] ?? "alt"] = v[0] }
        }
        let ownSum = own["alt"] ?? own.values.reduce(0, +)
        if ownSum > 0, let total, Double(ownSum) <= Double(total) * 0.2001 { return ownSum }
        var sum = 0
        var seen: Set<String> = []
        for t in texts {
            guard let p = Rx.first(#"(?<![\d.,])(12|15|25)(?:[,.]0{1,2})?\s?%?"#, in: t), let rate = Double(p[1]) else { continue }
            let rest = t.replacingOccurrences(of: p[0], with: " ")
            let v = Rx.all(money, in: rest).compactMap { amount($0[1]) }.filter { $0 > 0 }
            guard v.count >= 2 else { continue }
            outer: for a in v {
                for b in v where a != b && abs(Double(a) * rate / 100 - Double(b)) <= max(2, Double(b) * 0.01) {
                    let key = "\(p[1])-\(b)"
                    if a + b <= (total ?? Int.max - 1) + 100 && !seen.contains(key) { seen.insert(key); sum += b }
                    break outer
                }
            }
        }
        if sum > 0 { return sum }
        for t in texts where Rx.test(#"(herav|inkl\.?|hvorav|sum|total)?\s*mva"#, t) && !Rx.test(#"ekskl|eks\."#, t) {
            if let v = Rx.all(money, in: t).last.flatMap({ amount($0[1]) }), v > 0, let total, Double(v) <= Double(total) * 0.2001 { return v }
        }
        return nil
    }

    static func guessStore(_ head: [String]) -> String? {
        let parts = head.flatMap { $0.components(separatedBy: "  ") }.map { $0.trimmingCharacters(in: .whitespaces) }
        let company = parts.first { Rx.test(#"[a-zæøå].*\s(as|asa|enk|ans|da|sa)$"#, $0) && !Rx.test(#"\d{4}"#, $0) }
        for t in (company.map { [$0] } ?? []) + parts {
            let low = t.lowercased()
            if Rx.test(ignoreWords, low) && t != company { continue }
            let letters = t.filter(\.isLetter).count
            if letters < 3 || Rx.test(datePattern, t) || Rx.test(money, t) || Rx.test(#"\b\d{4}\s+[a-zæøå]+"#, low) { continue }
            if Rx.test(#"(faktura|kvittering|beskrivelse|antall|side \d|gata|gaten|veien|vegen|gate \d|vei \d|postboks|bilag|\bdato|\bkid\b|org\.?\s?nr)"#, low) { continue }
            let name = Rx.replace(#"\s+"#, in: t, with: " ")
            return name == name.uppercased() && name.count > 4 ? name.lowercased().split(separator: " ").map { w in
                w == "as" ? "AS" : String(w).capitalizedFirst }.joined(separator: " ") : name
        }
        return nil
    }
}
