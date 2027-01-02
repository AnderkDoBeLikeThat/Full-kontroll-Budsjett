import SwiftUI

struct ShoppingView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    @State private var browsing = false
    @State private var clearing = false
    @FocusState private var focused: Bool

    var body: some View {
        let items = store.data.shopping
        let left = items.filter { !$0.done }, done = items.filter(\.done)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                entryField
                hints
                if items.isEmpty {
                    Empty(symbol: "checklist", title: "Handlelisten er tom", text: "Skriv inn en vare, velg blant vanlige varer, eller planlegg middagene så kommer alt du trenger hit.", button: "Velg blant vanlige varer") { browsing = true }
                } else {
                    progress(items, left: left.count)
                    ForEach(sections(left)) { s in
                        Text("\(s.section.emoji)  \(s.section.name)").font(.headline).padding(.top, 6).accessibilityAddTraits(.isHeader)
                        RowCard(items: s.items) { row($0) }
                    }
                    if !done.isEmpty {
                        Heading("I kurven", actionTitle: "Fjern disse") { withAnimation { store.update { d in d.shopping.removeAll { $0.done } } } }
                        RowCard(items: done) { row($0) }
                    }
                }
            }.padding(20)
        }
        .hideKeyboardOnScroll().screen().navigationTitle("Handleliste").navigationBarTitleDisplayMode(.large)
        .toolbar { ToolbarItem(placement: .primaryAction) { menu(left) } }
        .sheet(isPresented: $browsing) { GrocerySheet().environmentObject(store) }
        .confirmationDialog("Tømme hele handlelisten?", isPresented: $clearing, titleVisibility: .visible) { Button("Tøm listen", role: .destructive) { withAnimation { store.update { $0.clearShopping() } } } }
        // Skjermen skal ikke slukke mens du går i butikken.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private struct Part: Identifiable { var section: Groceries.Section; var items: [ShoppingItem]; var id: String { section.name } }
    private func sections(_ items: [ShoppingItem]) -> [Part] {
        let all = Groceries.sections + [Groceries.other]
        let g = Dictionary(grouping: items) { Groceries.order($0.name) }
        return g.keys.sorted().map { Part(section: all[min($0, all.count - 1)], items: g[$0]!) }
    }

    private func menu(_ left: [ShoppingItem]) -> some View {
        Menu {
            NavigationLink(value: Route.meals) { Label("Ukens middager", systemImage: "fork.knife") }
            if !left.isEmpty { ShareLink(item: left.map { "• " + $0.name + (amount($0).map { ", " + $0 } ?? "") }.joined(separator: "\n")) { Label("Send listen", systemImage: "square.and.arrow.up") } }
            if !store.data.shopping.isEmpty { Button(role: .destructive) { clearing = true } label: { Label("Tøm listen", systemImage: "trash") } }
        } label: { Label("Mer", systemImage: "ellipsis.circle") }
    }

    private var entryField: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                TextField("Legg til vare", text: $text).focused($focused).submitLabel(.done).onSubmit(add).padding(.horizontal, 14).frame(minHeight: 48).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                Button(action: add) { Image(systemName: "plus").font(.headline).foregroundStyle(Color.onBrand).frame(width: 48, height: 48).background(Color.brand, in: RoundedRectangle(cornerRadius: 14)) }.accessibilityLabel("Legg til")
            }
            if !store.data.shopping.isEmpty { Button { browsing = true } label: { Label("Vanlige varer", systemImage: "basket.fill") }.buttonStyle(PrimaryButton(quiet: true)) }
        }
    }

    @ViewBuilder private var hints: some View {
        let own = QuickEntry.suggestions(text, data: store.data, limit: 3)
        let common = Groceries.suggestions(text, limit: 6)
        if !own.isEmpty || !common.isEmpty {
            Flow {
                ForEach(common, id: \.self) { n in Button { append(n) } label: { Chip(text: n) }.buttonStyle(.plain) }
                ForEach(own) { p in Button { append(p.name, p.id) } label: { Chip(text: p.name, symbol: "clock.arrow.circlepath") }.buttonStyle(.plain) }
            }
        }
    }

    private func progress(_ items: [ShoppingItem], left: Int) -> some View {
        let sum = expected(items)
        let text: String = left == 0 ? "Alt er i kurven" : "\(left) \(left == 1 ? "vare" : "varer") igjen"
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(text).font(.headline)
                Spacer()
                if sum > 0 { Text("Fra \(Fmt.kr(sum, exact: false))").font(.subheadline).foregroundStyle(Color.soft) }
            }
            Meter(value: Double(items.count - left) / Double(max(1, items.count)), color: .brand)
            if sum > 0 { Text("Regnet ut fra varene du har kjøpt før. Varer uten pris er ikke med.").font(.footnote).foregroundStyle(Color.soft) }
        }.card(14)
    }

    private func expected(_ items: [ShoppingItem]) -> Ore {
        var sum: Ore = 0
        for i in items where !i.done { if let p = price(i) { sum += Int((Double(p.price) * store.data.packs(i)).rounded()) } }
        return sum
    }
    private func price(_ i: ShoppingItem) -> StorePrice? { i.productID.flatMap { store.data.cheapest($0) } }

    /// «600 g» til middagene, eller antallet du har valgt selv.
    private func amount(_ i: ShoppingItem) -> String? {
        let need = Cookbook.text((i.parts ?? []).compactMap(\.amount), of: i.name, shop: true)
        if !need.isEmpty { return i.quantity > 1 ? "\(need), \(Fmt.number(i.quantity)) stk" : need }
        return i.quantity > 1 ? "\(Fmt.number(i.quantity)) stk" : nil
    }

    private func detail(_ i: ShoppingItem) -> String? {
        var out: [String] = []
        let meals = (i.parts ?? []).map(\.title)
        if !meals.isEmpty { out.append("Til " + Array(Set(meals)).sorted().joined(separator: " og ")) }
        if let p = price(i) { out.append("\(Fmt.kr(p.price)) hos \(p.store)") }
        return out.isEmpty ? nil : out.joined(separator: " · ")
    }

    private func row(_ i: ShoppingItem) -> some View {
        HStack(spacing: 10) {
            Button { withAnimation(.snappy) { set(i.id) { $0.done.toggle() } }; Haptic.tap() } label: {
                HStack(spacing: 12) {
                    Image(systemName: i.done ? "checkmark.circle.fill" : "circle").font(.system(size: 28)).foregroundStyle(i.done ? Color.brand : Color.soft).frame(width: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(i.name).font(.body.weight(.medium)).strikethrough(i.done)
                        if !i.done, let d = detail(i) { Text(d).font(.subheadline).foregroundStyle(Color.soft).lineLimit(2) }
                    }
                    Spacer(minLength: 4)
                }.frame(minHeight: 46).contentShape(Rectangle()).opacity(i.done ? 0.55 : 1).accessibilityElement(children: .combine)
            }.buttonStyle(.plain).accessibilityAddTraits(i.done ? .isSelected : [])
            Menu {
                ForEach([1.0, 2, 3, 4, 5, 6, 8, 10], id: \.self) { n in Button("\(Fmt.number(n)) stk") { set(i.id) { $0.quantity = n } } }
                Button("Fjern", role: .destructive) { withAnimation { store.update { $0.shopping.removeAll { $0.id == i.id } } } }
            } label: {
                Text(amount(i) ?? "1").font(.subheadline.weight(.semibold)).monospacedDigit().multilineTextAlignment(.center).padding(.horizontal, 10).frame(minWidth: 44, minHeight: 44).background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
            }.frame(maxWidth: 110, alignment: .trailing).accessibilityLabel("Antall \(amount(i) ?? "1")")
        }
    }

    private func set(_ id: UUID, _ f: (inout ShoppingItem) -> Void) { store.update { d in if let i = d.shopping.firstIndex(where: { $0.id == id }) { f(&d.shopping[i]) } } }
    private func append(_ n: String, _ p: UUID? = nil, _ q: Double = 1) { withAnimation { store.update { $0.addToList(n, product: p, quantity: q) } }; text = "" }
    private func add() {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        // Flere varer kan skrives på én gang med komma mellom.
        withAnimation { store.update { d in for part in t.components(separatedBy: ", ") { d.addTyped(part) } } }
        text = ""; focused = true
    }
}

