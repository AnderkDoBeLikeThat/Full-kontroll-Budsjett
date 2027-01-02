import Foundation

/// Vanlige matvarer, i den rekkefølgen du går gjennom butikken.
enum Groceries {
    struct Section: Identifiable, Hashable { var name: String; var emoji: String; var items: [String]; var id: String { name } }

    private static let text = """
    Frukt og grønt|🥦|Agurk,Ananas fersk,Appelsin,Asparges,Aspargesbønner,Aubergine,Avokado,Banan,Basilikum,Blomkål,Blåbær,Bringebær,Brokkoli,Bakepoteter,Cherrytomater,Chili,Dill,Druer,Eple,Gressløk,Gulrot,Hjertesalat,Hodekål,Hvitløk,Ingefær,Jordbær,Kantarell,Kiwi,Klementin,Koriander,Kålrot,Lime,Løk,Mango,Melon,Nektarin,Paprika,Pastinakk,Persille,Plomme,Poteter,Purreløk,Pære,Reddik,Romanosalat,Rosenkål,Rosmarin,Ruccola,Rødbet,Rødkål,Rødløk,Salat,Salatmix,Sitron,Sjampinjong,Aromasopp,Sjalottløk,Spinat,Squash,Stangselleri,Sukkererter,Søtpotet,Timian,Tomat,Vannmelon,Vårløk,Wokgrønnsaker,Coleslaw,Ferdigkokte poteter,Guacamole,Hummus
    Brød og bakevarer|🍞|Brød,Baguette,Halvstekte baguetter,Boller,Flatbrød,Hamburgerbrød,Briochebrød,Knekkebrød,Lefser,Loff,Lomper,Naan,Pitabrød,Pizzabunn,Pizzadeig,Pølsebrød,Rundstykker,Toastbrød,Tortillalefser,Fullkornstortilla
    Kjøtt og kylling|🥩|Bacon,Biff,Entrecôte,Flatbiff,Ytrefilet,Strimlet biff,Grytekjøtt,Oksekjøtt i terninger,Kjøttdeig,Karbonadedeig,Kyllingdeig,Hamburgere,Kjøttboller,Kjøttkaker,Karbonader,Medisterkaker,Kyllingfilet,Kyllinglår,Kyllinglår uten bein,Strimlet kylling,Ferdigstekt kylling,Grillet kylling,Hel kylling,Svinefilet,Svinekjøtt i strimler,Svinekoteletter,Nakkekoteletter,Lammekjøtt,Fårikålkjøtt,Pinnekjøtt,Ribbe,Salt kjøtt,Reinskav,Viltkjøtt i terninger,Pølser,Kjøttpølse,Julepølser,Vossakorv,Chorizo
    Pålegg|🥪|Skinke,Kokt skinke,Spekeskinke,Salami,Pepperoni,Pancetta,Fenalår,Servelat,Leverpostei,Kaviar,Makrell i tomat,Syltetøy,Jordbærsyltetøy,Blåbærsyltetøy,Tyttebærsyltetøy,Peanøttsmør,Nugatti,Honning,Majones
    Fisk|🐟|Laksefilet,Laks i porsjoner,Ørretfilet,Torskefilet,Seifilet,Hysefilet,Fiskekaker,Fiskepinner,Fiskegrateng,Fiskeboller,Ferdig plukkfisk,Klippfisk utvannet,Reker,Scampi,Røkelaks,Tunfisk,Ansjos
    Meieri, ost og egg|🧀|Egg,Melk,Helmelk,Lettmelk,Skummet melk,Laktosefri melk,Havredrikk,Kulturmelk,Fløte,Kremfløte,Matfløte,Rømme,Seterrømme,Crème fraîche,Yoghurt,Yoghurt naturell,Gresk yoghurt,Skyr,Cottage cheese,Smør,Margarin,Gulost,Norvegia,Brunost,Revet ost,Cheddar,Parmesan,Grana Padano,Pecorino,Mozzarella,Burrata,Fetaost,Halloumi,Kremost,Raita,Ferdig risgrøt,Ferdig rømmegrøt,Bearnaisesaus
    Pasta, ris og hermetikk|🍝|Spaghetti,Fullkornspasta,Penne,Fusilli,Linguine,Tagliatelle,Makaroni,Pasta,Lasagneplater,Eggnudler,Risnudler,Nudler,Ris,Basmatiris,Jasminris,Fullkornsris,Grøtris,Risottoris,Sushiris,Couscous,Bulgur,Quinoa,Hakkede tomater,Tomatpuré,Soltørkede tomater,Kidneybønner,Svarte bønner,Kikerter,Røde linser,Mais,Ananas,Kokosmelk,Oliven,Sylteagurk,Rødbeter,Surkål,Jalapeño,Lapskaus på boks
    Supper, sauser og middagsposer|🍲|Tomatsuppe,Blomkålsuppe,Fiskesuppe,Kjøttsuppe,Meksikansk suppe,Gul ertesuppe,Brun saus,Hvit saus,Fløtesaus,Peppersaus,Hollandaisesaus,Karrisaus,Carbonarasaus,Bolognesesaus,Pastasaus med fløte,Tomatsaus,Pizzasaus,Grønn pesto,Rød pesto,Tandoorisaus,Tikka masala saus,Korma saus,Butter chicken saus,Woksaus,Teriyakisaus,Rød currypaste,Grønn currypaste,Chili con carne gryte,Stroganoff gryte,Soppgryte,Jegergryte,Lasagne middagspakke,Mac and cheese,Risotto pose,Potetmos pulver,Rømmegrøt pose,Ertestuing,Pannekakemiks,Vaffelmiks,Fajitapakke
    Taco og krydder|🌮|Tacokrydder,Tacosaus,Salsa,Tacoskjell,Nachochips,Salt,Pepper,Pepperkorn,Paprikapulver,Chilipulver,Karri,Spisskummen,Garam masala,Gurkemeie,Oregano,Muskat,Kanel,Kardemomme,Ingefær malt,Hvitløkspulver,Einebær,Oksebuljong,Kyllingbuljong,Grønnsaksbuljong,Fiskebuljong,Viltbuljong,Ketchup,Sennep,Remulade,Aioli,Hamburgerdressing,Dressing,Cæsardressing,Hvitløksdressing,Søt chilisaus,Chilimajones,Mangochutney,Soyasaus,Fiskesaus,Eddik,Olje,Olivenolje,Rapsolje,Sesamfrø
    Baking|🧁|Hvetemel,Siktet spelt,Glutenfritt mel,Tipo 00 mel,Byggmel,Sukker,Melis,Vaniljesukker,Bakepulver,Natron,Tørrgjær,Fersk gjær,Maisenna,Potetmel,Griljermel,Panko,Kakao,Mørk sjokolade,Havregryn,Mandler,Pinjekjerner,Valnøtter,Rosiner,Svisker,Sirup
    Frokost|🥣|Cornflakes,Müsli,Granola,Frokostblanding
    Vegetar|🌱|Tofu,Falafel,Vegetardeig,Vegetarburgere,Vegetarboller,Vegetarpølse,Edamamebønner
    Frossenmat|🧊|Frossenpizza,Pommes frites,Båtpoteter,Kyllingnuggets,Erter,Frossen grønnsaksblanding,Maiskolber,Frossen lapskaus,Ferdige raspeballer,Iskrem,Frosne bær,Panert fisk
    Drikke|🥤|Kaffe,Te,Juice,Eplejuice,Saft,Brus,Brus uten sukker,Farris,Øl,Alkoholfritt øl,Rødvin,Hvitvin
    Snacks og kos|🍿|Potetgull,Popcorn,Peanøtter,Cashewnøtter,Nøtteblanding,Dip,Sjokolade,Melkesjokolade,Smågodt,Kjeks,Krutonger
    Husholdning|🧻|Toalettpapir,Tørkepapir,Oppvaskmiddel,Oppvasktabletter,Vaskemiddel,Tøymykner,Håndsåpe,Grønnsåpe,Bakepapir,Aluminiumsfolie,Plastfolie,Fryseposer,Søppelposer,Kluter,Telys,Batterier,Servietter
    Hygiene og helse|🪥|Tannkrem,Tannbørste,Sjampo,Balsam,Dusjsåpe,Deodorant,Bind,Plaster,Paracet,Bomull
    Barn og dyr|👶|Bleier,Våtservietter,Barnemat,Barnegrøt,Hundemat,Kattemat,Kattesand
    """

