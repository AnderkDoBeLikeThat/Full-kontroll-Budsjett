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
