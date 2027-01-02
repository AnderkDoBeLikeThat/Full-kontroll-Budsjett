import Foundation

enum TextTools {
    /// Kyrilliske og andre tegn som tekstgjenkjenningen av og til forveksler med latinske.
    private static let lookalikes: [Character: Character] = [
        "А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O", "Р": "P", "С": "C", "Т": "T",
        "Х": "X", "У": "Y", "І": "I", "Ѕ": "S", "Ј": "J", "а": "a", "е": "e", "о": "o", "р": "p", "с": "c",
        "х": "x", "у": "y", "і": "i", "ѕ": "s", "ј": "j", "Ö": "Ø", "ö": "ø", "Ä": "Æ", "ä": "æ",
        "−": "-", "–": "-", "—": "-", "×": "x", "✕": "x", "\u{00A0}": " ", "‚": ",", "’": "'", "´": "'"
    ]

    static func clean(_ s: String) -> String {
        var out = String(s.map { lookalikes[$0] ?? $0 })
        out = Rx.replace(#"(?<=\d)[łŁ|]+(?=\s|$)"#, in: out, with: "")
        return Rx.replace(#"\s+"#, in: out, with: " ").trimmingCharacters(in: .whitespaces)
    }

    /// Små bokstaver, uten tegnsetting. Komma og punktum mellom sifre beholdes som punktum.
    static func normalize(_ s: String) -> String {
        let low = clean(s).lowercased()
        let chars = Array(low)
        var out = ""
        for (i, c) in chars.enumerated() {
            if c.isLetter || c.isNumber { out.append(c) }
            else if (c == "," || c == ".") && i > 0 && i + 1 < chars.count
                        && chars[i - 1].isNumber && chars[i + 1].isNumber { out.append(".") }
            else if c == "%" { out.append("%") }
            else { out.append(" ") }
        }
        return out.split(separator: " ").joined(separator: " ")
    }

    private static let abbreviations: [String: String] = [
        "hv": "hvit", "hvt": "hvit", "sv": "svart", "gr": "grå", "transp": "transparent", "klar": "transparent",
        "white": "hvit", "black": "svart", "kjøttd": "kjøttdeig", "karb.deig": "karbonadedeig",
        "karbonaded": "karbonadedeig", "lettm": "lettmelk", "helm": "helmelk", "skum.melk": "skummet melk",
        "kyll": "kylling", "kyllingf": "kyllingfilet", "fugem": "fugemasse", "fugemass": "fugemasse",
        "toalettp": "toalettpapir", "øko": "økologisk", "ø": "økologisk", "gj.br": "gjennombrudt", "pk": "pk",
        "yog": "yoghurt", "sjok": "sjokolade", "sjoko": "sjokolade", "app": "appelsin", "jordb": "jordbær",
        "bringeb": "bringebær", "blåb": "blåbær", "impr": "impregnert", "imp": "impregnert",
        "kvirke": "k-virke", "gipspl": "gipsplate", "våtr": "våtrom", "avl": "avløp", "avl.rør": "avløpsrør",
        "avløpsr": "avløpsrør", "grovbr": "grovbrød", "kryssf": "kryssfiner", "laktosefr": "laktosefri",
        "sanitærsil": "sanitærsilikon", "lf": "laktosefri", "romme": "rømme", "tek7": "tec7"
    ]

    /// Skriver ut vanlige forkortelser på norske kvitteringer.
    static func expand(_ s: String) -> String {
        var t = " " + clean(s).lowercased() + " "
        t = Rx.replace(#"\bte[ck][\s-]?7\b"#, in: t, with: "tec7")
        t = Rx.replace(#"\bm/\s?"#, in: t, with: "med ")
        t = Rx.replace(#"\bu/\s?"#, in: t, with: "uten ")
        return t.split(separator: " ").map { w -> String in
            let key = w.trimmingCharacters(in: CharacterSet(charactersIn: ".,:;"))
            return abbreviations[key] ?? String(w)
        }.joined(separator: " ")
    }

    /// Redigeringsavstand (Levenshtein) med avbrudd når grensen er passert.
    static func distance(_ a: String, _ b: String, limit: Int = 3) -> Int {
        let x = Array(a), y = Array(b)
        if abs(x.count - y.count) > limit { return limit + 1 }
        if x.isEmpty { return y.count }
        if y.isEmpty { return x.count }
        var prev = Array(0...y.count)
        for i in 1...x.count {
            var cur = [i] + Array(repeating: 0, count: y.count)
            var low = i
            for j in 1...y.count {
                let cost = x[i - 1] == y[j - 1] ? 0 : 1
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
                low = min(low, cur[j])
            }
            if low > limit { return limit + 1 }
            prev = cur
        }
        return prev[y.count]
    }

    private static let keepUpper: Set<String> = ["osb", "mdf", "led", "tec7", "pex", "xps", "eps", "pp", "pvc", "ms",
                                                 "usb", "hdmi", "tv", "ipa", "pr", "pfxp", "wc", "sds", "c24", "ph"]
    /// Gjør «TINE RØMME 35% 300G» om til «Tine rømme 35% 300 g».
    static func pretty(_ raw: String) -> String {
        let s = clean(raw).trimmingCharacters(in: CharacterSet(charactersIn: " *-.,:;#"))
        let letters = s.filter { $0.isLetter }
        let upper = letters.filter { $0.isUppercase }
        var t = s
        if letters.count > 2 && upper.count * 10 > letters.count * 7 {
            t = s.split(separator: " ").map { w -> String in
                let l = w.lowercased()
                let head = l.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).first.map(String.init) ?? l
                return keepUpper.contains(head) ? w.uppercased() : l
            }.joined(separator: " ")
        }
        // «underpanel4.2» er «underpanel 4.2»
        t = Rx.replace(#"(?<=\p{L}{5})(?=\d+[.,]\d)"#, in: t, with: " ")
        t = Rx.replace(#"(\d)\s?(G|KG|ML|CL|DL|L|MM|CM|M|STK|PK|g|kg|ml|cl|dl|l|mm|cm|m|stk|pk)\b"#, in: t) {
            $0[1] + " " + ($0[2] == "L" ? "l" : $0[2].lowercased())
        }
        return t.capitalizedFirst
    }
}

/// Tynt lag over NSRegularExpression med mellomlagring.
enum Rx {
    private static var cache: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()

    static func regex(_ p: String) -> NSRegularExpression {
        lock.lock(); defer { lock.unlock() }
        if let r = cache[p] { return r }
        // Alle mønstre er konstanter i koden og dekkes av testene.
        let r = try! NSRegularExpression(pattern: p, options: [.caseInsensitive])
        cache[p] = r
        return r
    }

    private static func groups(_ m: NSTextCheckingResult, _ s: NSString) -> [String] {
        (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? "" : s.substring(with: r)
        }
    }

    static func first(_ p: String, in s: String) -> [String]? {
        let ns = s as NSString
        guard let m = regex(p).firstMatch(in: s, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return groups(m, ns)
    }

    static func all(_ p: String, in s: String) -> [[String]] {
        let ns = s as NSString
        return regex(p).matches(in: s, range: NSRange(location: 0, length: ns.length)).map { groups($0, ns) }
    }

    static func test(_ p: String, _ s: String) -> Bool { first(p, in: s) != nil }

    static func replace(_ p: String, in s: String, with t: String) -> String {
        let ns = s as NSString
        return regex(p).stringByReplacingMatches(in: s, range: NSRange(location: 0, length: ns.length), withTemplate: t)
    }

    static func replace(_ p: String, in s: String, _ f: ([String]) -> String) -> String {
        let ns = s as NSString
        var out = "", last = 0
        for m in regex(p).matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: last, length: m.range.location - last))
            out += f(groups(m, ns))
            last = m.range.location + m.range.length
        }
        return out + ns.substring(from: last)
    }
}
