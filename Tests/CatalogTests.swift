import XCTest
#if canImport(FullKontroll)
@testable import FullKontroll
#endif

/// Varenavn slik de står på norske kvitteringer, og gruppen de hører hjemme i.
final class CatalogTests: XCTestCase {
    static let building = """
    Kledning og panel|KONSTRUKSJONSVIRKE GRAN 19X148;Dobbelfals 19x148 gran;ROYALKLEDNING 19X148;Skyggepanel furu 14x120;Kledning rektangulær 22x148 grunnet;Smartpanel hvit
    Konstruksjonsvirke|Konstruksjonsvirke gran 48x98 C24;K-VIRKE 48X148 C24 4,8M;LEKT 23X48 IMPR;Justert 36x148;IMPREGNERT 48X98;Stolpe 98x98 impr;LEKTER 30X48;Limtrebjelke 90x270
    Takpapp og underlag|SELVBYGG SORT;Selvbygg sort 10x1m;TAKPAPP SELVBYGG SORT 10M2;Icopal underlagspapp;Shingel rød;Takshingel sort;Isola mestertekk;Asfaltpapp 15m
    Takrenner og nedløp|TAPPESTYKKE SORT;Tappestykke 125/75 sort;TAKRENNE 3M SORT;Takrenne 3 meter;RENNEKROK SORT;Nedløpsrør 75mm 3m;Endelokk takrenne sort;NEDLØPSBEND 75;Skjøtestykke sort;Utkaster sort 75mm;Rørklammer sort;Renneskjøt
    Takstein og takplater|Takstein sort;SNØFANGER 2M;Mønebeslag sort 2m;Vindskibeslag 2m sort;Takplate stål sort;TAKFOTBESLAG
    Isolasjon|GLAVA PROFF 35 98MM;Rockwool flexi 148mm;Isolasjon 10cm 5,4m2;EPS S80 50mm;Isolasjonsplate xps 300 50mm;DYTTESTRIMMEL;Markisolasjon 50mm;Glava rull 5cm
    Gipsplater|GIPSPLATE STANDARD 13MM;Norgips standard 13x1200x2400;STANDARD GIPSPLATE;Robustgips 12,5;GN13 1200X2700;Gyproc normal 13mm
    OSB-plater|OSB-3 12MM;OSB PLATE 11MM 1220X2440;Osb 3 gulv 18mm
    Sponplater|SPONPLATE 12MM;Gulvspon 22mm;GULVSPONPLATE 22X620X2420
    Kryssfiner|KRYSSFINER 12MM;Finérplate bjørk 9mm
    Trefiber- og MDF-plater|MDF-PLATE 16MM;Huntonit skygge hvit;Hunton vindtett 12mm;ASFALT VINDTETT PLATE 12MM
    Terrassebord|TERRASSEBORD 28X120 IMPR;Terrassebord royal brun 28x120
    Lister og foringer|GULVLIST EIK 12X58;Gerikt hvit 12x58;Taklist hvit 21x45;KVARTSTAFF 15X15;Utforing 21x120;Dekklist hvit
    Fugemasse|TEC7 HVIT;Fugemasse akryl hvit 300ml;SIKAFLEX 11FC GRÅ;SILIKON TRANSP;Bygg og fug hvit;Taktetting sort 300ml;Casco våtromssilikon hvit
    Lim|MONTASJELIM 300ML;Trelim ute 750ml;FLISLIM 20KG;Casco superfix lim;Listelim hvit
    Byggskum|FUGESKUM 750ML;Byggskum pistol 750ml;ISOLERSKUM B2
    Sparkel og mørtel|BETONG B30 25KG;Sparkelmasse medium 10l;Mørtel M5 25kg;SELVUTJEVNENDE AVRETTING 20KG;Hurtigsement 5kg;Lecablokk 15cm
    Membran og våtrom|DAMPSPERRE 0,2MM 2,6X15M;Vindsperre 1,3x25m;SMØREMEMBRAN 6KG;Grunnmursplast 1,5x20;Tyvek soft 1,5x50;Slukmansjett;SVILLEMEMBRAN 98MM
    Teip|VINDSPERRETAPE 60MM;Dampsperretape 50mm;GAFFATAPE SØLV;Maskeringstape 38mm;Papirstrimmel 75m;BUTYLTAPE
    Skruer|TERRASSESKRUE 4,2X55 A4;Gipsskruer 3,5x35 1000stk;TRESKRUE 5X70;Montasjeskrue 6x90;Panelskrue hvit 2,8x55;Selvborende skrue 4,8x35;Farmerskrue sort 4,8x35;Sponplateskrue 4x40
    Spiker og stift|PAPPSPIKER 20MM;Spiker 2,8x75 varmforzinket;DYKKERT 1,7X50;Takpappspiker 2kg;KLAMMER 10MM
    Bolter og plugger|Nylonplugg 8mm;GIPSPLUGG 10PK;Ekspansjonsbolt 10x90;Gjengestang M10 1m;MUTTER M10
    Beslag|VINKELBESLAG 90X90;Bjelkesko 48x148;STOLPESKO 98MM;Hengsel 75mm;Hullbånd 20mm 10m;HYLLEKNEKT 200X250
    Maling|LADY PURE COLOR 2,7L;Drygolin nordic extreme 9l;BEIS SORT 2,7L;Visir oljegrunning;Takmaling hvit 10l;JOTAPROFF PRIMA 07;Demidekk ultimate
    Maleutstyr|PENSEL 50MM;Malerrull 25cm;DEKKPAPP 1X50M;Slipepapir p120;MALERBØTTE 10L;Malerkar;White spirit 1l
    Avløpsrør|AVLØPSRØR 110MM 2M;Avløpsbend 45 110;Drensrør 100mm 50m;MA-RØR 75
    Vannrør og koblinger|PEX-RØR 15MM;Kuleventil 1/2;KLEMRING 15MM;Utekran frostfri;Gjengetape
    Sluk og vannlås|SLUK 75MM PURUS;Vannlås servant;Slukrist 200mm
    Bad og armatur|SERVANTBATTERI GROHE;Dusjsett sort;TOALETTSETE HVIT;Dusjvegg 90cm;Kjøkkenbatteri krom;SERVANTSKAP 60CM
    Kabel og ledning|SKJØTELEDNING 10M;PR 3G2,5 50M;Kabelkanal hvit 2m;BUNTEBÅND 100PK;Kabeltrommel 25m
    Brytere og stikk|STIKKONTAKT DOBBEL JORDET;Elko dimmer 316;KOBLINGSBOKS IP65;Wago 221 3-leder
    Belysning|LED-PÆRE E27 9W;Downlight hvit 6pk;Utelampe sort;ARBEIDSLAMPE LED 30W;Lyspære e14
    Varme og ventilasjon|VARMEKABEL 10M2;Panelovn 1000w;RØYKVARSLER 2PK;Veggventil hvit 100mm;Baderomsvifte;Vedovn sort
    Gulv|LAMINAT EIK 8MM;Parkettunderlag 3mm;VINYLGULV KLIKK EIK;Gulvbelegg grå 2m
    Fliser|GULVFLIS GRÅ 30X30;Veggflis hvit 20x40;FLISKRYSS 3MM 200STK;Mosaikk marmor
    Dører og vinduer|INNERDØR HVIT 80X210;Vindu 100x120 hvit;Terrassedør 90x210;DØRKARM 80X210;Kjellervindu 60x40
    Stein og grus|BELEGNINGSSTEIN GRÅ;Pukk 8-16mm 25kg;STRØSAND 25KG;Fugesand 20kg
    Bor og blad|SPIRALBOR 6MM;SDS-BOR 8X160;Bitssett 32 deler;HULLSAG 68MM;Sirkelsagblad 190mm;KAPPESKIVE 125MM
    Håndverktøy|HAMMER 16OZ;Tommestokk 2m;FUGEPISTOL;Vater 60cm;TAPETKNIV 18MM;Brekkjern 60cm;Bøtte 12l
    Elektroverktøy|DRILL 18V;STIKKSAG BOSCH;Kappsag 216mm;Bajonettsag 18v;SKRUMASKIN DEWALT 18V
    Arbeidstøy og vern|ARBEIDSHANSKER STR 10;Vernebriller klar;STØVMASKE FFP3;Knebeskyttere;Hørselvern
    Jord og gjødsel|PLANTEJORD 40L;Plenkalk 15kg;Hønsegjødsel 10kg
    Hageredskap|SNØSKUFFE;Hageslange 20m;TRILLEBÅR 100L;Løvrake
    Brus|COCA-COLA 0,5L;Pepsi max 0,5l
    Håndverker|Arbeidstimer tømrer
    Frakt|Hjemlevering kranbil;FRAKT
    """
    static let home = """
    Møbler|BENKBORD STED M/OPPBEVARING BEIGE;Benkbord STED med oppbevaring beige;Spisestol OREVAD sort;SOFABORD 60X120;Kommode 4 skuffer hvit;MADRASS 90X200;Lenestol grå;Skap 2 dører;TV-BENK EIK;BILLY BOKHYLLE HVIT
    Tekstiler|SENGESETT 140X200;Fiberdyne 140x200;HÅNDKLE 70X140 GRÅ;Hodepute 50x70;Rullegardin hvit 120;Badematte grå
    Interiør|VASE GLASS H20;Bilderamme 30x40;SPEIL RUNDT 60CM;Oppbevaringskurv;Blomsterpotte 15cm
    Kjøkkenutstyr|TALLERKEN HVIT 27CM;Stekepanne 28cm;KRUS 30CL
    Belysning|BORDLAMPE MESSING;Taklampe sort
    """
    static let food = """
    Melk|TINE LETTMELK 1L;Helmelk 1,75l;Q MELK LETT 1L
    Tørkepapir|TØRKEPAPIR 4RL;Kjøkkenpapir 2pk
    Toalettpapir|LAMBI TOALETTP 8RL
    Kjøttdeig|KJØTTDEIG 14% 400G;First Price karb.deig
    Kylling og kalkun|PRIOR KYLLINGFILET 800G
    Brød|GROVBRØD;Hamburgerbrød 6pk
    Ost|NORVEGIA 1KG;Jarlsberg skivet 150g
    Yoghurt|SKYR VANILJE;Yoghurt naturell 500g
    Tomat|CHERRYTOMATER 250G
    Supper og ferdigmat|TORO TOMATSUPPE;Risgrøt fjordland
    Snacks|SØRLANDSCHIPS SALT 200G;Potetgull paprika
    Brus|COCA-COLA ZERO 1,5L;Solo 0,5l
    Kaffe|EVERGOOD KAFFE 250G;Friele frokostkaffe
    Vaskemiddel|OMO COLOR 1,2L
    Oppvask|ZALO ULTRA 500ML;Sun oppvasktabletter 60stk
    Egg|EGG 12STK
    Poser og folie|BÆREPOSE;Bakepapir 20m
    Pålegg|KOKT SKINKE 110G;Nugatti 500g
    """

