import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins
import PDFKit

/// Leser tekst fra bilder på telefonen. Hvert bilde leses flere ganger på ulike måter,
/// og `Consensus` avgjør hva som er sikkert.
enum ReceiptReader {
    private static let ci = CIContext(options: [.cacheIntermediates: false])

    struct Output { var parsed: ParsedReceipt; var pages: [UIImage] }

    /// `progress` får en kort tekst om hva som skjer akkurat nå.
    static func read(_ images: [UIImage], findPaper: Bool, now: Date = Date(), progress: @escaping @Sendable (Int, String) -> Void = { _, _ in }) async -> Output {
        await Task.detached(priority: .userInitiated) {
            let upright = images.map { $0.limited(to: 4000) }
            var first = pass(findPaper ? upright.map { trustedPaper($0) } : upright, now: now, progress: progress)
            // Kan hende utklippet av papiret tok bort noe. Prøv hele bildet hvis svaret er usikkert.
            if findPaper && !(first.parsed.balances && first.parsed.doubts.isEmpty) {
                let whole = pass(upright, now: now, progress: progress)
                if quality(whole.parsed) > quality(first.parsed) { first = whole }
            }
            return first
        }.value
    }

    private static func quality(_ p: ParsedReceipt) -> Int { p.score - p.doubts.count * 8 }

    private static func pass(_ pages: [UIImage], now: Date, progress: (Int, String) -> Void) -> Output {
        let steps: [(String, (CGImage) -> [TextFragment])] = [
            ("Leser kvitteringen", { recognize($0) }),
            ("Leser en gang til med bedre kontrast", { recognize(enhanced($0) ?? $0) }),
            ("Leser en tredje gang i et annet format", { recognize(squeezed($0) ?? $0) }),
            ("Går nøyere gjennom del for del", { tiles($0) }),
            ("Tar en siste kontroll", { recognize(sharpened($0) ?? $0, correction: true) })
        ]
        var readings: [ParsedReceipt] = []
        var result = ParsedReceipt()
        for (i, step) in steps.enumerated() {
            progress(i + 1, step.0)
            var all: [TextFragment] = []
            for (n, p) in pages.enumerated() {
                autoreleasepool {
                    guard let cg = p.cgImage else { return }
                    all += step.1(cg).map { var f = $0; f.page = n; return f }
                }
            }
            readings.append(ReceiptParser.parse(fragments: all, now: now))
            // Alltid tre lesinger. Fortsett bare når noe fortsatt er uklart.
            if i >= 2 {
                result = Consensus.combine(readings, now: now)
                if result.doubts.isEmpty && (result.balances || result.kind == .invoice) { break }
            }
        }
        return Output(parsed: result, pages: pages)
    }

    /// Leser en lønnsslipp tre ganger og sammenligner svarene.
    static func readPayslip(_ images: [UIImage], findPaper: Bool, now: Date = Date(), progress: @escaping @Sendable (Int, String) -> Void = { _, _ in }) async -> (parsed: ParsedPayslip, pages: [UIImage]) {
        await Task.detached(priority: .userInitiated) {
            let pages = images.map { let i = $0.limited(to: 4000); return findPaper ? trustedPaper(i) : i }
            let steps: [(String, (CGImage) -> CGImage)] = [("Leser lønnsslippen", { $0 }), ("Leser en gang til med bedre kontrast", { enhanced($0) ?? $0 }), ("Tar en siste kontroll", { sharpened($0) ?? $0 })]
            var readings: [ParsedPayslip] = []
            for (i, step) in steps.enumerated() {
                progress(i + 1, step.0)
                var all: [TextFragment] = []
                for (n, p) in pages.enumerated() { autoreleasepool { if let cg = p.cgImage { all += recognize(step.1(cg)).map { var f = $0; f.page = n; return f } } } }
                readings.append(PayslipParser.parse(fragments: all, now: now))
            }
            return (PayslipParser.combine(readings), pages)
        }.value
    }

    // MARK: Tekstgjenkjenning

    static func recognize(_ image: CGImage, correction: Bool = false) -> [TextFragment] {
        let r = VNRecognizeTextRequest()
        r.recognitionLevel = .accurate
        r.usesLanguageCorrection = correction
        r.minimumTextHeight = 0
        let supported = (try? r.supportedRecognitionLanguages()) ?? []
        let wanted = ["nb-NO", "no-NO", "da-DK", "sv-SE", "en-US"].filter { supported.contains($0) }
        if !wanted.isEmpty { r.recognitionLanguages = Array(wanted.prefix(3)) }
        if correction { r.customWords = ["MVA", "PANT", "SUM", "TOTALT", "RABATT", "RØMME", "BRØD", "KJØTTDEIG", "TEC7", "OSB", "STK", "BankAxept"] }
        do { try VNImageRequestHandler(cgImage: image, options: [:]).perform([r]) } catch { return [] }
        return (r.results ?? []).compactMap { o in
            guard let t = o.topCandidates(1).first else { return nil }
            let b = o.boundingBox
            let dx = o.bottomRight.x - o.bottomLeft.x
            let slope = dx > 0.01 ? -(o.bottomRight.y - o.bottomLeft.y) / dx : 0
            return TextFragment(text: t.string, box: Box(x: b.minX, y: 1 - b.maxY, w: b.width, h: b.height), slope: slope, confidence: Double(t.confidence))
        }
    }

