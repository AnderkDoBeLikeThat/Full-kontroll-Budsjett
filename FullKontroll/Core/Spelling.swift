import Foundation

/// Tekstgjenkjenningen blander ofte å, æ, ä og a, og ø og o. «ROSENKÄL» er «ROSENKÅL».
/// Ord appen kjenner, avgjør. Er ordet ukjent, brukes regelen om at æ nesten alltid står foran r på norsk.
enum Spelling {
    private static let extra = """
        rosenkål blomkål hodekål rødkål surkål grønnkål kålrot kål sommerkål spisskål fårikål får blåbær blå grå små rå mål skål stål tråd nål gås ål
        såpe håndsåpe grønnsåpe oppvaskmiddel håndkle håndkrem hånd hår hårspray hårbørste hårstrikk påske påskeegg påsmurt pålegg småkaker småbrød lår kyllinglår lammelår vår vårrull vårløk
        gårdsmelk gård gårdsost råkost råsaft råkrem blåskjell blåmuggost blåmandag årgang båt måne tåfil flåte flått nåler stålull ståltråd plåster grillspyd
        pære pærer bær jordbær bringebær tyttebær multebær solbær bjørnebær kirsebær stikkelsbær tranebær rips gjær tørrgjær lærer lær skinn væske spylervæske bremsevæske frostvæske grillvæske tennvæske kjølevæske hæl næpe
        kjærlighet jærbær svær færre nær klær barneklær dyreklær værhår smør brød rømme løk fløte grønnsaker rødløk hvitløk kjøtt kjøttdeig kjøttkaker øl pølse pølser brødskiver tørkepapir bløtkake jordskokk rødbet rødbeter nøtter peanøtter kjøkken kjøkkenrull tørket grønn grønne søt søtpotet kjøttpålegg rødvin grøt risgrøt syltetøy lønnesirup
        støvsuger støvkost dørmatte dør gjødsel frø kjøl høvel bølgeplate nedløp avløp avløpsrør rør skjøt renneskjøt støp støpemørtel mørtel tømmermannsbord nøkkel nøkkelring grønnsåpe
        kokefast kokefaste mandelpotet
        """
    static let words: Set<String> = Set((extra + "\n" + Catalog.vocabulary).lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init).filter { $0.count >= 2 })
    private static let byFold: [String: [String]] = Dictionary(grouping: words.sorted(), by: fold)
    /// Kjente ord med æ, ø eller å som ofte står i sammensatte ord. De lengste først.
    private static let parts: [String] = words.filter { $0.count >= 3 && fold($0) != $0 }.sorted { ($0.count, $0) > ($1.count, $1) }

    static func fold(_ s: String) -> String {
        String(s.map { c -> Character in
            switch c {
            case "å", "æ", "ä", "à", "á", "â", "ã": return "a"
            case "ø", "ö", "ó", "ò", "ô", "õ": return "o"
            default: return c
            }
        })
    }

    static func fix(_ s: String) -> String {
        guard s.contains(where: \.isLetter) else { return s }
        return Rx.replace(#"\p{L}{3,}"#, in: s) { word($0[0]) }
    }

    private static func word(_ original: String) -> String {
        let w = original.lowercased()
        guard w.count == original.count, !words.contains(w) else { return original }
        let f = fold(w), odd = f != w
        // Uten særtegn må ordet være så langt at det ikke kan være noe annet.
        if odd || w.count >= 5, let c = byFold[f], c.count == 1 { return like(original, c[0]) }
        guard odd else { return original }
        var out = Array(w)
        // «ROSENKÆL»: slutten eller begynnelsen er et kjent ord.
        let g = Array(f)
        var known: Range<Int>?
        for p in parts where p.count < out.count {
            let q = Array(fold(p)), n = q.count
            if byFold[fold(p)]?.count != 1 { continue }
            if Array(g.suffix(n)) == q { out.replaceSubrange((out.count - n)..., with: Array(p)); known = (out.count - n)..<out.count; break }
            if n >= 4, Array(g.prefix(n)) == q { out.replaceSubrange(..<n, with: Array(p)); known = 0..<n; break }
        }
        for i in out.indices where !(known?.contains(i) ?? false) {
            let next = i + 1 < out.count ? out[i + 1] : " "
            if "äæ".contains(out[i]) {
                let rest = String(out[(i + 1)...])
                out[i] = next == "r" || ["sk", "ng", "fj", "sj", "pe"].contains { rest.hasPrefix($0) } ? "æ" : "å"
            } else if "àáâã".contains(out[i]) { out[i] = "å" }
        }
        return like(original, String(out))
    }

    /// Samme bruk av store og små bokstaver som originalen.
    private static func like(_ original: String, _ w: String) -> String {
        let o = Array(original), n = Array(w)
        guard o.count == n.count else { return original }
        return zip(o, n).map { $0.isUppercase ? String($1).uppercased() : String($1) }.joined()
    }
}