    private func check(_ list: String, _ type: StoreType) -> [String] {
        list.split(separator: "\n").flatMap { l -> [String] in
            let p = l.trimmingCharacters(in: .whitespaces).components(separatedBy: "|")
            return p[1].components(separatedBy: ";").compactMap { n in
                let g = Catalog.classify(n, store: type)
                return g == p[0] ? nil : "\(n): \(g ?? "ingen"), skulle vært \(p[0])"
            }
        }
    }
    func testBuildingNames() { let w = check(Self.building, .byggevare); XCTAssertTrue(w.isEmpty, "\n" + w.joined(separator: "\n")) }
    func testHomeNames() { let w = check(Self.home, .interior); XCTAssertTrue(w.isEmpty, "\n" + w.joined(separator: "\n")) }
    func testFoodNames() { let w = check(Self.food, .dagligvare); XCTAssertTrue(w.isEmpty, "\n" + w.joined(separator: "\n")) }

    /// Det appen ikke kjenner, skal den si at den ikke kjenner. Aldri «tørkepapir» eller «melk» på måfå.
    func testUnknownStaysUnknown() {
        for n in ["Klar for henting", "Xqvbz 200", "Artikkel 5512", "Diverse"] { XCTAssertNil(Catalog.classify(n, store: .interior), n) }
        XCTAssertEqual(Catalog.fallback(.byggevare), "Andre byggevarer")
        for g in Catalog.looseGroups where g != Catalog.otherGroup { XCTAssertTrue(Catalog.groups.contains { $0.name == g }, g) }
        for g in Catalog.renamed.values { XCTAssertTrue(Catalog.groups.contains { $0.name == g }, g) }
    }

