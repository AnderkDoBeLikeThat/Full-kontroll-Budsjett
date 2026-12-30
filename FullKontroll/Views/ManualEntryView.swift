import SwiftUI

/// Kjøp uten kvittering. Enten bare en sum, eller varer med pris fra tidligere kjøp.
struct ManualEntryView: View {
    @EnvironmentObject var store: Store
    @State private var receipt: Receipt
    @State private var text = ""
    @State private var total: Ore?
    @State private var totalTouched = false
    @State private var editing: ReceiptLine?
    @FocusState private var typing: Bool
    var done: () -> Void

    init(project: UUID, done: @escaping () -> Void) {
        _receipt = State(initialValue: Receipt(projectID: project, store: "", date: Date(), total: 0)); self.done = done
    }

    private var unknown: Int { receipt.lines.filter { !$0.hasPrice }.count }
    private var final: Ore { total ?? receipt.lineSum }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Skriv det som du ville sagt det").font(.headline)
                    TextField("2 melk, brød 39,90 og 3 tec7 hvit på Byggmax i går", text: $text, axis: .vertical).lineLimit(2...5).focused($typing)
                        .padding(12).background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
                    Button("Fyll ut for meg", action: fill).buttonStyle(PrimaryButton(quiet: true)).disabled(text.trimmingCharacters(in: .whitespaces).count < 2)
                    Text("Du kan også bruke mikrofonen på tastaturet. Varer du har kjøpt før, får prisen fra sist.").font(.footnote).foregroundStyle(Color.soft)
                }.card()

                VStack(spacing: 4) {
                    Text("Sum").font(.subheadline).foregroundStyle(Color.soft)
                    AmountField(title: "Sum", ore: Binding(get: { total ?? (receipt.lineSum > 0 ? receipt.lineSum : nil) }, set: { total = $0; totalTouched = true }), big: true)
                    if unknown > 0 && total == nil { Text("Uten \(unknown == 1 ? "varen" : "de \(unknown) varene") med ukjent pris").font(.footnote).foregroundStyle(Color.warn) }
                }.card(18)

                if !recentStores.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) { ForEach(recentStores, id: \.self) { s in Button { pick(s) } label: { Chip(text: s, on: receipt.store == s) }.buttonStyle(.plain) } }.padding(.horizontal, 20)
                    }.padding(.horizontal, -20)
                }
                VStack(spacing: 0) {
                    FieldRow(label: "Butikk") { TextField("Valgfritt", text: $receipt.store).multilineTextAlignment(.trailing).font(.body.weight(.semibold)).onChange(of: receipt.store) { _, s in guessType(s) } }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Dato") { DatePicker("Dato", selection: $receipt.date, displayedComponents: .date).labelsHidden() }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Prosjekt") { Picker("Prosjekt", selection: $receipt.projectID) { ForEach(store.activeProjects) { Text($0.name).tag($0.id) } }.labelsHidden() }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Kategori") { Picker("Kategori", selection: $receipt.categoryID) { ForEach(store.data.categories.filter { !$0.isIncome }) { Text($0.name).tag($0.id) } }.labelsHidden() }
                }.padding(.horizontal, 16).padding(.vertical, 4).background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Heading("Varer")
                if receipt.lines.isEmpty { Text("Du trenger ikke føre varene. Summen er nok.").font(.subheadline).foregroundStyle(Color.soft) }
                LineList(lines: receipt.lines) { editing = $0 }
                Button { editing = ReceiptLine(raw: "", name: "", total: 0, priceUnknown: true) } label: { Label("Legg til vare", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true))
            }.padding(20)
        }
        .hideKeyboardOnScroll()
        .safeAreaInset(edge: .bottom) {
            Button(final > 0 ? "Lagre \(Fmt.kr(final))" : "Lagre", action: save).buttonStyle(PrimaryButton()).disabled(final <= 0 && receipt.lines.isEmpty)
                .padding(.horizontal, 20).padding(.vertical, 10).background(Color.paper)
        }
        .navigationTitle("Uten kvittering").navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { l in
            LineEditor(line: l, image: nil, projectID: receipt.projectID, store: receipt.store) { n in
                if let i = receipt.lines.firstIndex(where: { $0.id == n.id }) { receipt.lines[i] = n } else { receipt.lines.append(n) }
                if !totalTouched { total = nil }
            } delete: { receipt.lines.removeAll { $0.id == l.id } }.environmentObject(store)
        }
    }

    private var recentStores: [String] {
        var out: [String] = []
        for r in store.data.receipts.sorted(by: { $0.date > $1.date }) where r.kind == .receipt && !out.contains(r.store) { out.append(r.store); if out.count == 8 { break } }
        return out
    }

    private func pick(_ s: String) { receipt.store = s; guessType(s); Haptic.tap() }

    private func guessType(_ s: String) {
        if let last = store.data.receipts.last(where: { $0.store.lowercased() == s.lowercased() }) { receipt.storeType = last.storeType; receipt.categoryID = last.categoryID }
        else if let t = Stores.all.first(where: { $0.name.lowercased() == s.lowercased() })?.type { receipt.storeType = t; receipt.categoryID = t.defaultCategory }
    }

    private func fill() {
        typing = false
        let r = QuickEntry.parse(text, data: store.data)
        withAnimation {
            if let s = r.store { receipt.store = s; if let t = r.storeType { receipt.storeType = t; receipt.categoryID = t.defaultCategory } }
            if let d = r.date { receipt.date = d }
            if let t = r.total { total = t; totalTouched = true }
            receipt.lines += r.lines
            if r.store == nil && receipt.store.isEmpty && !receipt.lines.isEmpty {
                let t = Catalog.storeType(fromGroups: receipt.lines.compactMap { Catalog.classify($0.name) }); receipt.storeType = t; receipt.categoryID = t.defaultCategory
            }
            text = ""
        }
        Haptic.success()
    }

    private func save() {
        var r = receipt
        r.total = final
        if r.store.trimmingCharacters(in: .whitespaces).isEmpty { r.store = "Uten kvittering" }
        // Kjenner vi summen og alle priser unntatt én, er den siste prisen gitt.
        let open = r.lines.indices.filter { !r.lines[$0].hasPrice }
        if open.count == 1, r.total > r.lineSum, r.lines.count > 1 { r.lines[open[0]].total = r.total - r.lineSum; r.lines[open[0]].priceUnknown = nil; r.lines[open[0]].estimated = true }
        store.save(Draft(receipt: r, images: [], doubts: [], passes: 0, proven: false))
        store.say("Kjøpet er lagret"); Haptic.success(); done()
    }
}
