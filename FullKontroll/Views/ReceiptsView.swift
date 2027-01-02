import SwiftUI

struct ReceiptsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var mode = 0

    var body: some View {
        NavigationStack(path: store.path(.receipts)) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.data.receipts.isEmpty {
                        Empty(symbol: "doc.text.image", title: "Ingen kvitteringer ennå", text: "Ta bilde av den første, så lager appen mappene selv.", button: "Legg til kvittering") { store.scan = ScanRequest() }
                    } else if !query.isEmpty {
                        let hits = store.data.search(query)
                        if hits.isEmpty { Empty(symbol: "magnifyingglass", title: "Ingen treff på «\(query)»", text: "Søk på butikk, vare, dato, beløp eller KID.") } else { ReceiptRows(receipts: hits) }
                    } else {
                        Picker("Visning", selection: $mode) { Text("Mapper").tag(0); Text("Etter dato").tag(1); Text("Garanti").tag(2) }.pickerStyle(.segmented)
                        switch mode {
                        case 0:
                            VStack(alignment: .leading, spacing: 2) {
                                Text(Fmt.kr(store.data.receipts.reduce(0) { $0 + $1.total }, exact: false)).figure(34)
                                Text("\(store.data.receipts.count) \(store.data.receipts.count == 1 ? "kvittering" : "kvitteringer") fra \(store.data.storeNames.count) \(store.data.storeNames.count == 1 ? "butikk" : "butikker")").font(.subheadline).foregroundStyle(Color.soft)
                            }.padding(.top, 2)
                            Folders(project: nil)
                        case 1: ByMonth(receipts: store.data.receipts)
                        default: Warranties()
                        }
                    }
                }.padding(20)
            }
            .screen().navigationTitle("Kvitteringer").routes()
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Butikk, vare, beløp eller dato")
        }
    }
}

/// Hovedmapper etter butikktype.
struct Folders: View {
    @EnvironmentObject var store: Store
    var project: UUID?
    var body: some View {
        let list = store.data.receipts.filter { project == nil || $0.touches(project!) }
        let types = Dictionary(grouping: list, by: \.storeType).sorted { $0.value.count == $1.value.count ? $0.key.title < $1.key.title : $0.value.count > $1.value.count }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            ForEach(types, id: \.key) { t, r in
                NavigationLink(value: Route.folder(t, project)) { tile(t, r) }.buttonStyle(.plain)
            }
        }
    }
    private func tile(_ t: StoreType, _ r: [Receipt]) -> some View {
        let sum = r.reduce(0) { a, x in a + (project.map { x.amount(in: $0) } ?? x.total) }
        let color = Color.tint(StoreType.allCases.firstIndex(of: t) ?? 0)
        return VStack(alignment: .leading, spacing: 10) {
            Badge(symbol: t.symbol, color: color, size: 42, solid: true)
            Text(t.title).font(.headline).lineLimit(2).multilineTextAlignment(.leading).frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            VStack(alignment: .leading, spacing: 1) {
                Text(Fmt.kr(sum, exact: false)).font(.body.weight(.semibold)).monospacedDigit()
                Text(r.count == 1 ? "1 kvittering" : "\(r.count) kvitteringer").font(.footnote).foregroundStyle(Color.soft)
            }
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 9)
            .background { FolderShape().fill(Color.card).shadow(color: .shade, radius: 9, y: 3) }.accessibilityElement(children: .combine)
    }
}

struct FolderShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path(roundedRect: CGRect(x: r.minX, y: r.minY + 9, width: r.width, height: r.height - 9), cornerRadius: 18, style: .continuous)
        p.addPath(Path(roundedRect: CGRect(x: r.minX, y: r.minY, width: r.width * 0.44, height: 40), cornerRadius: 13, style: .continuous))
        return p
    }
}