/// Vanlige matvarer etter avdeling. Trykk legger til, nytt trykk tar bort.
struct GrocerySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var open: Set<String> = ["Kjøpt ofte", "Frukt og grønt"]

    var body: some View {
        let onList = Set(store.data.shopping.filter { !$0.done }.map { TextTools.normalize($0.name) })
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                        let hits = Groceries.suggestions(query, limit: 40)
                        if hits.isEmpty { Button { toggle(query.trimmingCharacters(in: .whitespaces).capitalizedFirst, false); query = "" } label: { Label("Legg til «\(query)»", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true)) }
                        else { chips(hits, onList) }
                    } else {
                        let often = store.data.oftenBought()
                        if !often.isEmpty { section("⭐️", "Kjøpt ofte", often, onList) }
                        ForEach(Groceries.sections) { s in section(s.emoji, s.name, s.items, onList) }
                    }
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle("Vanlige varer").navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Søk i varene")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Ferdig") { dismiss() } } }
        }
    }

    private func section(_ emoji: String, _ name: String, _ items: [String], _ onList: Set<String>) -> some View {
        let isOpen = open.contains(name)
        return VStack(alignment: .leading, spacing: 12) {
            Button { withAnimation(.snappy) { if isOpen { open.remove(name) } else { open.insert(name) } } } label: {
                HStack {
                    Text("\(emoji)  \(name)").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.down").font(.footnote.weight(.bold)).foregroundStyle(Color.soft).rotationEffect(.degrees(isOpen ? 180 : 0))
                }.frame(minHeight: 44).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityValue(isOpen ? "Åpen" : "Lukket")
            if isOpen { chips(items, onList) }
        }.card(14)
    }

    private func chips(_ items: [String], _ onList: Set<String>) -> some View {
        Flow {
            ForEach(items, id: \.self) { n in
                let on = onList.contains(TextTools.normalize(n))
                Button { toggle(n, on) } label: { Chip(text: n, symbol: on ? "checkmark" : nil, on: on) }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func toggle(_ n: String, _ on: Bool) {
        Haptic.tap()
        store.update { d in
            if on { d.shopping.removeAll { !$0.done && TextTools.normalize($0.name) == TextTools.normalize(n) } } else { d.addToList(n) }
        }
    }
}