    /// Deler lange kvitteringer i overlappende biter, så teksten blir større for modellen.
    private static func tiles(_ image: CGImage) -> [TextFragment] {
        let w = image.width, h = image.height
        let n = max(2, Int((Double(h) / Double(w) * 1.1).rounded(.up)))
        let step = Double(h) / Double(n), pad = min(step * 0.25, 260)
        var out: [TextFragment] = []
        for i in 0..<n {
            let top = max(0, Double(i) * step - pad), bottom = min(Double(h), Double(i + 1) * step + pad)
            guard let part = image.cropping(to: CGRect(x: 0, y: top, width: Double(w), height: bottom - top)) else { continue }
            let k = (bottom - top) / Double(h)
            for f in recognize(part) {
                var g = f
                g.box.y = top / Double(h) + f.box.y * k; g.box.h = f.box.h * k; g.slope = f.slope * k
                // Hver rad eies av den biten midten ligger i.
                let mid = g.box.midY * Double(h)
                if mid >= Double(i) * step && (mid < Double(i + 1) * step || i == n - 1) { out.append(g) }
            }
        }
        return out
    }

    #if DEBUG
    /// Antall tekstbiter hver lesing finner. Brukes av testene for å se hvor det svikter.
    static func diagnose(_ image: UIImage) -> String {
        guard let cg = image.cgImage else { return "uten bilde" }
        let flat = flattenPaper(image).cgImage ?? cg
        func n(_ i: CGImage?) -> Int { i.map { recognize($0).count } ?? -1 }
        return "\(cg.width)x\(cg.height) hel \(n(cg)), papir \(flat.width)x\(flat.height) \(n(flat)), kontrast \(n(enhanced(cg))), smal \(n(squeezed(cg))), deler \(tiles(cg).count), skarp \(n(sharpened(cg)))"
    }
    #endif

    // MARK: Bildebehandling

    private static func render(_ i: CIImage) -> CGImage? { ci.createCGImage(i, from: i.extent.integral) }

    private static func enhanced(_ image: CGImage) -> CGImage? {
        let src = CIImage(cgImage: image)
        let f = CIFilter.documentEnhancer()
        f.inputImage = src; f.amount = 1.2
        let base = f.outputImage ?? src
        let c = CIFilter.colorControls()
        c.inputImage = base; c.saturation = 0; c.contrast = 1.2
        return c.outputImage.flatMap { render($0.cropped(to: src.extent)) }
    }

    /// Smalere bilde. Hjelper mot linjer som hoppes over i iOS 27.
    private static func squeezed(_ image: CGImage) -> CGImage? {
        render(CIImage(cgImage: image).transformed(by: CGAffineTransform(scaleX: 0.8, y: 1)))
    }

    private static func sharpened(_ image: CGImage) -> CGImage? {
        let src = CIImage(cgImage: image)
        let k = max(1, min(1.6, 2400 / Double(image.width)))
        let l = CIFilter.lanczosScaleTransform()
        l.inputImage = src; l.scale = Float(k); l.aspectRatio = 1
        let u = CIFilter.unsharpMask()
        u.inputImage = l.outputImage ?? src; u.radius = 2; u.intensity = 0.7
        return u.outputImage.flatMap { render($0.cropped(to: (l.outputImage ?? src).extent)) }
    }

    /// Bruker utklippet av papiret bare når det har med seg all teksten i bildet.
    private static func trustedPaper(_ image: UIImage) -> UIImage {
        let flat = flattenPaper(image)
        guard flat !== image, let a = image.cgImage, let b = flat.cgImage else { return image }
        func letters(_ i: CGImage) -> Int { recognize(i).reduce(0) { $0 + $1.text.filter { $0.isLetter || $0.isNumber }.count } }
        return Double(letters(b)) >= Double(letters(a)) * 0.95 ? flat : image
    }

    /// Finner papiret i et vanlig foto og retter det opp.
    private static func flattenPaper(_ image: UIImage) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let r = VNDetectDocumentSegmentationRequest()
        try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([r])
        guard let q = r.results?.first, q.confidence > 0.8 else { return image }
        func dist(_ a: CGPoint, _ b: CGPoint) -> Double {
            hypot((a.x - b.x) * Double(cg.width), (a.y - b.y) * Double(cg.height)) }
        let area = q.boundingBox.width * q.boundingBox.height
        guard area > 0.12, area < 0.94, dist(q.topLeft, q.topRight) > 300 else { return image }
        func p(_ v: CGPoint) -> CGPoint { CGPoint(x: v.x * Double(cg.width), y: v.y * Double(cg.height)) }
        let f = CIFilter.perspectiveCorrection()
        f.inputImage = CIImage(cgImage: cg)
        f.topLeft = p(q.topLeft); f.topRight = p(q.topRight); f.bottomLeft = p(q.bottomLeft); f.bottomRight = p(q.bottomRight)
        guard let o = f.outputImage, let out = render(o) else { return image }
        return UIImage(cgImage: out)
    }

    // MARK: PDF

    static func pages(ofPDF url: URL, limit: Int = 12) -> [UIImage] {
        guard let doc = PDFDocument(url: url), !doc.isLocked else { return [] }
        return (0..<min(doc.pageCount, limit)).compactMap { i in
            guard let p = doc.page(at: i) else { return nil }
            let b = p.bounds(for: .mediaBox)
            let k = 2200 / max(b.width, 1)
            return p.thumbnail(of: CGSize(width: b.width * k, height: b.height * k), for: .mediaBox).limited(to: 4000)
        }
    }
}