    static let sections: [Section] = text.split(separator: "\n").compactMap { l in
        let p = l.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        return p.count == 3 ? Section(name: p[0], emoji: p[1], items: p[2].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }) : nil
    }
    static let other = Section(name: "Annet", emoji: "🛒", items: [])
    static let all: [String] = sections.flatMap(\.items)
    private static let index: [String: Int] = Dictionary(sections.enumerated().flatMap { i, s in s.items.map { (TextTools.normalize($0), i) } }, uniquingKeysWith: { a, _ in a })

    private static let extra = [("elgkjøtt", "Kjøtt og kylling"), ("skav", "Kjøtt og kylling"), ("svinekjøtt", "Kjøtt og kylling"), ("seikake", "Fisk"), ("fiskeburger", "Fisk"), ("pannekake", "Brød og bakevarer"), ("raspeball", "Supper, sauser og middagsposer"), ("potetmos", "Supper, sauser og middagsposer"),
        ("alfredosaus", "Supper, sauser og middagsposer"), ("arrabbiatasaus", "Supper, sauser og middagsposer"), ("pastasaus", "Supper, sauser og middagsposer"), ("soppsaus", "Supper, sauser og middagsposer"), ("risgrøt pose", "Supper, sauser og middagsposer")]
    private static let departments: [String: String] = ["Meieri og egg": "Meieri, ost og egg", "Brød og bakevarer": "Brød og bakevarer", "Kjøtt og pålegg": "Kjøtt og kylling", "Fisk": "Fisk", "Frukt og grønt": "Frukt og grønt",
        "Tørrvarer og middag": "Pasta, ris og hermetikk", "Snacks og godteri": "Snacks og kos", "Drikke": "Drikke", "Husholdning": "Husholdning", "Hygiene og helse": "Hygiene og helse", "Barn og dyr": "Barn og dyr"]
    private static let groups: [String: String] = ["Pålegg": "Pålegg", "Mel og baking": "Baking", "Frokostblanding": "Frokost", "Sauser og krydder": "Taco og krydder", "Matolje": "Taco og krydder", "Supper og ferdigmat": "Supper, sauser og middagsposer", "Frossenmat": "Frossenmat", "Pizza": "Frossenmat", "Vegetar": "Vegetar"]

    /// Hvor i butikken varen står. Kjente varer først, så det appen ellers vet om varen.
    static func order(_ name: String) -> Int {
        let n = TextTools.normalize(name)
        if let i = index[n] ?? extra.first(where: { n.contains($0.0) }).flatMap({ e in sections.firstIndex { $0.name == e.1 } }) { return i }
        for w in [" pose", " glass", " på boks", " på kartong"] where n.hasSuffix(w) { if let i = index[String(n.dropLast(w.count))] { return i } }
        guard let g = Catalog.classify(name, store: .dagligvare) else { return sections.count }
        let s = groups[g] ?? departments[Catalog.info(g).department]
        return sections.firstIndex { $0.name == s } ?? sections.count
    }
    static func section(_ name: String) -> Section { let i = order(name); return i < sections.count ? sections[i] : other }

    /// Forslag mens du skriver. Treff på begynnelsen av navnet kommer først.
    static func suggestions(_ text: String, limit: Int = 6) -> [String] {
        let t = TextTools.normalize(text)
        guard t.count >= 2 else { return [] }
        let hits = all.map { ($0, TextTools.normalize($0)) }.filter { $0.1.contains(t) }
        return Array((hits.filter { $0.1.hasPrefix(t) }.sorted { $0.1.count < $1.1.count } + hits.filter { !$0.1.hasPrefix(t) && $0.1.contains(" " + t) } + hits.filter { !$0.1.hasPrefix(t) && !$0.1.contains(" " + t) }).map(\.0).prefix(limit))
    }
}