/// Butikkene i en hovedmappe.
struct FolderView: View {
    @EnvironmentObject var store: Store
    var type: StoreType
    var project: UUID?
    private struct Shop: Identifiable { var id: String; var receipts: [Receipt]; var sum: Ore }
    var body: some View {
        let list = store.data.receipts.filter { $0.storeType == type && (project == nil || $0.touches(project!)) }
        let shops = Dictionary(grouping: list, by: \.store).map { k, v in Shop(id: k, receipts: v, sum: v.reduce(0) { a, x in a + (project.map { x.amount(in: $0) } ?? x.total) }) }.sorted { $0.sum > $1.sum }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let p = store.data.project(project) { Label(p.name, systemImage: p.symbol).font(.subheadline).foregroundStyle(Color.soft) }
                RowCard(items: shops) { s in
                    NavigationLink(value: Route.shop(s.id, project)) {
                        ListRow(title: s.id, subtitle: s.receipts.count == 1 ? "1 kvittering" : "\(s.receipts.count) kvitteringer", value: Fmt.kr(s.sum), chevron: true) { Badge(symbol: "folder.fill", color: .tint(StoreType.allCases.firstIndex(of: type) ?? 0)) }
                    }.buttonStyle(.plain)
                }
            }.padding(20)
        }.screen().navigationTitle(type.title).navigationBarTitleDisplayMode(.large)
    }
}

/// En butikk: kvitteringene og varene derfra.
struct ShopView: View {
    @EnvironmentObject var store: Store
    var name: String
    var project: UUID?
    @State private var mode = 0
    @State private var renaming = false
    @State private var newName = ""
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let list = store.data.receipts.filter { $0.store == name && (project == nil || $0.touches(project!)) }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Visning", selection: $mode) { Text("Kvitteringer").tag(0); Text("Varer").tag(1) }.pickerStyle(.segmented)
                if mode == 0 { ByMonth(receipts: list) } else {
                    let stats = store.data.groupStats(project: project, store: name)
                    if stats.isEmpty { Empty(symbol: "shippingbox", title: "Ingen varer", text: "Kvitteringene her er ført med bare en sum.") }
                    ForEach(stats) { g in
                        Heading("\(g.group.emoji) \(g.group.name)")
                        RowCard(items: g.products) { p in
                            NavigationLink(value: Route.product(p.id)) { ListRow(title: p.product.name, subtitle: Analytics.quantityText(p.quantities), value: Fmt.kr(p.total), chevron: true) { EmojiBadge(emoji: g.group.emoji) } }.buttonStyle(.plain)
                        }
                    }
                }
            }.padding(20)
        }.screen().navigationTitle(name).navigationBarTitleDisplayMode(.large)
            .toolbar { ToolbarItem(placement: .primaryAction) { Menu {
                Button { newName = name; renaming = true } label: { Label("Endre navn på butikken", systemImage: "pencil") }
                let others = store.data.storeNames.filter { $0 != name }
                if !others.isEmpty { Menu { ForEach(others, id: \.self) { o in Button(o) { rename(o) } } } label: { Label("Samme butikk som …", systemImage: "arrow.triangle.merge") } }
            } label: { Label("Mer", systemImage: "ellipsis.circle") } } }
            .alert("Navn på butikken", isPresented: $renaming) { TextField("Navn", text: $newName); Button("Avbryt", role: .cancel) {}; Button("Lagre") { rename(newName) } } message: { Text("Gjelder alle kvitteringene herfra.") }
    }
    private func rename(_ n: String) {
        let n = n.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, n != name else { return }
        dismiss(); store.update { $0.renameStore(name, to: n) }; store.say("Butikken heter nå \(Stores.canonical(n, among: store.data.storeNames))")
    }
}

struct ByMonth: View {
    var receipts: [Receipt]
    var body: some View {
        let groups = Dictionary(grouping: receipts) { Period.month(containing: $0.date).start }.sorted { $0.key > $1.key }
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(groups, id: \.key) { d, list in
                HStack(alignment: .firstTextBaseline) {
                    Text(Fmt.month(d).capitalizedFirst).font(.headline)
                    Spacer()
                    Text(Fmt.kr(list.reduce(0) { $0 + $1.total }, exact: false)).font(.subheadline).foregroundStyle(Color.soft).monospacedDigit()
                }.padding(.top, 6)
                ReceiptRows(receipts: list.sorted { $0.date > $1.date })
            }
        }
    }
}

