import UIKit

/// Filene til appen. Alt ligger i appens eget område på telefonen.
enum Storage {
    static let root: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("FullKontroll", isDirectory: true)
        try? FileManager.default.createDirectory(at: base.appendingPathComponent("bilder", isDirectory: true), withIntermediateDirectories: true)
        return base
    }()
    static var dataURL: URL { root.appendingPathComponent("data.json") }
    static var backupURL: URL { root.appendingPathComponent("data.forrige.json") }
    static func imageURL(_ name: String) -> URL { root.appendingPathComponent("bilder", isDirectory: true).appendingPathComponent(name) }

    // MARK: Data

    /// Filen finnes, men kan ikke leses nå (telefonen er ikke låst opp ennå). Da må ingenting skrives eller ryddes.
    private(set) static var locked = false
    /// Dataene kom fra hovedfilen. Ellers kan det mangle noe, og det må ikke se ut som om brukeren slettet det.
    private(set) static var intact = false

    static func load() -> AppData? {
        locked = false; intact = false
        for url in [dataURL, backupURL] {
            guard let raw = try? Data(contentsOf: url) else {
                if FileManager.default.fileExists(atPath: url.path) { locked = true; return nil }
                continue
            }
            if let d = try? JSONDecoder().decode(AppData.self, from: raw) { intact = url == dataURL; return d }
            // Ta vare på en fil som ikke kan leses, i stedet for å skrive over den.
            let kept = root.appendingPathComponent("ulesbar-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: url, to: kept)
        }
        return nil
    }

    private static let queue = DispatchQueue(label: "fullkontroll.lagring", qos: .utility)

    static func save(_ d: AppData, wait: Bool = false) {
        guard !locked else { return }
        let work = {
            guard let raw = try? JSONEncoder().encode(d) else { return }
            let fm = FileManager.default
            if fm.fileExists(atPath: dataURL.path) {
                try? fm.removeItem(at: backupURL)
                try? fm.copyItem(at: dataURL, to: backupURL)
            }
            do { try raw.write(to: dataURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]); failed = false } catch { failed = true }
        }
        if wait { queue.sync(execute: work) } else { queue.async(execute: work) }
    }

    /// Siste lagring av dataene mislyktes. Da må ikke husstandsfilen gå foran dem.
    private static var failed = false

    /// Skriver i samme kø som dataene, altså etter dem.
    static func write(_ raw: Data, to url: URL) {
        guard !locked else { return }
        queue.async { if !failed { try? raw.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) } }
    }

    static func remove(_ url: URL) { queue.async { try? FileManager.default.removeItem(at: url) } }

    // MARK: Bilder

    private static let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>(); c.countLimit = 24; return c
    }()

    static func saveImage(_ image: UIImage) -> String? {
        let name = UUID().uuidString + ".jpg"
        guard let raw = image.limited(to: 3200).jpegData(compressionQuality: 0.62) else { return nil }
        do { try raw.write(to: imageURL(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) } catch { return nil }
        return name
    }

    static func image(_ name: String) -> UIImage? {
        if let i = cache.object(forKey: name as NSString) { return i }
        guard let i = UIImage(contentsOfFile: imageURL(name).path) else { return nil }
        cache.setObject(i, forKey: name as NSString)
        return i
    }

    static func deleteImages(_ names: [String]) {
        for n in names { try? FileManager.default.removeItem(at: imageURL(n)); cache.removeObject(forKey: n as NSString) }
    }

    /// Fjerner bilder ingen kvittering bruker lenger.
    static func cleanImages(keeping used: Set<String>) {
        let dir = root.appendingPathComponent("bilder", isDirectory: true)
        for f in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] where !used.contains(f) {
            let url = dir.appendingPathComponent(f)
            let made = (try? FileManager.default.attributesOfItem(atPath: url.path)[.creationDate] as? Date) ?? nil
            if let made, Date().timeIntervalSince(made) > 86400 { try? FileManager.default.removeItem(at: url) }
        }
    }

    // MARK: Sikkerhetskopi (én fil med alt)

    private static let magic = Data("FULLKONTROLL1".utf8)

    enum BackupError: LocalizedError {
        case notABackup, damaged
        var errorDescription: String? {
            switch self {
            case .notABackup: return "Dette er ikke en sikkerhetskopi fra Full kontroll."
            case .damaged: return "Sikkerhetskopien er skadet og kan ikke leses. Ingenting er endret."
            }
        }
    }

    static func makeBackup(_ d: AppData) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Full kontroll \(Fmt.shortDate(Date())).fullkontroll")
        try? FileManager.default.removeItem(at: url)
        FileManager.default.createFile(atPath: url.path, contents: nil)
        let h = try FileHandle(forWritingTo: url)
        defer { try? h.close() }
        func put(_ name: String, _ data: Data) throws {
            let n = Data(name.utf8)
            var a = UInt32(n.count).bigEndian, b = UInt64(data.count).bigEndian
            try h.write(contentsOf: Data(bytes: &a, count: 4)); try h.write(contentsOf: n)
            try h.write(contentsOf: Data(bytes: &b, count: 8)); try h.write(contentsOf: data)
        }
        try h.write(contentsOf: magic)
        try put("data.json", JSONEncoder().encode(d))
        for p in d.imageNames { try autoreleasepool { if let raw = try? Data(contentsOf: imageURL(p)) { try put(p, raw) } } }
        return url
    }

    static func readBackup(_ url: URL) throws -> AppData {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let h = try FileHandle(forReadingFrom: url)
        defer { try? h.close() }
        guard try h.read(upToCount: magic.count) == magic else { throw BackupError.notABackup }
        func int(_ n: Int) throws -> Int? {
            guard let d = try h.read(upToCount: n), !d.isEmpty else { return nil }
            guard d.count == n else { throw BackupError.damaged }
            return Int(truncatingIfNeeded: d.reduce(UInt64(0)) { $0 << 8 | UInt64($1) })
        }
        var result: AppData?
        while let nameLength = try int(4) {
            guard (1...200).contains(nameLength), let n = try h.read(upToCount: nameLength), n.count == nameLength,
                  let name = String(data: n, encoding: .utf8), let size = try int(8), size >= 0, size < 200_000_000 else { throw BackupError.damaged }
            let body = size == 0 ? Data() : (try h.read(upToCount: size) ?? Data())
            guard body.count == size else { throw BackupError.damaged }
            if name == "data.json" {
                guard let d = try? JSONDecoder().decode(AppData.self, from: body) else { throw BackupError.damaged }
                result = d
            } else {
                // Bare enkle filnavn, aldri stier.
                guard name.range(of: #"^[A-Za-z0-9-]+\.jpg$"#, options: .regularExpression) != nil else { throw BackupError.damaged }
                try body.write(to: imageURL(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
        }
        guard let result else { throw BackupError.damaged }
        return result
    }
}

extension UIImage {
    /// Tegnet riktig vei og ikke større enn nødvendig.
    func limited(to side: CGFloat) -> UIImage {
        let px = CGSize(width: size.width * scale, height: size.height * scale)
        let k = min(1, side / max(px.width, px.height))
        if k == 1 && imageOrientation == .up && scale == 1 { return self }
        let s = CGSize(width: max(1, (px.width * k).rounded()), height: max(1, (px.height * k).rounded()))
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: s, format: f).image { _ in
            UIColor.white.setFill(); UIRectFill(CGRect(origin: .zero, size: s))
            draw(in: CGRect(origin: .zero, size: s))
        }
    }

    /// Klipper ut et område gitt i normaliserte koordinater.
    func crop(_ b: Box, padding: Double = 0) -> UIImage? {
        guard let cg = cgImage else { return nil }
        let w = Double(cg.width), h = Double(cg.height)
        let r = CGRect(x: (b.x - 0.02) * w, y: (b.y - padding * b.h) * h, width: (b.w + 0.04) * w, height: b.h * (1 + 2 * padding) * h)
            .intersection(CGRect(x: 0, y: 0, width: w, height: h))
        guard r.width > 4, r.height > 4 else { return nil }
        return cg.cropping(to: r).map { UIImage(cgImage: $0) }
    }
}