    // MARK: Antall slik nettbutikker og apper skriver det

    private func rows(_ items: [(String, Double, Ore)], _ f: (String, Int, String, String) -> String, head: String = "Obs BYGG Lagunen\nKvittering 12.12.2026 10:12") -> (String, Ore) {
        let sum = items.reduce(0) { $0 + $1.2 * Int($1.1) }
        let body = items.map { f($0.0, Int($0.1), Fmt.plain($0.2), Fmt.plain($0.2 * Int($0.1))) }.joined(separator: "\n")
        return ("\(head)\n\(body)\nTotalt  \(Fmt.plain(sum))\nBankAxept  \(Fmt.plain(sum))", sum)
    }

    func testCountsWithoutTimesSign() {
        let items: [(String, Double, Ore)] = [("Selvbygg sort", 1, 59_900), ("Tappestykke sort", 2, 14_900), ("Konstruksjonsvirke gran 19x148", 12, 10_437), ("Takrenne 3 meter", 4, 24_500), ("Fugemasse hvit", 3, 7_990)]
        let layouts: [(String, (String, Int, String, String) -> String)] = [
            ("sum ved navnet", { "\($0)    \($3)\nAntall: \($1) stk  \($2) kr/stk" }),
            ("sum ved antallet", { "\($0)\nAntall: \($1) stk  \($2) kr/stk    \($3)" }),
            ("per stk", { "\($0)    \($3)\nAntall \($1) stk, \($2) kr per stk" }),
            ("pr. stk", { "\($0)    \($3) kr\n\($1) stk \($2) pr. stk" }),
            ("skråstrek", { "\($0)    \($3)\n\($1) stk   \($2)/stk" }),
            ("stykk", { "\($0)\n\($1) stykk   kr \($2) per stykk\n\($3)" }),
            ("hver sin rad", { "\($0)\nAntall: \($1)\nPris pr stk: \($2)\n\($3)" }),
            ("hver sin rad, stk", { "\($0)    \($3)\nAntall: \($1) stk\n\($2) kr/stk" }),
            ("delsum under", { "\($0)\n\($1) stk\n\($2) kr/stk\nSum: \($3)" }),
            ("bare antall", { "\($0)    \($3)\nAntall: \($1)" }),
            ("bare antall først", { "\($0)\nAntall: \($1) stk\n\($3)" }),
            ("uten tegn", { "\($0)\n\($1) stk   \($2)   \($3)" }),
            ("alt på én rad", { "\($0)   Antall: \($1) stk   \($2) kr/stk   \($3)" }),
            ("stykkpris ved navnet", { n, q, p, _ in "\(n)    \(p)\nAntall: \(q) stk" })
        ]
        for (name, f) in layouts {
            let (text, sum) = rows(items, f)
            let r = ReceiptParser.parse(text: text)
            XCTAssertEqual(r.store, "Obs BYGG", name); XCTAssertEqual(r.total, sum, name)
            XCTAssertEqual(r.lines.map(\.quantity), items.map(\.1), "\(name)\n\(text)\n" + r.lines.map { "\($0.name) \($0.quantity) \($0.total)" }.joined(separator: "\n"))
            XCTAssertEqual(r.lines.map(\.total), items.map { $0.2 * Int($0.1) }, name)
            XCTAssertEqual(r.lines.map { TextTools.normalize($0.name) }, items.map { TextTools.normalize($0.0) }, name)
        }
    }

