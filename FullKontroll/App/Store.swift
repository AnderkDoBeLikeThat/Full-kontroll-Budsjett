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

enum ScanSource: String, Identifiable { case choose, camera, photos, file, manual; var id: String { rawValue } }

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
        if data.projects.isEmpty {
            let p = Project(name: "Dagligdags", symbol: "cart.fill", color: 0)
            data.projects = [p]; data.everydayProjectID = p.id
        }
        tick()
        // Uten lesbare data vet vi ikke hvilke bilder som er i bruk, så da ryddes ingenting.
        if !isDemo && loaded != nil { Storage.cleanImages(keeping: Set(data.receipts.flatMap(\.pages))) }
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
    func reloadIfLocked() { if !isDemo, Storage.locked, let d = Storage.load() { data = d; tick() } }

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

    // MARK: Kvitteringer

    func draft(from out: ReceiptReader.Output, project: UUID?) -> Draft {
        let p = out.parsed
        var r = Receipt(projectID: project ?? everyday, store: p.store ?? "", storeType: p.storeType, categoryID: p.storeType.defaultCategory,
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
        if r.store.trimmingCharacters(in: .whitespaces).isEmpty { r.store = "Ukjent butikk" }
        update { d in
            d.link(&r)
            d.receipts.append(r)
        }
        sortUnknown()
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
            d.link(&new)
            d.receipts[i] = new
            d.removeUnusedProducts()
        }
    }

    func delete(_ r: Receipt) {
        update { d in d.receipts.removeAll { $0.id == r.id }; d.removeUnusedProducts() }
        Storage.deleteImages(r.pages)
    }

    /// Lar modellen på telefonen plassere varer ordlisten ikke kjenner.
    func sortUnknown() {
        guard data.settings.smartAI, SmartSort.isAvailable else { return }
        let names = data.products.filter { $0.group == Catalog.otherGroup && !$0.edited }.map(\.name)
        guard !names.isEmpty else { return }
        Task {
            let g = await SmartSort.groups(for: names)
            guard !g.isEmpty else { return }
            update { d in for i in d.products.indices where d.products[i].group == Catalog.otherGroup { if let n = g[d.products[i].name] { d.products[i].group = n } } }
        }
    }

    func restore(_ d: AppData) { update { $0 = d } }

    func deleteEverything() {
        Storage.deleteImages(data.receipts.flatMap(\.pages))
        try? FileManager.default.removeItem(at: Storage.root.appendingPathComponent("for-husstand.json"))
        let p = Project(name: "Dagligdags", symbol: "cart.fill", color: 0)
        update { d in d = AppData(); d.projects = [p]; d.everydayProjectID = p.id; d.settings.onboarded = true }
    }
}
