#if canImport(UIKit)
import XCTest
@testable import FullKontroll

/// Kjører den ekte tekstgjenkjenningen på tegnede kvitteringer med støy, falming og skjevhet.
final class ScanTests: XCTestCase {
    func testAccuracy() async throws {
        let now = Fmt.calendar.date(from: DateComponents(year: 2026, month: 12, day: 30))!
        let fonts = ["Menlo", "Courier-Bold", "CourierNewPSMT"]
        var totals = 0, lines = 0, found = 0, quantities = 0, silent: [String] = [], asked = 0, stores = 0, dates = 0
        // Bygget deler prøvene på flere maskiner: del 1 av 3, 2 av 3 og så videre.
        let env = ProcessInfo.processInfo.environment, shard = Int(env["SKANN_DEL"] ?? "0") ?? 0, shards = Int(env["SKANN_DELER"] ?? "3") ?? 3
        let picked = (0..<48).filter { $0 * shards / 48 == shard }, count = picked.count
        for i in picked {
            let s = Samples.make(i), wear = i % 3
            let art = ReceiptArt.image(s.text, wear: wear, seed: UInt64(i + 1), fontName: fonts[(i / 3) % 3])
            let begun = Date()
            let r = await ReceiptReader.read([art.image], findPaper: wear > 1, now: now).parsed
            print("SCANTID \(i) \(Int(Date().timeIntervalSince(begun))) s, \(r.passes) lesinger")
            let check = Samples.problems(r, s), wrong = check.list
            if r.total == s.total { totals += 1 }
            if r.store == s.store { stores += 1 }
            if !wrong.contains("dato") { dates += 1 }
            lines += s.lines.count; found += check.found; quantities += check.quantities
            if !r.doubts.isEmpty { asked += 1 }
            if !wrong.isEmpty {
                print("SCAN \(i) slitasje \(wear) \(r.doubts.isEmpty ? "STILLE FEIL" : "spør") : \(wrong.joined(separator: "; "))")
                if r.doubts.isEmpty { silent.append("\(i): \(wrong.joined(separator: "; "))") }
                if check.found * 2 < s.lines.count { print("SCANDIAG \(i) \(ReceiptReader.diagnose(art.image))") }
                print("SCANTEXT \(i)\n\(r.text)\nENDSCAN")
            }
        }
        print("SCANRESULT kvitteringer \(count), sum \(totals), butikk \(stores), dato \(dates), varer \(found)/\(lines), antall \(quantities)/\(lines), spurte \(asked), stille feil \(silent.count)")
        XCTAssertGreaterThanOrEqual(Double(totals) / Double(count), 0.95)
        XCTAssertGreaterThanOrEqual(Double(found) / Double(lines), 0.95)
        XCTAssertTrue(silent.isEmpty, silent.joined(separator: "\n"))
    }

    /// Digitale kvitteringer uten gangetegn, lest med den ekte tekstgjenkjenningen.
    func testDigitalReceipts() async {
        func pad(_ a: String, _ b: String) -> String { a + String(repeating: " ", count: max(2, 44 - a.count - b.count)) + b }
        let items = [("Selvbygg sort", 1, 59_900), ("Tappestykke sort", 2, 14_900), ("Konstruksjonsvirke gran 19x148", 12, 10_437), ("Takrenne 3 meter", 4, 24_500)]
        let layouts: [(String, Int, Int) -> String] = [
            { n, q, p in pad(n, Fmt.plain(p * q)) + "\nAntall: \(q) stk  \(Fmt.plain(p)) kr/stk" },
            { n, q, p in n + "\n" + pad("Antall \(q) stk, \(Fmt.plain(p)) kr per stk", Fmt.plain(p * q)) },
            { n, q, p in pad(n, Fmt.plain(p * q)) + "\n\(q) stk\n\(Fmt.plain(p)) kr/stk" }
        ]
        for (k, f) in layouts.enumerated() { for font in ["Helvetica", "Menlo"] {
            let sum = items.reduce(0) { $0 + $1.1 * $1.2 }
            let text = "Obs BYGG Lagunen\nKvittering 12.12.2026 10:12\n\n" + items.map { f($0.0, $0.1, $0.2) }.joined(separator: "\n") + "\n\n" + pad("Totalt", Fmt.plain(sum)) + "\n" + pad("BankAxept", Fmt.plain(sum))
            let r = await ReceiptReader.read([ReceiptArt.image(text, columns: 46, fontName: font).image], findPaper: false).parsed
            XCTAssertEqual(r.total, sum); XCTAssertEqual(r.store, "Obs BYGG")
            XCTAssertEqual(r.lines.map(\.quantity), [1, 2, 12, 4], "oppsett \(k) \(font)\n\(r.text)")
            XCTAssertEqual(r.lines.map { Catalog.classify($0.name, store: .byggevare) ?? "-" }, ["Takpapp og underlag", "Takrenner og nedløp", "Kledning og panel", "Takrenner og nedløp"], r.text)
        } }
    }

    func testPayslipImage() async {
        let r = await ReceiptReader.readPayslip([ReceiptArt.image(DemoData.payslip, columns: 56).image], findPaper: false).parsed
        XCTAssertEqual(r.net, 3_374_000); XCTAssertEqual(r.gross, 4_820_000); XCTAssertEqual(r.tax, 1_446_000); XCTAssertEqual(r.employer, "Nordlys Bygg AS"); XCTAssertTrue(r.unsure.isEmpty, "\(r.unsure)")
    }

    func testLongReceiptInTwoPhotos() async {
        let s = Samples.make(8), all = s.text.components(separatedBy: "\n"), k = all.count / 2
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