    /// Kvitteringen Anders sendte 31. desember: beløpene lå nærmest raden over.
    static let shifted = "OBS BYGG LAGUNEN\nSalgskvittering 384798 08.07.2025 19:21\nRef: 2418-80-62811\nLagt på vent: 08.07.2025 19:21\n18X120 UNDERPANEL4.2  1 252.44\nAntall: 12 stk 104.37 kr/stk  1 374.00\nBORDTAKSBESLAG C-87\nAntall: 6 stk 229.00 kr/stk  236.00\nENDEBUND SORT\nAntall: 4 stk 59.00 kr/stk  199.00\nLIM 150ML PLASTMO  99.80\nRENNESKJØT SORT\nAntall: 2 stk 49.90 kr/stk  6 993.00\nSELVBYGGER SORT\nAntall: 7 stk 999.00 kr/stk\nRabatt: NOK 2 450.00 (25.9% av 9 443.00)  298.00\nTAPPESTYKKE SORT\nAntall: 2 stk 149.00 kr/stk  980.00\nTAKRENNE 3M SORT\nAntall: 4 stk 245.00 kr/stk  11 432.24\nTotalt\nBankAxept  11 432.24"
    func testAmountsOnWrongRow() {
        let want: [(String, Double, Ore)] = [("18x120 underpanel", 12, 125_244), ("bordtaksbeslag", 6, 137_400), ("endebund", 4, 23_600), ("lim 150", 1, 19_900), ("renneskjøt", 2, 9_980), ("selvbygger", 7, 699_300), ("tappestykke", 2, 29_800), ("takrenne", 4, 98_000)]
        for t in [Self.shifted, Self.shifted.replacingOccurrences(of: "\nTotalt\n", with: "\nTotalt  11 432.24\n").replacingOccurrences(of: "kr/stk  11 432.24", with: "kr/stk")] {
            let r = ReceiptParser.parse(text: t)
            let got = r.lines.map { "\($0.name) \($0.quantity) \($0.total)" }.joined(separator: "\n")
            XCTAssertEqual(r.lines.count, want.count, got); XCTAssertEqual(r.total, 1_143_224); XCTAssertTrue(r.exact, got)
            for (l, w) in zip(r.lines, want) { XCTAssertTrue(l.name.lowercased().hasPrefix(w.0), "\(l.name) / \(w.0)"); XCTAssertEqual(l.quantity, w.1, l.name); XCTAssertEqual(l.total, w.2, l.name) }
        }
    }

    /// Det som allerede lå på telefonen: linjene som het «Antall: 12 stk 104.37 kr/stk».
    func testShiftedReceiptOnPhoneIsRepaired() {
        var d = AppData(); d.version = 2; let p = Project(name: "Tak"); d.projects = [p]
        var r = Receipt(projectID: p.id, store: "Obs BYGG", storeType: .byggevare, date: now, total: 1_143_224); r.pages = ["x"]; r.text = Self.shifted
        for (n, t) in [("18x120 underpanel4.2", 125_244), ("Antall: 12 stk 104.37 kr/stk", 137_400), ("Antall: 6 stk 229.00 kr/stk", 23_600), ("Antall: 4 stk 59.00 kr/stk", 19_900), ("Lim 150 ml plastmo", 9_980), ("Antall: 2 stk 49.90 kr/stk", 699_300), ("Tappestykke sort", 98_000)] {
            r.lines.append(ReceiptLine(raw: n, name: n, total: t, box: Box(x: 0, y: Double(t) / 1e6, w: 1, h: 0.01)))
        }
        d.link(&r); d.receipts = [r]; d.improve()
        let l = d.receipts[0].lines
        XCTAssertEqual(l.map(\.quantity), [12, 6, 4, 1, 2, 7, 2, 4]); XCTAssertEqual(l.reduce(0) { $0 + $1.total }, 1_143_224)
        XCTAssertEqual(l[0].id, r.lines[0].id); XCTAssertEqual(l[1].box, r.lines[1].box); XCTAssertEqual(l[3].total, 19_900)
        XCTAssertFalse(d.products.contains { $0.name.contains("Antall") }); XCTAssertEqual(d.unsorted.map(\.name), [])
        let once = d.receipts; d.version = 2; d.improve(); XCTAssertEqual(once, d.receipts)
    }

    /// Hver dimensjon og behandling blir sin egen vare av seg selv.
    func testTimberVariantsRegisterThemselves() {
        var d = AppData()
        func add(_ n: String) -> UUID { d.resolveProduct(name: n, ean: nil, store: .byggevare) }
        let a = add("48X98 GRAN C24"), b = add("48X98 IMPREGNERT"), c = add("48X68 HVIT"), e = add("48X73 IMPR"), f = add("48x68")
        XCTAssertEqual(Set([a, b, c, e, f]).count, 5); for i in [a, b, c, e, f] { XCTAssertEqual(d.product(i)?.group, "Konstruksjonsvirke", d.product(i)?.name ?? "") }
        XCTAssertEqual(add("K-virke 48x98 C24"), a); XCTAssertEqual(add("Trykkimpregnert 48x98"), b); XCTAssertEqual(add("48x68 hvitmalt"), c); XCTAssertEqual(add("48 x 73 impregnert"), e)
        XCTAssertEqual(Catalog.classify("19x120 hvit", store: .byggevare), "Kledning og panel")
        let x = add("Dingseboms 40"), y = add("Dingseboms 60"); XCTAssertNotEqual(x, y); XCTAssertEqual(d.unsorted.count, 2)
    }

