import UIKit

/// PDF med alt som hører til et prosjekt: summer, varer, kvitteringer og bilder.
/// Nyttig ved boligsalg, forsikringssaker og når utgifter skal deles.
enum ProjectReport {
    static func make(_ d: AppData, project: Project, images: Bool) -> URL? {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842), m: CGFloat = 44
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(Export.fileName(project.name) + ".pdf")
        let ink = UIColor(white: 0.1, alpha: 1), soft = UIColor(white: 0.42, alpha: 1)
        let receipts = d.receipts.filter { $0.touches(project.id) }.sorted { $0.date < $1.date }
        let entries = d.entries.filter { $0.projectID == project.id && !$0.isIncome }.sorted { $0.date < $1.date }
        let groups = d.groupStats(project: project.id)
        var y: CGFloat = m

        do {
            try UIGraphicsPDFRenderer(bounds: page).writePDF(to: url) { ctx in
                func newPage() { ctx.beginPage(); y = m }
                func room(_ h: CGFloat) { if y + h > page.height - m { newPage() } }
                func text(_ s: String, _ font: UIFont, _ color: UIColor, x: CGFloat = 0, width: CGFloat? = nil, right: Bool = false, at: CGFloat? = nil) {
                    let p = NSMutableParagraphStyle(); p.alignment = right ? .right : .left; p.lineBreakMode = .byTruncatingTail
                    (s as NSString).draw(in: CGRect(x: m + x, y: at ?? y, width: width ?? page.width - 2 * m - x, height: font.lineHeight + 2),
                                         withAttributes: [.font: font, .foregroundColor: color, .paragraphStyle: p])
                }
                func rule() { UIColor(white: 0.85, alpha: 1).setFill(); UIRectFill(CGRect(x: m, y: y, width: page.width - 2 * m, height: 0.7)) }
                func row(_ l: String, _ mid: String, _ r: String, bold: Bool = false) {
                    room(18)
                    let f = UIFont.systemFont(ofSize: 10.5, weight: bold ? .semibold : .regular)
                    text(l, f, ink, width: 270); text(mid, f, soft, x: 276, width: 120, right: true); text(r, f, ink, x: 400, width: page.width - 2 * m - 400, right: true)
                    y += 17
                }
                func heading(_ s: String) { room(52); y += 16; text(s, .systemFont(ofSize: 15, weight: .bold), ink); y += 23; rule(); y += 7 }

                newPage()
                text(project.name, .systemFont(ofSize: 25, weight: .bold), ink); y += 33
                text("Prosjektrapport laget \(Fmt.date(Date())) med Full kontroll", .systemFont(ofSize: 10.5), soft); y += 27
                text("Totalt brukt", .systemFont(ofSize: 11), soft); y += 14
                text(Fmt.kr(d.spent(project: project.id)), .systemFont(ofSize: 29, weight: .bold), ink); y += 38
                if let b = project.budget { text("Budsjett \(Fmt.kr(b)). Igjen \(Fmt.kr(b - d.spent(project: project.id))).", .systemFont(ofSize: 11), soft); y += 17 }

                if !groups.isEmpty {
                    heading("Varer")
                    for g in groups {
                        row(g.group.name, Analytics.quantityText(g.quantities), Fmt.kr(g.total), bold: true)
                        for p in g.products { row("    " + p.product.name, Analytics.quantityText(p.quantities), Fmt.kr(p.total)) }
                    }
                }
                heading("Kvitteringer og betalinger")
                for r in receipts { row("\(Fmt.shortDate(r.date))   \(r.store)", r.kind == .invoice ? "Faktura" : "Kvittering", Fmt.kr(r.amount(in: project.id))) }
                for e in entries { row("\(Fmt.shortDate(e.date))   \(e.title)", "Utgift", Fmt.kr(e.amount)) }

                if images {
                    for r in receipts {
                        for (i, name) in r.pages.enumerated() {
                            autoreleasepool {
                                guard let img = UIImage(contentsOfFile: Storage.imageURL(name).path)?.limited(to: 1800),
                                      let raw = img.jpegData(compressionQuality: 0.55), let small = UIImage(data: raw) else { return }
                                newPage()
                                text("\(r.store), \(Fmt.date(r.date)), \(Fmt.kr(r.total))" + (r.pages.count > 1 ? " (side \(i + 1))" : ""), .systemFont(ofSize: 11, weight: .semibold), ink)
                                let area = CGRect(x: m, y: m + 24, width: page.width - 2 * m, height: page.height - 2 * m - 24)
                                let k = min(area.width / small.size.width, area.height / small.size.height)
                                let s = CGSize(width: small.size.width * k, height: small.size.height * k)
                                small.draw(in: CGRect(x: area.midX - s.width / 2, y: area.minY, width: s.width, height: s.height))
                            }
                        }
                    }
                }
            }
        } catch { return nil }
        return url
    }
}

extension Export {
    static func fileName(_ s: String) -> String {
        let ok = s.map { $0.isLetter || $0.isNumber || $0 == " " || $0 == "-" ? $0 : "-" }
        let t = String(ok).trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? "Full kontroll" : String(t.prefix(60))
    }

    static func write(_ text: String, name: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(name) + ".csv")
        do { try Data(text.utf8).write(to: url, options: .atomic); return url } catch { return nil }
    }
}
