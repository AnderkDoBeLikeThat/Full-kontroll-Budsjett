import SwiftUI

/// Kvittering som er lest, men ikke lagret ennå.
struct Draft: Identifiable {
    var id: UUID { receipt.id }
    var receipt: Receipt
    var images: [UIImage]
    var doubts: [Doubt]
    var passes: Int
    /// Varene ble akkurat summen som står på kvitteringen.
    var proven: Bool
}

enum ScanSource: String, Identifiable { case choose, camera, photos, file, manual, payslip; var id: String { rawValue } }

struct ScanRequest: Identifiable {
    let id = UUID()
    var source: ScanSource = .choose
    var project: UUID?
    var images: [UIImage] = []
}

enum AppTab: Hashable { case home, receipts, items, projects }

@MainActor
final class Store: ObservableObject {
    @Published private(set) var data: AppData
    @Published var tab: AppTab = .home
    /// Hvor du er i hver fane. Et trykk på fanen tømmer den.
    @Published var paths: [AppTab: NavigationPath] = [:]
    @Published private(set) var fresh: [AppTab: Int] = [:]
    @Published var scan: ScanRequest?
    @Published var askOpen = false
    @Published var toast: String?
    /// Demodata lagres aldri over ekte data.
    let isDemo: Bool
    private(set) lazy var household = HouseholdSync(store: self)

    init(demo: AppData? = nil) {
        isDemo = demo != nil
        let loaded = demo ?? Storage.load()
        data = loaded ?? AppData()
        if loaded != nil { data.improve() }
        if data.projects.isEmpty {
            let p = Project(name: "Dagligdags", symbol: "cart.fill", color: 0)
            data.projects = [p]; data.everydayProjectID = p.id
        }
        tick()
        // Uten lesbare data vet vi ikke hvilke bilder som er i bruk, så da ryddes ingenting.
        if !isDemo && loaded != nil { Storage.cleanImages(keeping: Set(data.imageNames)) }
    }

    func path(_ t: AppTab) -> Binding<NavigationPath> { Binding(get: { self.paths[t] ?? NavigationPath() }, set: { self.paths[t] = $0 }) }

    /// Trykk på en fane går alltid til starten av den. Er du der allerede, nullstilles søk og filter.
    func open(_ t: AppTab) {
        let atRoot = paths[t]?.isEmpty ?? true
        if !atRoot { paths[t] = NavigationPath() } else if tab == t { fresh[t, default: 0] += 1 }
        tab = t
    }

    func update(_ change: (inout AppData) -> Void) {
        change(&data)
        guard !isDemo else { return }
        Storage.save(data)
        household.localChanged()
        remindTask?.cancel()
        remindTask = Task { try? await Task.sleep(for: .seconds(1)); if !Task.isCancelled { Reminders.reschedule(data) } }
    }
    /// Endringer fra de andre i husstanden.
    func receive(_ change: (inout AppData) -> Void) {
        change(&data)
        Storage.save(data)
        tick()
        remindTask?.cancel()
        remindTask = Task { try? await Task.sleep(for: .seconds(1)); if !Task.isCancelled { Reminders.reschedule(data) } }
    }
    private var remindTask: Task<Void, Never>?

    /// Prøver på nytt når appen kommer fram, hvis dataene ikke var tilgjengelige ved start.
    func reloadIfLocked() { if !isDemo, Storage.locked, var d = Storage.load() { d.improve(); data = d; tick() } }

    func flush() { if !isDemo { Storage.save(data, wait: true) } }

    /// Fører faste poster som har forfalt siden sist.
    func tick() {
        var d = data
        if d.postRecurring(now: Date()) > 0 { update { $0 = d } }
    }

    func say(_ s: String) {
        withAnimation(.snappy) { toast = s }
        Task { try? await Task.sleep(for: .seconds(2.6)); withAnimation(.snappy) { if toast == s { toast = nil } } }
    }

    var everyday: UUID { data.everydayProjectID ?? data.projects.first?.id ?? UUID() }
    var activeProjects: [Project] { data.projects.filter { !$0.archived } }

    // MARK: Privat eller felles