    static let more = """
    Takstein og takplater|BORDTAKSBESLAG C-87;Kilrennebeslag sort;Fotbeslag 2m sort;Pipekrave;TAKLUKE 60X60;Bølgeplate klar
    Takrenner og nedløp|ENDEBUND SORT;RENNESKJØT SORT;Rennegavl venstre;Løvnett 5m;Nedløpssett sort
    Takpapp og underlag|SELVBYGGER SORT;Baros selvbygger overlag;Taktjære 5l;Isola Selvbygger takbelegg 7 meter
    Kledning og panel|18X120 UNDERPANEL4.2;Overpanel 19x98;Tømmermannsbord 19x148;Hjørnekasse hvit
    Lim|LIM 150ML PLASTMO;Rennelim sort;PVC-LIM 250ML
    Konstruksjonsvirke|Forskalingsbord 23x98;Gjerdestolpe 75mm;TOPPSVILL 48X98;Limtredrager 90x315;Levegg impregnert
    Sparkel og mørtel|Armeringsnett K131;Søylerør 200mm;ARMERINGSJERN 12MM;Finsparkel 3l
    Membran og våtrom|Fiberduk 2x25m;PLATON 2X20M;Radonmembran
    Bolter og plugger|KJETTING 6MM;Karabinkrok 60mm;Popnagle 4mm;Lastestropp 5m
    Beslag|Stolpespyd 71mm;JORDSKRUE 70CM;Vinkeljern 30x30;Knaggrekke;Aluminiumsprofil 2m;Stålstender 70mm
    Kabel og ledning|KRYMPFIKS 20MM;Kabelsko 6mm;Krympeslange sort
    Varme og ventilasjon|Vedsekk 60l;Spirorør 125mm;Raftelufting;Takgjennomføring 110
    Avløpsrør|Skyvemuffe 110;SANDFANGSKUM;Kumlokk
    Bad og armatur|Speilskap 60cm;Dusjforheng hvit;Servantbenk 80
    Håndverktøy|GARDINTRAPP 5 TRINN;Presenning 4x6m;Slegge 5kg;Avfallssekk bygg 10pk;Tømrerblyant
    Elektroverktøy|Krysslaser grønn;Betongblander 140l;GASSBRENNER
    Stein og grus|Trappestein grå;Elvestein 20kg
    Dører og vinduer|LOFTSTRAPP 60X120;Myggnetting;Pakningslist dør
    Maling|TJÆREBEIS SORT;Linolje kokt 1l;Klarlakk blank;Grunnmurmaling
    Gulv|KUNSTGRESS 2M;Gulvolje natur
    """
    func testMoreBuildingNames() { let w = check(Self.more, .byggevare); XCTAssertTrue(w.isEmpty, "\n" + w.joined(separator: "\n")) }

    /// Mange kvitteringer der høyre side ligger skjevt, i flere oppsett og med bøyd papir.
    func testTiltedAndCurledReceipts() {
        var wrong: [String] = [], silent = 0, right = 0, n = 0
        for i in 0..<60 {
            let s = Samples.make(i)
            for tilt in [-0.9, -0.7, -0.5, -0.3, 0.3, 0.5, 0.7, 0.9] {
                n += 1
                let rows = s.text.components(separatedBy: "\n"), all = Double(rows.count + 4)
                var f: [TextFragment] = []
                for (y, l) in rows.enumerated() { for m in Rx.all(#"\S+(?: \S+)*"#, in: l) {
                    let x = Double(l.distance(from: l.startIndex, to: l.range(of: m[0], options: .backwards)!.lowerBound)) / 44, w = Double(m[0].count) / 44
                    // Litt mer skjevt nederst enn øverst, og mest helt til høyre.
                    let c = min(1, x + w / 2), lift = tilt * c * c * (0.85 + 0.3 * Double(y) / all)
                    f.append(TextFragment(text: m[0], box: Box(x: x, y: (Double(y) + 2 + lift) / all, w: w, h: 0.8 / all)))
                } }
                let r = ReceiptParser.parse(fragments: f), p = Samples.problems(r, s).list.filter { !$0.hasPrefix("dato") && !$0.hasPrefix("butikk") }
                if p.isEmpty { right += 1 } else { if r.exact && r.unclear.isEmpty { silent += 1 }; if wrong.count < 12 { wrong.append("\(i) \(tilt): " + p.prefix(3).joined(separator: "; ")) } }
            }
        }
        print("SKJEVTEST riktige \(right)/\(n), stille feil \(silent)\n" + wrong.joined(separator: "\n"))
        XCTAssertEqual(silent, 0); XCTAssertGreaterThan(Double(right) / Double(n), 0.97)
    }

    func testWholeKronerPerPiece() {
        let r = ReceiptParser.parse(text: "OBS BYGG\nTakrenne 3 meter   980,00\nAntall 4 stk 245 kr per stk\nTotalt 980,00\nBankAxept 980,00")
        XCTAssertEqual(r.lines.map(\.quantity), [4]); XCTAssertEqual(r.lines.map(\.total), [98_000])
    }

    func testMessagesAreNotItems() {
        for text in ["JYSK\nOrdrebekreftelse 14.12.2026\nBenkbord STED m/oppbevaring beige\nDu mottar en SMS når varen er klar for henting\n1 stk   1 299,00\nTotalt 1 299,00\nVisa 1 299,00",
                     "JYSK\n14.12.2026\nBenkbord STED m/oppbevaring beige\nDu mottar en SMS når ordren er\nklar for henting    1 299,00\nTotalt 1 299,00\nVisa 1 299,00",
                     "JYSK\n14.12.2026\nBenkbord STED m/oppbevaring\nbeige\nKlar for henting\nAntall: 1\n1 299,00\nTotalt 1 299,00"] {
            let r = ReceiptParser.parse(text: text)
            XCTAssertEqual(r.lines.count, 1, text)
            XCTAssertTrue(r.lines.first?.name.lowercased().hasPrefix("benkbord") ?? false, "\(r.lines.map(\.name))\n\(text)")
            XCTAssertEqual(r.lines.first?.total, 129_900); XCTAssertEqual(r.lines.first?.quantity, 1)
        }
    }

