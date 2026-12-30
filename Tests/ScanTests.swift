#if canImport(UIKit)
import XCTest
@testable import FullKontroll

/// Kjører den ekte tekstgjenkjenningen på tegnede kvitteringer med støy, falming og skjevhet.
final class ScanTests: XCTestCase {
    struct Sample { var text: String; var store: String; var total: Ore; var lines: [(String, Double, Ore)] }

    static let catalog: [(String, StoreType, [(String, Double)])] = [
        ("REMA 1000 SAGENE", .dagligvare, [("TINE RØMME 35% 300G", 27.9), ("KJØTTDEIG 14% 400G", 59.9), ("GROVBRØD", 38.5), ("NORVEGIA 1KG", 139), ("TOALETTPAPIR 8PK", 54.9), ("LETTMELK 1L", 21.9), ("SMØR TINE 500G", 49.9), ("KYLLINGFILET 800G", 119.9)]),
        ("KIWI 505 TORSHOV", .dagligvare, [("COCA-COLA 1,5L", 32.9), ("PEPSI MAX 1,5L", 29.9), ("GRANDIOSA ORIGINAL", 44.9), ("EGG 12STK", 47.9), ("BLÅBÆR 125G", 29.9), ("KNEKKEBRØD SESAM", 25.4), ("HVITLØK", 9.9)]),
        ("BYGGMAX ALNABRU", .byggevare, [("OSB-3 PLATE 12X1220X2440MM", 249), ("TEC7 FUGEMASSE HVIT 310ML", 159), ("GIPSPLATE 13X1200X2400MM", 119), ("TRESKRUE 4,2X55 250STK", 129), ("GLAVA ISOLASJON 98MM", 329), ("AVLØPSRØR 110MM 2M", 189)]),
        ("BILTEMA", .bil, [("ARBEIDSHANSKER STR 10", 39.9), ("MASKERINGSTAPE 38MM", 29.9), ("SPYLERVÆSKE 4L", 49.9), ("BITSSETT 32 DELER", 99.9)])
    ]

    static func make(_ i: Int) -> Sample {
        var rng = ReceiptArt.Lcg(state: UInt64(i * 7919 + 13))
        for _ in 0..<4 { _ = rng.next() }
        let shop = catalog[i % catalog.count]
        func pad(_ a: String, _ b: String) -> String { a + String(repeating: " ", count: max(2, 40 - a.count - b.count)) + b }
        var body = "", sum = 0, lines: [(String, Double, Ore)] = []
        let n = 3 + Int(rng.next() * 9)
        for _ in 0..<n {
            let p = shop.2[Int(rng.next() * Double(shop.2.count))]
            let price = Int((p.1 * 100).rounded()), q = rng.next() < 0.35 ? 2 + Int(rng.next() * 11) : 1
            if lines.contains(where: { $0.0 == p.0 }) { continue }
            sum += price * q; lines.append((p.0, Double(q), price * q))
            if q > 1 {
                switch i % 3 {
                case 0: body += p.0 + "\n" + pad("  \(q) x \(Fmt.plain(price))", Fmt.plain(price * q)) + "\n"
                case 1: body += pad(p.0, Fmt.plain(price * q)) + "\n  \(q) stk x \(Fmt.plain(price))\n"
                default: body += pad(p.0, "") + "\n" + pad("  \(q) STK à \(Fmt.plain(price))", Fmt.plain(price * q)) + "\n"
                }
            } else { body += pad(p.0, Fmt.plain(price)) + "\n" }
        }
        let text = "\(shop.0)\nStorgata 12, 0184 Oslo\nKvittering \(1000 + i)   12.03.2026 17:45\n\n\(body)\n\(pad(i % 2 == 0 ? "SUM" : "TOTALT NOK", Fmt.plain(sum)))\n\(pad("BankAxept", Fmt.plain(sum)))\nTakk for handelen"
        return Sample(text: text, store: Stores.detect(in: [shop.0])!.name, total: sum, lines: lines)
    }