    /// Hvorfor prosjektet ikke kan gjøres privat nå. `nil` når det går bra.
    func whyNotPrivate(_ id: UUID) -> String? {
        if id == data.everydayProjectID { return "«\(data.project(id)?.name ?? "Dagligdags")» er alltid felles. Lag et eget prosjekt for det som skal være privat." }
        guard household.isOn, !data.isPrivate(id) else { return nil }
        let o = data.others(in: id)
        if !o.isEmpty { return "\(o.joined(separator: " og ")) har lagt inn noe her, og ville mistet det. Flytt det først, eller lag et nytt privat prosjekt." }
        let pages = data.receipts.filter { $0.projectID == id }.flatMap(\.pages)
        if pages.contains(where: { !FileManager.default.fileExists(atPath: Storage.imageURL($0).path) }) { return "Noen av bildene er ikke hentet fra iCloud ennå. Prøv igjen om litt." }
        return nil
    }

    func setPrivate(_ id: UUID, _ on: Bool) {
        if on, let why = whyNotPrivate(id) { household.problem = why; return }
        update { d in if let i = d.projects.firstIndex(where: { $0.id == id }) { d.projects[i].isPrivate = on ? true : nil } }
        Haptic.tap()
    }

    // MARK: Kvitteringer

    func draft(from out: ReceiptReader.Output, project: UUID?) -> Draft {
        let p = out.parsed
        var r = Receipt(projectID: project ?? everyday, store: p.store.map { Stores.canonical($0, among: data.storeNames) } ?? "", storeType: p.storeType, categoryID: p.storeType.defaultCategory,
                        date: p.date ?? Date(), total: p.total ?? p.lineSum)
        // Har du handlet her før, brukes butikktypen og kategorien du valgte sist.
        if let last = data.receipts.filter({ $0.store == r.store && $0.kind == p.kind }).max(by: { $0.created < $1.created }) {
            r.storeType = last.storeType; r.categoryID = last.categoryID
        }
        r.kind = p.kind; r.vat = p.vat; r.lines = p.lines; r.text = p.text; r.invoice = p.invoice
        if r.kind == .receipt { r.invoice = nil }
        return Draft(receipt: r, images: out.pages, doubts: p.doubts, passes: p.passes, proven: p.exact)
    }

    @discardableResult
    func save(_ draft: Draft) -> UUID {
        var r = draft.receipt
        r.pages = draft.images.compactMap { Storage.saveImage($0) }
        if r.pages.count < draft.images.count { say("Bildet ble ikke lagret. Sjekk om telefonen er full.") }
        r.by = data.settings.myName
        r.store = Stores.canonical(r.store, among: data.storeNames)
        if r.store.isEmpty { r.store = "Ukjent butikk" }
        update { d in
            d.link(&r)
            d.receipts.append(r)
        }
        return r.id
    }

    func change(_ r: Receipt) {
        update { d in
            guard let i = d.receipts.firstIndex(where: { $0.id == r.id }) else { return }
            var new = r
            // Nytt navn på en linje betyr at den kan høre til en annen vare.
            for j in new.lines.indices {
                if let old = d.receipts[i].lines.first(where: { $0.id == new.lines[j].id }), old.name != new.lines[j].name, old.productID == new.lines[j].productID {
                    new.lines[j].productID = nil
                }
            }
            new.store = Stores.canonical(new.store, among: d.storeNames)
            d.link(&new)
            d.receipts[i] = new
            d.removeUnusedProducts()
        }
    }

    func delete(_ r: Receipt) {
        update { $0.delete(receipt: r.id) }
        Storage.deleteImages(r.pages)
    }

    func restore(_ d: AppData) { var d = d; d.improve(); update { $0 = d } }

    func deleteEverything() {
        Storage.deleteImages(data.imageNames)
        try? FileManager.default.removeItem(at: Storage.root.appendingPathComponent("for-husstand.json"))
        let p = Project(name: "Dagligdags", symbol: "cart.fill", color: 0)
        update { d in d = AppData(); d.projects = [p]; d.everydayProjectID = p.id; d.settings.onboarded = true }
    }
}