    func testObsAndObsBygg() {
        XCTAssertEqual(ReceiptParser.parse(text: "Obs\nBYGG\n12.12.2026\nSpiker 2kg 199,00\nTotalt 199,00").store, "Obs BYGG")
        XCTAssertEqual(ReceiptParser.parse(text: "OBS LADE\n12.12.2026\nTakpapp 10m 599,00\nTakrenne 3m 245,00\nTotalt 844,00").store, "Obs BYGG")
        XCTAssertEqual(ReceiptParser.parse(text: "OBS LADE\n12.12.2026\nLettmelk 1l 22,90\nGrovbrød 35,90\nTotalt 58,80").store, "Obs")
    }

    // MARK: Butikker, like varer, retting av gamle data og lønn

    func testStoreNames() {
        for n in ["OBS BYGG", "Obs bygg", "obs Bygg", "ObsBygg", "Obs BYGG Lagunen", "Coop Obs Bygg"] { XCTAssertEqual(Stores.canonical(n), "Obs BYGG", n) }
        XCTAssertEqual(Stores.canonical("OBS"), "Obs"); XCTAssertEqual(Stores.canonical("jysk"), "JYSK"); XCTAssertEqual(Stores.canonical("REMA 1000 Sagene"), "REMA 1000")
        XCTAssertEqual(Stores.canonical("Hansens jernvare AS", among: ["Hansens Jernvare"]), "Hansens Jernvare")
        XCTAssertEqual(Stores.canonical("Dolce Vita"), "Dolce Vita"); XCTAssertEqual(Stores.canonical("Lokalbutikken", among: ["Kiwi"]), "Lokalbutikken")
        var d = AppData(); let p = Project(name: "A"); d.projects = [p]
        d.receipts = [Receipt(projectID: p.id, store: "Opus", date: now, total: 1), Receipt(projectID: p.id, store: "Obs BYGG", storeType: .byggevare, date: now, total: 2)]
        d.renameStore("Opus", to: "obs bygg")
        XCTAssertEqual(d.storeNames, ["Obs BYGG"]); XCTAssertTrue(d.receipts.allSatisfy { $0.storeType == .byggevare })
    }
    private let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 12))!

    func testSameProductDifferentNames() {
        func same(_ a: String, _ b: String) -> Match { Matcher.compare(Matcher.signature(a), Matcher.signature(b)) }
        for (a, b) in [("Standard gipsplate", "GIPSPLATE 13X1200X2400MM"), ("Norgips standard 13x1200x2400", "Gyproc normal 13x1200x2400"), ("GN13 1200x2400", "Gipsplate 13 mm"), ("OSB-3 12MM", "Osb plate 12 mm 1220x2440"),
                       ("K-VIRKE 48X98 C24", "Konstruksjonsvirke gran 48x98 c24"), ("Sort", "SORT"), ("TEC7 HVIT 310ML", "Tec 7 fugemasse hvit 310 ml")] { XCTAssertEqual(same(a, b), .same, "\(a) / \(b)") }
        for (a, b) in [("Gipsplate standard 13mm", "Våtromsgips 13mm"), ("Gipsplate 13mm", "Gipsplate 6mm"), ("K-virke 48x98", "K-virke 48x148"), ("OSB 12mm", "OSB 18mm"), ("Tec7 hvit", "Tec7 svart")] { XCTAssertEqual(same(a, b), .different, "\(a) / \(b)") }
    }

    /// Det Anders hadde på telefonen: antall mangler, feil gruppe og to utgaver av samme butikk.
    func testOldDataIsRepaired() {
        var d = AppData(); d.version = 1; let p = Project(name: "Tak"); d.projects = [p]; d.everydayProjectID = p.id
        let text = "Obs BYGG\n12.12.2026\nTappestykke sort  298,00\nAntall: 2 stk  149,00 kr/stk\nTakrenne 3 meter  980,00\nAntall: 4 stk  245,00 kr/stk\nTotalt  1278,00\nBankAxept  1278,00"
        let bad = Product(name: "Tappestykke sort", group: "Tørkepapir", aliases: ["tappestykke svart"])
        let mine = Product(name: "Takrenne 3 meter", group: "Panel og listverk", aliases: ["takrenne 3 meter"], edited: true)
        let milk = Product(name: "Klar for henting", group: "Melk", aliases: ["transparent for henting"])
        var a = Receipt(projectID: p.id, store: "Obs", storeType: .dagligvare, categoryID: "mat", date: now, total: 127_800); a.pages = ["x"]; a.text = text
        a.lines = [ReceiptLine(raw: "", name: "Tappestykke sort", total: 29_800, productID: bad.id), ReceiptLine(raw: "", name: "Takrenne 3 meter", total: 98_000, productID: mine.id)]
        var b = Receipt(projectID: p.id, store: "jysk", storeType: .interior, date: now, total: 129_900); b.pages = ["y"]
        b.text = "JYSK\n14.12.2026\nBenkbord STED m/oppbevaring beige\nklar for henting\n1 299,00\nTotalt 1 299,00"
        b.lines = [ReceiptLine(raw: "", name: "Klar for henting", total: 129_900, productID: milk.id)]
        d.products = [bad, mine, milk]; d.receipts = [a, b]
        d.improve()
        XCTAssertEqual(d.receipts.map(\.store), ["Obs BYGG", "JYSK"]); XCTAssertEqual(d.receipts[0].storeType, .byggevare); XCTAssertEqual(d.receipts[0].categoryID, "bolig")
        XCTAssertEqual(d.receipts[0].lines.map(\.quantity), [2, 4]); XCTAssertEqual(d.receipts.map(\.lineSum), [127_800, 129_900])
        XCTAssertEqual(d.receipts[1].lines[0].name.prefix(8), "Benkbord")
        XCTAssertEqual(d.product(d.receipts[0].lines[0].productID)?.group, "Takrenner og nedløp"); XCTAssertEqual(d.product(d.receipts[1].lines[0].productID)?.group, "Møbler")
        XCTAssertEqual(d.product(mine.id)?.group, "Kledning og panel")   // brukerens eget valg står, bare med nytt navn
        XCTAssertFalse(d.products.contains { $0.group == "Melk" || $0.group == "Tørkepapir" })
        let once = d.receipts; d.improve(); XCTAssertEqual(once, d.receipts)
    }

    func testAppLearnsGroups() {
        var d = AppData()
        let a = d.resolveProduct(name: "Dingseboms 20mm", ean: nil, store: .byggevare), b = d.resolveProduct(name: "Dingseboms 40mm rød", ean: nil, store: .byggevare)
        XCTAssertEqual(d.product(a)?.group, "Andre byggevarer"); XCTAssertEqual(d.unsorted.count, 2)
        var p = d.product(a)!; p.group = "Kabel og ledning"
        XCTAssertEqual(d.teach(p), 1); XCTAssertEqual(d.product(b)?.group, "Kabel og ledning")
        let c = d.resolveProduct(name: "DINGSEBOMS 60MM", ean: nil, store: .bil)
        XCTAssertEqual(d.product(c)?.group, "Kabel og ledning")
    }

    // MARK: Oppslag hos butikken

    func testLookupFindsRealProduct() {
        let u = Lookup.search("Selvbygg sort", store: "Obs BYGG", type: .byggevare)!.absoluteString
        XCTAssertTrue(u.contains("site:obsbygg.no") || u.contains("site%3Aobsbygg.no"), u); XCTAssertTrue(u.contains("Selvbygg"))
        var p = Lookup.Page(url: "https://duckduckgo.com/?q=x")
        p.links = [.init(text: "Isola Selvbygger takbelegg 7 meter | Obs BYGG", url: "https://www.obsbygg.no/tak/takpapp-og-shingel/2375301"),
                   .init(text: "https://www.obsbygg.no › tak", url: "https://www.obsbygg.no/tak/takpapp-og-shingel/2375301"),
                   .init(text: "Takfug Casco RoofSeal", url: "https://www.obsbygg.no/maling/lim/2389135"),
                   .init(text: "Selvbygg sort hos en annen", url: "https://www.example.com/selvbygg-sort"), .init(text: "Selvbygg", url: "https://duckduckgo.com/?q=y")]
        XCTAssertEqual(Lookup.hits(p, name: "Selvbygg sort", store: "Obs BYGG", type: .byggevare).map(\.title), ["Isola Selvbygger takbelegg 7 meter"])
        p.links = [.init(text: "Entremøbler til inngangspartiet", url: "https://jysk.no/inngangsparti/entremobler"), .init(text: "Benk BADSTED m/oppbevaring beige stoff - JYSK", url: "https://jysk.no/a/benk-badsted-beige"),
                   .init(text: "Benk BADSTED m/oppbevaring fløyel svart", url: "https://jysk.no/a/benk-badsted-svart"), .init(text: "Reolsystemmodul GEDSTED skap beige", url: "https://jysk.no/a/gedsted")]
        XCTAssertEqual(Lookup.hits(p, name: "Benkbord STED med oppbevaring, beige", store: "JYSK", type: .interior).first?.title, "Benk BADSTED m/oppbevaring beige stoff")
        XCTAssertNil(Lookup.product(Lookup.Page(url: "https://duckduckgo.com/?q=x", heading: "Søk")))
        XCTAssertEqual(Lookup.product(Lookup.Page(url: "https://www.obsbygg.no/tak/1", name: "Isola Selvbygger takbelegg 7 meter")), "Isola Selvbygger takbelegg 7 meter")
        for (t, v) in [("599", 59_900), ("1 299,00 kr", 129_900), ("599.90", 59_990), ("1\u{00a0}299,-", 129_900)] { XCTAssertEqual(Lookup.price(t), v, t) }
        XCTAssertNil(Lookup.price("ukjent"))
        XCTAssertTrue(Lookup.isSearch("https://www.google.com/search?q=x")); XCTAssertTrue(Lookup.isSearch("https://consent.google.no/m")); XCTAssertFalse(Lookup.isSearch("https://www.obsbygg.no/google")); XCTAssertTrue(Lookup.isBlocked("https://www.google.com/sorry/index?x"))
        XCTAssertTrue(u.hasPrefix("https://www.google.com/search")); XCTAssertTrue(Lookup.search("x", store: "JYSK", type: .interior, engine: .duck)!.absoluteString.hasPrefix("https://duckduckgo.com/"))
    }

    func testIdentifiedProductIsRemembered() {
        var d = AppData(); let p = Project(name: "Tak"); d.projects = [p]
        func buy(_ n: String, _ store: String, _ day: Int) -> UUID {
            var r = Receipt(projectID: p.id, store: store, storeType: .byggevare, date: now.addingTimeInterval(Double(-day) * 86400), total: 59_900)
            r.lines = [ReceiptLine(raw: n, name: n, total: 59_900)]; d.link(&r); d.receipts.append(r); return r.lines[0].productID!
        }
        let a = buy("Dingseboms 20mm", "Obs BYGG", 3)
        XCTAssertEqual(d.unsorted.map(\.id), [a]); XCTAssertEqual(d.lastPurchase(of: a)?.receipt.store, "Obs BYGG")
        d.identify(a, name: "Isola Selvbygger takbelegg 7 meter", link: "https://x.no/1", crumbs: ["Tak", "Takpapp og shingel"])
        XCTAssertEqual(d.product(a)?.name, "Isola Selvbygger takbelegg 7 meter"); XCTAssertEqual(d.product(a)?.group, "Takpapp og underlag"); XCTAssertTrue(d.unsorted.isEmpty)
        XCTAssertEqual(buy("DINGSEBOMS 20MM", "Obs BYGG", 1), a)     // samme tekst neste gang
        // En annen butikk bruker et annet navn, men brukeren finner samme vare: da blir de én.
        let b = buy("Dings xyz", "Byggmax", 0); XCTAssertNotEqual(a, b)
        XCTAssertEqual(d.identify(b, name: "Isola Selvbygger takbelegg 7 meter", link: nil), a)
        XCTAssertEqual(d.stat(for: a)?.purchases.count, 3); XCTAssertNil(d.product(b))
        // Ukjent avdeling: navnet blir riktig, og appen slutter å spørre.
        let c = buy("Fnugg abc", "Byggmax", 0); d.identify(c, name: "Fnuggelur 3000", link: nil); XCTAssertTrue(d.unsorted.isEmpty)
        XCTAssertEqual(Catalog.classify("Benk BADSTED m/oppbevaring beige stoff"), "Møbler")
    }

    func testDifferentProductsStayApart() {
        func same(_ a: String, _ b: String) -> Match { Matcher.compare(Matcher.signature(a), Matcher.signature(b)) }
        for (a, b) in [("Tine lettmelk", "Tine lettmelk kakao"), ("Isola selvbygger takpapp", "Isola selvbygger takpapp skifer"), ("Tine yoghurt jordbær", "Tine yoghurt skogsbær"), ("Grandiosa original", "Grandiosa pepperoni")] { XCTAssertNotEqual(same(a, b), .same, "\(a) / \(b)") }
    }

    func testPayslip() {
        let list = "Nordlys Bygg AS\nLønnsslipp for desember 2026\nAnsatt: Kari Nordmann\nUtbetalingsdato  12.12.2026\nFastlønn        45 000,00   540 000,00\nOvertid          3 200,00\nBruttolønn      48 200,00   561 000,00\nSkattetrekk    -14 460,00   168 000,00\nNetto utbetalt  33 740,00"
        let table = "Bergen kommune\nLønnsspesifikasjon\nUtbetalt dato 12.12.2026\nBrutto          Skattetrekk       Netto utbetalt\n48 200,00       14 460,00         33 740,00"
        for t in [list, table] {
            XCTAssertTrue(PayslipParser.looksLikePayslip(t))
            var rows: [TextFragment] = []
            for (i, l) in t.components(separatedBy: "\n").enumerated() { for m in Rx.all(#"\S+(?: \S+)*"#, in: l) {
                let at = l.distance(from: l.startIndex, to: l.range(of: m[0])!.lowerBound)
                rows.append(TextFragment(text: m[0], box: Box(x: Double(at) / 60, y: Double(i) * 0.05, w: Double(m[0].count) / 60, h: 0.03)))
            } }
            let p = PayslipParser.parse(fragments: rows, now: now)
            XCTAssertEqual(p.gross, 4_820_000, t); XCTAssertEqual(p.tax, 1_446_000, t); XCTAssertEqual(p.net, 3_374_000, t)
            XCTAssertEqual(p.date.map { Fmt.shortDate($0) }, "12.12.2026"); XCTAssertEqual(p.employer, t == list ? "Nordlys Bygg AS" : "Bergen kommune")
            XCTAssertTrue(PayslipParser.combine([p, p, p]).unsure.isEmpty)
            var q = p; q.net = 1; XCTAssertTrue(PayslipParser.combine([p, q]).unsure.contains("net"))
        }
        XCTAssertFalse(PayslipParser.looksLikePayslip("KIWI\nMelk 20,00\nTotalt 20,00"))
    }

    func testPayslipReplacesFixedIncome() {
        var d = AppData()
        let start = Fmt.calendar.date(byAdding: .month, value: -1, to: now)!
        d.recurring = [Recurring(title: "Lønn", amount: 3_000_000, isIncome: true, categoryID: "lonn", start: start)]
        d.postRecurring(now: now.addingTimeInterval(-86400 * 5))
        XCTAssertEqual(d.entries.count, 1)
        func slip(_ date: Date) -> Entry { Entry(title: "Lønn", amount: 3_374_000, isIncome: true, categoryID: "lonn", date: date, payslip: Payslip(employer: "X", gross: 4_820_000, tax: 1_446_000, pages: ["a"])) }
        XCTAssertTrue(d.addPayslip(slip(start.addingTimeInterval(86400))))               // allerede ført
        XCTAssertTrue(d.addPayslip(slip(now.addingTimeInterval(-86400 * 2))))            // føres om to dager
        d.postRecurring(now: now.addingTimeInterval(86400))
        XCTAssertEqual(d.entries.count, 2); XCTAssertEqual(d.entries.map(\.amount), [3_374_000, 3_374_000]); XCTAssertEqual(d.imageNames, ["a", "a"])
        XCTAssertFalse(d.addPayslip(slip(now.addingTimeInterval(-86400 * 100)))); XCTAssertEqual(d.entries.count, 3)
        // Lønnsslippen følger med til de andre telefonene
        var other = AppData(), base: Household.Records = [:]
        Household.receive(Household.split(d).mapValues { Optional($0) }, into: &other, base: &base)
        XCTAssertEqual(Set(other.entries), Set(d.entries))
    }
}