    func testAccuracy() async throws {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        let fonts = ["Menlo", "Courier-Bold", "CourierNewPSMT"]
        var totals = 0, lines = 0, found = 0, quantities = 0, silent: [String] = [], asked = 0, stores = 0, dates = 0
        // Bygget deler prøvene på flere maskiner: del 1 av 3, 2 av 3 og så videre.
        let env = ProcessInfo.processInfo.environment, shard = Int(env["SKANN_DEL"] ?? "0") ?? 0, shards = Int(env["SKANN_DELER"] ?? "3") ?? 3
        let picked = (0..<48).filter { $0 % shards == shard }, count = picked.count
        for i in picked {
            let s = Self.make(i), wear = i % 3
            let art = ReceiptArt.image(s.text, wear: wear, seed: UInt64(i + 1), fontName: fonts[(i / 3) % 3])
            let r = await ReceiptReader.read([art.image], findPaper: wear > 1, now: now).parsed
            var wrong: [String] = []
            if r.total == s.total { totals += 1 } else { wrong.append("sum \(r.total ?? -1) mot \(s.total)") }
            if r.store == s.store { stores += 1 } else { wrong.append("butikk \(r.store ?? "-")") }
            if r.date.map({ Fmt.shortDate($0) }) == "12.03.2026" { dates += 1 } else { wrong.append("dato") }
            var left = r.lines
            for l in s.lines {
                lines += 1
                let k = TextTools.normalize(l.0)
                if let j = left.firstIndex(where: { $0.total == l.2 && TextTools.distance(TextTools.normalize($0.name).replacingOccurrences(of: " ", with: ""), k.replacingOccurrences(of: " ", with: ""), limit: 5) <= 4 }) {
                    found += 1
                    if left[j].quantity == l.1 { quantities += 1 } else { wrong.append("antall \(l.0): \(left[j].quantity) mot \(l.1)") }
                    left.remove(at: j)
                } else { wrong.append("mangler \(l.0) \(l.2)") }
            }
            for x in left { wrong.append("ekstra \(x.name) \(x.total)") }
            if !r.doubts.isEmpty { asked += 1 }
            if !wrong.isEmpty {
                print("SCAN \(i) slitasje \(wear) \(r.doubts.isEmpty ? "STILLE FEIL" : "spør") : \(wrong.joined(separator: "; "))")
                if r.doubts.isEmpty { silent.append("\(i): \(wrong.joined(separator: "; "))") }
                print("SCANTEXT \(i)\n\(r.text)\nENDSCAN")
            }
        }
        print("SCANRESULT kvitteringer \(count), sum \(totals), butikk \(stores), dato \(dates), varer \(found)/\(lines), antall \(quantities)/\(lines), spurte \(asked), stille feil \(silent.count)")
        XCTAssertGreaterThanOrEqual(Double(totals) / Double(count), 0.95)
        XCTAssertGreaterThanOrEqual(Double(found) / Double(lines), 0.95)
        XCTAssertTrue(silent.isEmpty, silent.joined(separator: "\n"))
    }

    func testLongReceiptInTwoPhotos() async {
        let s = Self.make(8), all = s.text.components(separatedBy: "\n"), k = all.count / 2
        let a = ReceiptArt.image(all.prefix(k + 3).joined(separator: "\n")).image, b = ReceiptArt.image(all.suffix(from: k - 1).joined(separator: "\n")).image
        let r = await ReceiptReader.read([a, b], findPaper: false).parsed
        XCTAssertEqual(r.total, s.total); XCTAssertTrue(r.balances, "\(r.lineSum) mot \(s.total)\n\(r.text)")
    }

    func testUnreadableImageAsksInsteadOfGuessing() async {
        let i = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 800)).image { UIColor.gray.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 600, height: 800)) }
        let r = await ReceiptReader.read([i], findPaper: true).parsed
        XCTAssertNil(r.total); XCTAssertTrue(r.doubts.contains { $0.field == .total })
    }

    func testBackupFile() throws {
        var d = DemoDataForTests.make()
        let name = try XCTUnwrap(Storage.saveImage(ReceiptArt.image("KIWI\nMELK 20,00").image))
        d.receipts[0].pages = [name]
        let url = try Storage.makeBackup(d)
        Storage.deleteImages([name])
        let back = try Storage.readBackup(url)
        XCTAssertEqual(back.receipts, d.receipts); XCTAssertNotNil(Storage.image(name))
        try Data("tull".utf8).write(to: url)
        XCTAssertThrowsError(try Storage.readBackup(url))
    }
}

enum DemoDataForTests {
    static func make() -> AppData {
        var d = AppData(); let p = Project(name: "Test"); d.projects = [p]
        d.receipts = [Receipt(projectID: p.id, store: "KIWI", date: Date(timeIntervalSince1970: 1_780_000_000), total: 2_000)]
        return d
    }
}
#endif