struct ReceiptRows: View {
    @EnvironmentObject var store: Store
    var receipts: [Receipt]
    var body: some View {
        RowCard(items: receipts) { r in NavigationLink(value: Route.receipt(r.id)) { ReceiptRow(receipt: r) }.buttonStyle(.plain) }
    }
}

struct ReceiptRow: View {
    @EnvironmentObject var store: Store
    var receipt: Receipt
    var body: some View {
        let unpaid = receipt.kind == .invoice && receipt.invoice?.paid == false
        ListRow(title: receipt.store, subtitle: Self.summary(receipt), value: Fmt.kr(receipt.total), valueNote: unpaid ? "Ikke betalt" : Fmt.dayMonth(receipt.date), chevron: true) {
            if let n = receipt.pages.first, let i = Thumb.image(n) {
                Image(uiImage: i).resizable().scaledToFill().frame(width: 40, height: 48, alignment: .top).clipShape(RoundedRectangle(cornerRadius: 7)).overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.line) }.accessibilityHidden(true)
            } else { Badge(symbol: receipt.kind == .invoice ? "doc.text.fill" : receipt.storeType.symbol, color: .tint(StoreType.allCases.firstIndex(of: receipt.storeType) ?? 0)) }
        }
    }
    /// «Rømme, kjøttdeig og 5 til»
    static func summary(_ r: Receipt) -> String {
        let n = r.lines.filter { !$0.isDeposit && $0.total >= 0 }.sorted { $0.total > $1.total }.map { $0.name.components(separatedBy: " ").prefix(2).joined(separator: " ") }
        if n.isEmpty { return r.kind == .invoice ? "Faktura" : r.isManual ? "Bare sum" : "" }
        if n.count == 1 { return n[0] }
        return n.count == 2 ? "\(n[0]) og \(n[1])" : "\(n[0]), \(n[1]) og \(n.count - 2) til"
    }
}

@MainActor enum Thumb {
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ name: String) -> UIImage? {
        if let i = cache.object(forKey: name as NSString) { return i }
        let o = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 260] as CFDictionary
        guard let s = CGImageSourceCreateWithURL(Storage.imageURL(name) as CFURL, nil), let c = CGImageSourceCreateThumbnailAtIndex(s, 0, o) else { return nil }
        let i = UIImage(cgImage: c); cache.setObject(i, forKey: name as NSString); return i
    }
}

/// Alt med åpent kjøp eller garanti som ikke er gått ut.
struct Warranties: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let today = Fmt.calendar.startOfDay(for: Date())
        let returns = store.data.receipts.filter { ($0.returnBy ?? .distantPast) >= today }.sorted { $0.returnBy! < $1.returnBy! }
        let covered = store.data.receipts.filter { ($0.warrantyUntil ?? .distantPast) >= today }.sorted { $0.warrantyUntil! < $1.warrantyUntil! }
        if returns.isEmpty && covered.isEmpty {
            Empty(symbol: "checkmark.shield", title: "Ingen garantier ennå", text: "Åpne en kvittering og velg hvor lenge du kan bytte eller reklamere. Da finner du den igjen her, og får beskjed i tide.")
        }
        if !returns.isEmpty { Heading("Kan byttes"); rows(returns) { "Til \(Fmt.date($0.returnBy!))" } }
        if !covered.isEmpty { Heading("Garanti og reklamasjon"); rows(covered) { "Til \(Fmt.date($0.warrantyUntil!))" } }
    }
    private func rows(_ l: [Receipt], _ t: @escaping (Receipt) -> String) -> some View {
        RowCard(items: l) { r in
            NavigationLink(value: Route.receipt(r.id)) { ListRow(title: r.store, subtitle: ReceiptRow.summary(r) + "\n" + t(r), value: Fmt.kr(r.total), chevron: true) { Badge(symbol: "checkmark.shield.fill", color: .good) } }.buttonStyle(.plain)
        }
    }
}
