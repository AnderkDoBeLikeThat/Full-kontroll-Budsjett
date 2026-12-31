import XCTest
#if canImport(FullKontroll)
@testable import FullKontroll
#endif

final class CoreTests: XCTestCase {
    /// Raden «9 stk x 49,90» var usynlig for alle lesingene. Da skal appen spørre, ikke tro at det var én.
    func testLostCountRowIsAsked() {
        let text = "BILTEMA\nKvittering 1043 12.03.2026\nARBEIDSHANSKER STR 10  478,80\n12 stk x 39,90\nSPYLERVÆSKE 4L  449,10\nTOTALT NOK  927,90\nBankAxept  927,90"
        let r = Consensus.combine(Array(repeating: ReceiptParser.parse(text: text), count: 3))
        XCTAssertEqual(r.total, 92_790)
        XCTAssertTrue(r.doubts.contains { if case .quantity = $0.field { return $0.quantities == [1, 9] }; return false }, "\(r.doubts)")
        XCTAssertTrue(ReceiptParser.likelyCounts(2_540).isEmpty && ReceiptParser.likelyCounts(4_990).isEmpty)
    }

    let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 12))!
    func day(_ y: Int, _ m: Int, _ d: Int) -> Date { Fmt.calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))! }
    func same(_ a: Date?, _ b: Date, _ line: UInt = #line) {
        XCTAssertNotNil(a, line: line)
        if let a { XCTAssertEqual(Fmt.shortDate(a), Fmt.shortDate(b), line: line) }
    }

    // MARK: Formatering

    func testFormat() {
        XCTAssertEqual(Fmt.kr(123_450), "1\u{00A0}234,50\u{00A0}kr")
        XCTAssertEqual(Fmt.kr(5), "0,05\u{00A0}kr")
        XCTAssertEqual(Fmt.kr(-99_900, exact: false), "−999\u{00A0}kr")
        XCTAssertEqual(Fmt.parse("1 234,50"), 123_450)
        XCTAssertEqual(Fmt.parse("1.234,50 kr"), 123_450)
        XCTAssertEqual(Fmt.parse("99,-"), 9_900)
        XCTAssertEqual(Fmt.parse("12.5"), 1_250)
        XCTAssertNil(Fmt.parse("abc"))
        XCTAssertEqual(Fmt.number(0.845), "0,845")
        XCTAssertEqual(Fmt.number(10), "10")
        XCTAssertEqual(Fmt.number(2.05), "2,05")
    }

    // MARK: Kvitteringer

    let rema = """
        REMA 1000 GRÜNERLØKKA
        Thorvald Meyers gate 12
        0555 OSLO
        Org.nr NO 987 654 321 MVA
        Salgskvittering 48213     12.03.2026 17:45

        TINE RØMME 35% 300G        15%      27,90
        KJØTTDEIG 14% 400G         15%      59,90
        BANAN
          0,845 kg x 24,90 kr/kg   15%      21,04
        COCA-COLA 1,5L             15%      65,80
          2 x 32,90
        PANT                                 6,00
        TOALETTPAPIR LAMBI 8PK     25%      54,90
        RABATT                             -10,00
        POSE                       25%       4,50
        Sum 8 varer                        230,04
        Bank:                              230,04
        MVA %    Grunnlag    MVA     Total
        15,00%   151,86     22,78   174,64
        25,00%    39,52      9,88    49,40
        Takk for handelen
        """

    /// Samme vare slått inn to ganger, og antall skrevet på alle måtene butikkene bruker.
    func testCountsAndTwins() {
        let counts = ["  2 stk x 29,90", "  2 x 29,90", "  2 STK à 29,90", "  2 stk á kr 29,90", "  2 x kr 29,90", "  2 stk 29,90/stk", "  2 stk 29,90 kr/stk", "  2 STK X 29.90", "  2xkr29,90", "  2stk x29,90", "  2 @ 29,90", "  2 stk", "  2 STK.", "  Antall: 2", "  Ant. 2 stk", "  2 stk 29,90", "  2stk", "  2 stk.  à  29,90", "  2 St x 29,90", "  2 stykk", "  2 stk (29,90)", "  2 stk a 29,90", "  2 x 29,90 kr", "  2 stk * 29,90", "  2 stk = 59,80", "  2 pk x 29,90", "  2,000 stk x 29,90", "  kr 29,90 x 2", "  29,90 x 2 stk", "  2 stk pr 29,90", "  2 stk - 29,90", "  2 Stk x 29,90 15%"]
        func make(_ item: String) -> String { """
            REMA 1000 GRÜNERLØKKA
            Salgskvittering 48213     12.03.2026 17:45

            ROSENKÄL 400G              15%      29,90
            ROSENKÅL 400G              15%      29,90
            \(item)
            LETTMELK 1L                15%      21,90
            Sum 5 varer                        141,50
            Bank:                              141,50
            """ }
        var bad: [String] = []
        func run(_ label: String, _ t: String, _ ask: Bool = false) {
            let r = ReceiptParser.parse(text: t, now: now), p = r.lines.first { $0.name.lowercased().contains("potet") }
            let ok = r.exact && r.lines.count == 4 && p?.quantity == 2 && p?.total == 5_980 && r.lines.prefix(2).allSatisfy { $0.name == "Rosenkål 400 g" && $0.total == 2_990 } && p?.name == "Potet 1,5 kg kokefast"
            if !ok { bad.append(label + " -> " + r.lines.map { "\($0.name)|\($0.quantity) \($0.unit)|\($0.total)" }.joined(separator: "; ")) }
        }
        for c in counts { run("under " + c, make("POTET 1,5KG KOKEFAST       15%      59,80\n" + c)) }
        for c in ["2 stk x 29,90", "2 x 29,90", "2 stk à 29,90"] {
            run("navn først " + c, make("POTET 1,5KG KOKEFAST\n  " + c + "   15%   59,80"))
            run("samme rad " + c, make("POTET 1,5KG KOKEFAST  " + c + "   59,80"))
        }
        for t in ["2 POTET 1,5KG KOKEFAST      59,80", "2 stk POTET 1,5KG KOKEFAST      59,80", "2x POTET 1,5KG KOKEFAST      59,80", "POTET 1,5KG KOKEFAST  2 stk     59,80", "POTET 1,5KG KOKEFAST 2stk     59,80", "POTET 1,5KG KOKEFAST 2 STK  15%   59,80", "POTET 1,5KG KOKEFAST x2     59,80", "POTET 1,5KG KOKEFAST 2 x     59,80", "POTET 1,5KG KOKEFAST   2   29,90   59,80"] { run("rad " + t, make(t)) }
        XCTAssertTrue(bad.isEmpty, "\n" + bad.joined(separator: "\n"))
        let r = ReceiptParser.parse(text: make("POTET 1,5KG KOKEFAST  2 stk     59,80"), now: now), g = ReceiptLine.grouped(r.lines)
        XCTAssertEqual(g.count, 3); XCTAssertEqual(g[0].count, 2); XCTAssertEqual(g[0].line.quantity, 2); XCTAssertEqual(g[0].line.total, 5_980)
        // En lesing som mistet den ene av to like linjer, skal rettes av de andre.
        let whole = make("POTET 1,5KG KOKEFAST  2 stk     59,80"), cutOff = whole.replacingOccurrences(of: "ROSENKÄL 400G              15%      29,90\n", with: "")
        let c = Consensus.combine([cutOff, cutOff, whole].map { ReceiptParser.parse(text: $0, now: now) }, now: now)
        XCTAssertEqual(c.lines.filter { $0.name == "Rosenkål 400 g" }.count, 2); XCTAssertTrue(c.exact)
    }

    func testNorwegianLetters() {
        for (a, b) in [("ROSENKÆL 400G", "ROSENKÅL 400G"), ("ROSENKÄL", "ROSENKÅL"), ("Rosenkæl", "Rosenkål"), ("BLOMKAL", "BLOMKÅL"), ("BLÄBÆR 125G", "BLÅBÆR 125G"), ("JORDBÅR", "JORDBÆR"), ("JORDBÄR", "JORDBÆR"), ("PÄRER", "PÆRER"), ("RØDKÄL", "RØDKÅL"), ("HÄNDSÄPE", "HÅNDSÅPE"), ("SPYLERVÆSKE", "SPYLERVÆSKE"), ("STÆLULL", "STÅLULL"), ("GRONNSAKER", "GRØNNSAKER"), ("TØRRGJÄR", "TØRRGJÆR"), ("KYLLINGLÆR", "KYLLINGLÅR"), ("FÄRIKÄL", "FÅRIKÅL"), ("NYPOTETER", "NYPOTETER"), ("LÆRKEN", "LÆRKEN"), ("SKJÆREFJØL", "SKJÆREFJØL"), ("TINE RØMME", "TINE RØMME"), ("KÄLROT", "KÅLROT"), ("PÆLEGG", "PÅLEGG"), ("VÆRRULL", "VÅRRULL"), ("Storgata 12", "Storgata 12"), ("KJÆRNEMELK", "KJÆRNEMELK"), ("SMÆGODT", "SMÅGODT"), ("ÆNGLAMARK", "ÆNGLAMARK"), ("GJÆRBAKST", "GJÆRBAKST")] { XCTAssertEqual(Spelling.fix(a), b) }
        var d = AppData(); d.version = 2; let p = Project(name: "Hjem"); d.projects = [p]; d.everydayProjectID = p.id
        for n in ["Rosenkæl 400 g", "Rosenkål 400 g"] { var r = Receipt(projectID: p.id, store: "REMA 1000", storeType: .dagligvare, date: now, total: 2_990); r.lines = [ReceiptLine(raw: n, name: n, total: 2_990)]; d.link(&r); d.receipts.append(r) }
        d.improve(); XCTAssertEqual(d.products.map(\.name), ["Rosenkål 400 g"]); XCTAssertEqual(d.receipts.map { $0.lines[0].name }, ["Rosenkål 400 g", "Rosenkål 400 g"])
    }

    func testRema() {
        let r = ReceiptParser.parse(text: rema, now: now)
        XCTAssertEqual(r.kind, .receipt)
        XCTAssertEqual(r.store, "REMA 1000"); XCTAssertEqual(r.storeType, .dagligvare)
        same(r.date, day(2026, 3, 12))
        XCTAssertEqual(r.total, 23_004)
        XCTAssertEqual(r.lines.count, 7, r.lines.map { "\($0.name)=\($0.total)" }.joined(separator: "; "))
        XCTAssertTrue(r.balances)
        XCTAssertEqual(r.vat, 3_266)
        guard r.lines.count == 7 else { return }
        XCTAssertEqual(r.lines[0].name, "Tine rømme 35% 300 g")
        XCTAssertEqual(r.lines[2].quantity, 0.845); XCTAssertEqual(r.lines[2].unit, "kg"); XCTAssertEqual(r.lines[2].total, 2_104)
        XCTAssertEqual(r.lines[3].quantity, 2); XCTAssertEqual(r.lines[3].total, 6_580)
        XCTAssertTrue(r.lines[4].isDeposit)
        XCTAssertEqual(r.lines[5].total, 4_490); XCTAssertEqual(r.lines[5].discount, 1_000)
    }

    let byggmax = """
        Byggmax Alnabru
        Kvittering nr 5521   Dato: 05.04.2026  10:12
        OSB-3 PLATE 12X1220X2440MM
        7391234567890   12 STK x 249,00     2 988,00
        TEC7 FUGEMASSE HVIT 310ML   10 x 159,00   1 590,00
        AVLØPSRØR 110MM 2M     2 stk    189,00     378,00
        TRESKRUE 4,2X55 250STK            129,00
        TOTALT NOK                       5 085,00
        BankAxept                        5 085,00
        Herav MVA                        1 017,00
        """

    func testByggmax() {
        let r = ReceiptParser.parse(text: byggmax, now: now)
        XCTAssertEqual(r.store, "Byggmax"); XCTAssertEqual(r.storeType, .byggevare)
        XCTAssertEqual(r.total, 508_500); XCTAssertTrue(r.balances, "\(r.lineSum)")
        XCTAssertEqual(r.vat, 101_700)
        XCTAssertEqual(r.lines.map(\.quantity), [12, 10, 2, 1])
        XCTAssertEqual(r.lines.first?.ean, "7391234567890")
        XCTAssertEqual(Catalog.classify(r.lines[0].name), "OSB-plater")
        XCTAssertEqual(Catalog.classify(r.lines[1].name), "Fugemasse")
        XCTAssertEqual(Catalog.classify(r.lines[2].name), "Avløpsrør")
        XCTAssertEqual(Catalog.classify(r.lines[3].name), "Skruer")
        same(r.date, day(2026, 4, 5))
    }

    func testCoopFormats() {
        let r = ReceiptParser.parse(text: """
            COOP EXTRA STORO
            Vitaminveien 7, 0485 Oslo
            Tlf 22 00 00 00
            2 stk x 19,90
            NORVEGIA 1KG                 139,90
            RØMME LETT Q 18% 300G         24,90
            2 x MELK LETT 1L              41,80
            EGG 12STK                     45,90
            FERSK LAKSEFILET
            400 G                         99,00
            Kvikk Lunsj 3 for 2           59,80
            Medlemstilbud                 19,90-
            Delsum                       391,40
            Å betale                     391,40
            Visa 391,40
            01.11.26 14:20 Kasse 3
            """, now: now)
        XCTAssertEqual(r.store, "Coop Extra")
        XCTAssertEqual(r.total, 39_140)
        XCTAssertTrue(r.balances, r.lines.map { "\($0.name)=\($0.total)" }.joined(separator: "; "))
        XCTAssertEqual(r.lines.first { $0.name.lowercased().contains("melk") }?.quantity, 2)
        XCTAssertEqual(r.lines.first { $0.name.hasPrefix("Egg") }?.quantity, 1)
        same(r.date, day(2026, 11, 1))
    }

    func testRestaurantAndFuel() {
        let r = ReceiptParser.parse(text: """
            McDonald's Storgata
            20.12.2026 18:02
            2 Big Mac              158,00
            1 Pommes frites stor    49,00
            Total inkl mva         207,00
            """, now: now)
        XCTAssertEqual(r.storeType, .servering); XCTAssertEqual(r.total, 20_700)
        XCTAssertEqual(r.lines.map(\.quantity), [2, 1])
        let f = ReceiptParser.parse(text: """
            Circle K Sinsen
            2026-05-17 08:11
            BLYFRI 95
            41,20 L x 21,39 kr/L       881,27
            SUM                        881,27
            """, now: now)
        XCTAssertEqual(f.storeType, .drivstoff); XCTAssertTrue(f.balances)
        XCTAssertEqual(f.lines.first?.quantity, 41.2); XCTAssertEqual(f.lines.first?.unit, "l")
        XCTAssertEqual(Catalog.classify(f.lines[0].name, store: .drivstoff), "Drivstoff")
        same(f.date, day(2026, 5, 17))
    }

    func testInformationalDiscountIsNotSubtracted() {
        let r = ReceiptParser.parse(text: """
            KIWI 505 TORSHOV
            GULOST 1KG             99,90
            Rabatt                 20,00
            KNEKKEBRØD             29,90
            SUM                   129,80
            03.03.2026
            """, now: now)
        XCTAssertTrue(r.balances)
        XCTAssertEqual(r.lines.count, 2)
    }

    func testUnknownStoreIsClassifiedFromItems() {
        let r = ReceiptParser.parse(text: """
            HANSENS JERNVARE AS
            10.02.2026
            GIPSPLATE 13MM 1200X2400   4 x 119,00   476,00
            GIPSSKRUER 1000 STK        149,00
            SUM 625,00
            """, now: now)
        XCTAssertEqual(r.store, "Hansens Jernvare AS"); XCTAssertEqual(r.storeType, .byggevare); XCTAssertTrue(r.balances)
    }

    // MARK: Faktura

    let invoice = """
        Rørlegger Pettersen AS                         FAKTURA
        Org.nr 912 345 678 MVA
        Fakturanummer:   100234
        Fakturadato:     01.10.2026
        Forfallsdato:    15.10.2026
        Beskrivelse              Antall   Enhet   Pris     Beløp
        Arbeidstimer rørlegger    4        timer   950,00   3 800,00
        Avløpsrør PP 110 mm       2        stk     189,00     378,00
        Netto                                               4 178,00
        MVA 25%                                             1 044,50
        Å betale                                            5 222,50
        Kontonummer: 1503.40.12345
        KID: 1002345
        """

    func testInvoice() {
        XCTAssertFalse(InvoiceParser.validAccount("12345678901"))
        XCTAssertTrue(InvoiceParser.validAccount("8601 11 17947"))
        XCTAssertTrue(InvoiceParser.validKID("1234567897"))
        let r = ReceiptParser.parse(text: invoice.replacingOccurrences(of: "1503.40.12345", with: "8601.11.17947")
            .replacingOccurrences(of: "KID: 1002345", with: "KID: 1234567897"), now: now)
        XCTAssertEqual(r.kind, .invoice)
        XCTAssertEqual(r.total, 522_250)
        XCTAssertEqual(r.invoice?.number, "100234")
        XCTAssertEqual(r.invoice?.kid, "1234567897")
        XCTAssertEqual(r.invoice?.account, "8601.11.17947")
        same(r.invoice?.due, day(2026, 10, 15)); same(r.date, day(2026, 10, 1))
        XCTAssertEqual(r.lines.count, 2, r.lines.map(\.name).joined(separator: ";"))
        XCTAssertTrue(r.balances, "\(r.lineSum)")
        XCTAssertEqual(r.lines.map(\.quantity), [4, 2])
        XCTAssertEqual(r.store, "Rørlegger Pettersen AS")
    }

    // MARK: Rader fra bildet

    func testRowsFromTiltedFragments() {
        func f(_ t: String, _ x: Double, _ y: Double, _ w: Double) -> TextFragment {
            TextFragment(text: t, box: Box(x: x, y: y + 0.03 * (x + w / 2), w: w, h: 0.02), slope: 0.03)
        }
        let rows = ReceiptParser.rows(from: [f("27,90", 0.8, 0.10, 0.1), f("RØMME 300G", 0.1, 0.10, 0.3), f("BANAN", 0.1, 0.125, 0.2), f("10,00", 0.8, 0.125, 0.1)])
        XCTAssertEqual(rows.map(\.text), ["RØMME 300G  27,90", "BANAN  10,00"])
    }

    func testOverlappingPagesAreNotCountedTwice() {
        func page(_ t: [String], _ p: Int) -> [TextFragment] {
            t.enumerated().map { TextFragment(text: $1, box: Box(x: 0.1, y: 0.05 * Double($0 + 1), w: 0.8, h: 0.03), page: p) }
        }
        let rows = ReceiptParser.rows(from: page(["KIWI", "MELK 1L 20,00", "BRØD GROVT 30,00", "OST GULOST 90,00"], 0)
            + page(["BRØD GROVT 30,00", "OST GULOST 90,00", "SUM 140,00"], 1))
        XCTAssertEqual(rows.count, 5)
        XCTAssertTrue(ReceiptParser.parse(rows: rows, now: now).balances)
    }

    // MARK: Flere lesinger

    func testConsensusRepairsMisreadAmount() {
        let good = rema
        let bad = rema.replacingOccurrences(of: "59,90", with: "69,90")
        let c = Consensus.combine([bad, bad, good].map { ReceiptParser.parse(text: $0, now: now) }, now: now)
        XCTAssertTrue(c.balances)
        XCTAssertEqual(c.lines.first { $0.name.hasPrefix("Kjøttdeig") }?.total, 5_990)
        XCTAssertTrue(c.doubts.isEmpty, "\(c.doubts.map(\.question))")
    }

    func testConsensusAddsMissedLine() {
        let a = rema.replacingOccurrences(of: "59,90", with: "")
        let b = rema.replacingOccurrences(of: "27,90", with: "")
        let c = Consensus.combine([a, a, b].map { ReceiptParser.parse(text: $0, now: now) }, now: now)
        XCTAssertTrue(c.balances, "\(c.lineSum)")
    }

    func testConsensusAsksWhenUnsure() {
        let a = rema.replacingOccurrences(of: "59,90", with: "69,90"), b = rema.replacingOccurrences(of: "59,90", with: "89,90")
        let c = Consensus.combine([a, b].map { ReceiptParser.parse(text: $0, now: now) }, now: now)
        XCTAssertFalse(c.balances)
        XCTAssertTrue(c.doubts.contains { if case .amount = $0.field { return true } else { return false } })
        XCTAssertTrue(c.doubts.contains { $0.field == .missing })
        let empty = Consensus.combine([ReceiptParser.parse(text: "xx", now: now)], now: now)
        XCTAssertTrue(empty.doubts.contains { $0.field == .total })
    }

    // MARK: Like varer

    func check(_ a: String, _ b: String, _ m: Match, line: UInt = #line) {
        XCTAssertEqual(Matcher.compare(Matcher.signature(a), Matcher.signature(b)), m, "\(a) / \(b)", line: line)
        XCTAssertEqual(Matcher.compare(Matcher.signature(b), Matcher.signature(a)), m, "\(b) / \(a)", line: line)
    }

    func testMatching() {
        check("OSB-3 PLATE 12X1220X2440MM", "OSB plate 12 mm 1220x2440", .same)
        check("OSB PLATE 12X1220X2440", "OSB 12x122x244", .same)
        check("OSB PLATE 12X1220X2440", "OSB PLATE 15X1220X2440", .different)
        check("TEC7 FUGEMASSE HVIT 310ML", "TEC 7 hvit", .same)
        check("Tec-7 hvit 310 ml", "Fugemasse Tec7 hv", .same)
        check("TEC7 HVIT", "TEC7 SVART", .different)
        check("TINE RØMME 35% 300G", "Rømme Tine 35% 300 g", .same)
        check("TINE RØMME 35% 300G", "TINE LETTRØMME 18% 300G", .different)
        check("NORVEGIA 1KG", "JARLSBERG 1KG", .different)
        check("COCA-COLA 1,5L", "COCA COLA ZERO 1,5L", .different)
        check("COCA-COLA 1,5L", "Coca-Cola 1.5 l", .same)
        check("COCA-COLA 0,5L", "Coca-Cola 1.5 l", .different)
        check("AVLØPSRØR 110MM 2M", "Avløpsrør 110 mm 2 m", .same)
        check("AVLØPSRØR 110MM", "AVLØPSRØR 75MM", .different)
        check("BLYFRI 95", "BLYFRI 98", .different)
        check("BANAN", "BANANER", .same)
        check("Kjøttdeig 400g", "Kjøttdeig storfe 400g", .same)
        check("Fugemasse", "TEC7 hvit", .maybe)
    }

    func testClassify() {
        let cases: [(String, String)] = [
            ("LETTRØMME 300G", "Rømme"), ("TOMATSUPPE", "Supper og ferdigmat"), ("EPLEJUICE 1L", "Juice og saft"), ("PEPPERKAKER", "Kaker og boller"),
            ("GRANDIOSA ORIG", "Pizza"), ("GIPSSKRUER 38MM", "Skruer"), ("SANITÆRSILIKON HVIT", "Fugemasse"), ("BLEIER STR 4", "Bleier"),
            ("VARMEKABEL 10M", "Varme og ventilasjon"), ("MASKERINGSTAPE 38MM", "Teip"), ("KYLLINGFILET 800G", "Kylling og kalkun"),
            ("PAPRIKA RØD", "Andre grønnsaker"), ("HVITLØK", "Løk"), ("KATTEMAT", "Dyremat"), ("GROVBRØD", "Brød"), ("ISOPORLIM", "Lim"),
            ("48X98 C24 JUSTERT", "Konstruksjonsvirke"), ("SMÅGODT", "Godteri"), ("LADY PURE COLOR 3L", "Maling"), ("SPARKELSPADE", "Maleutstyr")
        ]
        for (n, g) in cases { XCTAssertEqual(Catalog.classify(n), g, n) }
        XCTAssertNil(Catalog.classify("XQZW 77"))
    }

    // MARK: Data

    func sample() -> AppData {
        var d = AppData()
        let p1 = Project(name: "Dagligdags"), p2 = Project(name: "Oppussing av kjeller")
        d.projects = [p1, p2]
        func add(_ store: String, _ type: StoreType, _ date: Date, _ p: Project, _ lines: [(String, Double, String, Ore)]) {
            var r = Receipt(projectID: p.id, store: store, storeType: type, categoryID: type.defaultCategory, date: date, total: lines.reduce(0) { $0 + $1.3 })
            r.lines = lines.map { ReceiptLine(raw: $0.0, name: $0.0, quantity: $0.1, unit: $0.2, total: $0.3) }
            d.link(&r); d.receipts.append(r)
        }
        add("Byggmax", .byggevare, day(2026, 3, 5), p2, [("OSB-3 PLATE 12X1220X2440MM", 8, "stk", 199_200), ("TEC7 HVIT 310ML", 4, "stk", 63_600)])
        add("Obs BYGG", .byggevare, day(2026, 3, 20), p2, [("Osb plate 12 mm 1220x2440", 4, "stk", 107_600), ("Tec 7 fugemasse hvit", 6, "stk", 107_400), ("Silikon transparent", 2, "stk", 15_800)])
        add("KIWI", .dagligvare, day(2026, 12, 2), p1, [("Tine rømme 35% 300g", 1, "stk", 2_790)])
        add("REMA 1000", .dagligvare, day(2026, 12, 20), p1, [("Rømme Tine 35% 300 g", 2, "stk", 5_180)])
        return d
    }

    func testProductsMergeAcrossStores() {
        var d = sample()
        let s = d.groupStats(in: .days(day(2026, 3, 1), day(2026, 3, 31)))
        let osb = s.first { $0.id == "OSB-plater" }
        XCTAssertEqual(osb?.products.count, 1); XCTAssertEqual(osb?.total, 306_800); XCTAssertEqual(osb?.quantities.first?.amount, 12)
        let fug = s.first { $0.id == "Fugemasse" }!
        XCTAssertEqual(fug.products.count, 2); XCTAssertEqual(fug.products[0].quantities[0].amount, 10); XCTAssertEqual(fug.total, 186_800)
        XCTAssertEqual(d.cheapest(d.products.first { $0.group == "Rømme" }!.id)?.store, "REMA 1000")
        // Slå sammen og skille igjen
        let a = fug.products[1].product.id, b = fug.products[0].product.id
        d.mergeProducts(a, into: b)
        XCTAssertEqual(d.stat(for: b)?.total, 186_800)
        XCTAssertNil(d.product(a))
        let new = d.splitProduct(b, alias: Matcher.key("Silikon transparent"))
        XCTAssertEqual(d.stat(for: new!)?.total, 15_800)
        XCTAssertEqual(d.stat(for: b)?.total, 171_000)
    }

    func testLineInOtherProject() {
        var d = sample()
        d.receipts[0].lines[1].projectID = d.projects[0].id
        XCTAssertEqual(d.spent(project: d.projects[1].id), 199_200 + 230_800)
        XCTAssertEqual(d.spent(project: d.projects[0].id), 63_600 + 7_970)
        XCTAssertEqual(d.projects.reduce(0) { $0 + d.spent(project: $1.id) }, d.receipts.reduce(0) { $0 + $1.total })
    }

    func testRecurringAndSummary() {
        var d = AppData()
        d.recurring = [Recurring(title: "Lønn", amount: 3_000_000, isIncome: true, categoryID: "lonn", start: day(2026, 10, 12)),
                       Recurring(title: "Husleie", amount: 1_000_000, categoryID: "hus", start: day(2026, 8, 31))]
        XCTAssertEqual(d.postRecurring(now: now), 3 + 4)   // 31.8, 30.9, 31.10, 30.11
        XCTAssertEqual(d.postRecurring(now: now), 0)
        XCTAssertEqual(Fmt.shortDate(d.recurring[1].next(Fmt.calendar)), "31.12.2026")
        let s = d.summary(now: now)
        XCTAssertEqual(s.income, 3_000_000); XCTAssertEqual(s.upcoming, 1_000_000); XCTAssertEqual(s.free, 2_000_000); XCTAssertEqual(s.daysLeft, 2)
        let p = Period.month(containing: day(2026, 3, 5), startDay: 12)
        XCTAssertEqual(p.title, "12.02.2026 – 11.03.2026")
    }

    func testAsk() {
        let d = sample()
        func ask(_ q: String) -> Answer { Ask.answer(q, data: d, now: now) }
        XCTAssertEqual(ask("Hvor mye brukte jeg på fugemasse i mars?").headline, Fmt.kr(186_800))
        XCTAssertEqual(ask("Hvor mange OSB-plater har jeg kjøpt?").headline, "12\u{00A0}stk")
        XCTAssertEqual(ask("Når kjøpte jeg tec7 sist?").headline, "20. mars 2026")
        XCTAssertEqual(ask("Hvor er rømme billigst?").headline, "REMA 1000")
        XCTAssertEqual(ask("Hvor mye har jeg brukt hos Byggmax i år?").headline, Fmt.kr(262_800))
        XCTAssertEqual(ask("Hvor mye har kjelleren kostet?").headline, Fmt.kr(493_600))
        XCTAssertEqual(ask("Hva brukte jeg mest på i år?").headline, "Bygg og oppussing")
        XCTAssertEqual(ask("Hvor mye brukte jeg på mat denne måneden?").headline, Fmt.kr(7_970))
        XCTAssertEqual(ask("Hvor mye rømme kjøpte jeg fra 1. desember til 15. desember?").headline, "1\u{00A0}stk")
        XCTAssertFalse(ask("Hvor mye brukte jeg på båtmotor?").found)
    }

    func testQuickEntry() {
        let d = sample()
        let a = QuickEntry.parse("2 melk, brød 39,90 og 3 tec7 hvit på Byggmax i går, totalt 640", data: d, now: now)
        XCTAssertEqual(a.store, "Byggmax"); XCTAssertEqual(a.total, 64_000); same(a.date, day(2026, 12, 29))
        XCTAssertEqual(a.lines.map(\.name), ["Melk", "Brød", "Tec7 hvit"])
        XCTAssertEqual(a.lines.map(\.quantity), [2, 1, 3])
        XCTAssertEqual(a.lines[0].priceUnknown, true)
        XCTAssertEqual(a.lines[1].total, 3_990)
        XCTAssertEqual(a.lines[2].total, 3 * 15_900); XCTAssertEqual(a.lines[2].estimated, true)
        let b = QuickEntry.parse("Kiwi 430", data: d, now: now)
        XCTAssertEqual(b.store, "KIWI"); XCTAssertEqual(b.total, 43_000); XCTAssertTrue(b.lines.isEmpty)
        let c = QuickEntry.parse("fem poser jord à 79 hos Plantasjen 3.5.2026", data: d, now: now)
        XCTAssertEqual(c.store, "Plantasjen"); XCTAssertEqual(c.lines.first?.quantity, 5); XCTAssertEqual(c.lines.first?.total, 39_500)
        let e = QuickEntry.parse("Handlet på Rema 1000 for 512 kr", data: d, now: now)
        XCTAssertEqual(e.store, "REMA 1000"); XCTAssertEqual(e.total, 51_200); XCTAssertTrue(e.lines.isEmpty, e.lines.map(\.name).joined())
    }

    func testDuplicatesAndExport() {
        let d = sample()
        var copy = d.receipts[0]; copy.id = UUID()
        XCTAssertNotNil(d.duplicate(of: copy))
        copy.total += 1
        XCTAssertNil(d.duplicate(of: copy))
        let csv = Export.lines(d)
        XCTAssertEqual(csv.components(separatedBy: "\r\n").count, 1 + 7 + 1)
        XCTAssertTrue(csv.contains("\"1992,00\""))
        XCTAssertEqual(d.search("fugemasse byggmax").count, 1)
    }

    func testBackupRoundTrip() throws {
        let d = sample()
        let back = try JSONDecoder().decode(AppData.self, from: JSONEncoder().encode(d))
        XCTAssertEqual(back.receipts, d.receipts); XCTAssertEqual(back.products, d.products)
    }

    /// 400 kvitteringer med tilfeldige lesefeil. Appen kan spørre, men aldri ta feil i stillhet.
    func testCleanReadingsAreAlwaysRight() { damaged(0, 0..<60) }
    func testLightDamageA() { damaged(0.004, 0..<100) }
    func testLightDamageB() { damaged(0.004, 100..<200) }
    func testHeavyDamageA() { damaged(0.015, 0..<100) }
    func testHeavyDamageB() { damaged(0.015, 100..<200) }

    private func damaged(_ rate: Double, _ range: Range<Int>) {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        do {
            var silent = 0, perfect = 0, asked = 0
            let count = range.count
            for i in range {
                let s = Samples.make(i)
                var rng = Samples.Random(state: UInt64(i * 31 + 7)); for _ in 0..<4 { _ = rng.next() }
                let readings = (0..<4).map { _ in ReceiptParser.parse(text: Samples.damage(s.text, rate: rate, rng: &rng), now: now) }
                let r = Consensus.combine(readings, now: now), wrong = Samples.problems(r, s).list
                if wrong.isEmpty { perfect += 1 }
                if !r.doubts.isEmpty { asked += 1 }
                if !wrong.isEmpty && r.doubts.isEmpty { silent += 1; if silent < 6 { print("STILLE \(rate) \(i): \(wrong.joined(separator: "; "))\n\(r.text)\n") } }
            }
            print("FEILTEST \(rate): riktige \(perfect)/\(count), spurte \(asked), stille feil \(silent)")
            XCTAssertLessThanOrEqual(silent, rate == 0 ? 0 : count / 100)
            if rate == 0 { XCTAssertEqual(perfect, count) }
        }
    }

    func testDustAndSmudgesAreCleaned() {
        XCTAssertEqual(ReceiptParser.denoise("• 4.STK, à: 329,00"), "4 STK à 329,00")
        XCTAssertEqual(ReceiptParser.denoise(": 11 stk'x 29,90"), "11 stk x 29,90")
        XCTAssertEqual(ReceiptParser.denoise("TOTALI NOK"), "TOTALT NOK")
        XCTAssertEqual(ReceiptParser.denoise("592.,90"), "592,90")
        XCTAssertEqual(ReceiptParser.denoise("-10,00"), "-10,00")
        XCTAssertEqual(ReceiptParser.denoise("17:45"), "17:45")
        XCTAssertEqual(ReceiptParser.denoise("•"), "")
        XCTAssertEqual(ReceiptParser.denoise("Kvittering 1038 12.03:2026 17:45"), "Kvittering 1038 12.03.2026 17:45")
    }

    func testMissingPriceSuggestsTheItem() {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        let t = "KIWI 505 TORSHOV\nKvittering 12.03.2026 17:45\nTINE RØMME 35% 300G      28,90\nGROVBRØD      15%   4 ,\nHVITLØK      9,90\nSUM     88,70\nBankAxept     88,70"
        let r = Consensus.combine((0..<3).map { _ in ReceiptParser.parse(text: t, now: now) }, now: now)
        XCTAssertEqual(r.doubts.first { $0.field == .missing }?.names, ["Grovbrød"])
    }

    func testPaymentIsNeverAnItem() {
        XCTAssertTrue(ReceiptParser.parse(text: "BankAxept     698,70\nTakk for handelen").lines.isEmpty)
        XCTAssertEqual(ReceiptParser.denoise("Totaltnok"), "TOTALT NOK")
    }

    func testArticleNumbersAndUnitPriceFirst() {
        let t = """
        Coop Obs Bygg Alna
        05.11.2026 18:22 Kasse 4
        7048652321 GIPSPLATE 13MM 120X240     119,00
                   8 STK                      952,00
        19-5522 Avløpsrør 110mm 2m    3     189,00     567,00
        Medlemsrabatt                         -50,00
        Totalt (12 artikler)                1 469,00
        Bank:                               1 469,00
        """
        let r = ReceiptParser.parse(text: t, now: Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!)
        XCTAssertEqual(r.store, "Obs BYGG"); XCTAssertTrue(r.exact)
        XCTAssertEqual(r.lines.map(\.quantity), [8, 3]); XCTAssertEqual(r.lines.first?.name, "Gipsplate 13 mm 120x240")
        XCTAssertEqual(r.lines.last?.name, "Avløpsrør 110 mm 2 m")
    }

    func testSmudgesAreNotArithmetic() {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        let a = ReceiptParser.parse(text: "KIWI\nSMØR .TINE 500G*      49,90\nSUM     49,90\nBankAxept   49,90", now: now)
        XCTAssertEqual(a.lines.map(\.total), [4990])
        let b = ReceiptParser.parse(text: "BILTEMA\nBITSSETT 32 DELER\nA STK à 99,90      399,60-\nTOTALT   399,60", now: now)
        XCTAssertEqual(b.lines.map(\.total), [39960]); XCTAssertEqual(b.lines.first?.quantity, 4)
    }

    func testCountSeenOnceIsNotLost() {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        func t(_ row: String) -> ParsedReceipt { ReceiptParser.parse(text: "BILTEMA\nKvittering 12.03.2026 17:45\nSPYLERVÆSKE 4L      449,10\n\(row)MASKERINGSTAPE      29,90\nTOTALT      479,00\nBankAxept   479,00", now: now) }
        let r = Consensus.combine([t(""), t(""), t("  9 stk x 49,90\n"), t(""), t("")], now: now)
        XCTAssertEqual(r.lines.first?.quantity, 9); XCTAssertFalse(r.doubts.isEmpty)
    }
}
