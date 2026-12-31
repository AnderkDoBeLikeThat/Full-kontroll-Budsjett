import SwiftUI
import Charts

enum RangePreset: String, CaseIterable, Identifiable {
    case month = "Denne måneden", last = "Forrige måned", days90 = "Siste 90 dager", year = "I år", lastYear = "I fjor", all = "Alt", custom = "Velg datoer"
    var id: String { rawValue }
    func period(_ from: Date, _ to: Date) -> Period? {
        let now = Date(), y = Fmt.calendar.component(.year, from: now)
        switch self {
        case .month: return .month(containing: now)
        case .last: return Period.month(containing: now).shifted(months: -1)
        case .days90: return .days(Fmt.calendar.date(byAdding: .day, value: -89, to: now)!, now)
        case .year: return .year(y)
        case .lastYear: return .year(y - 1)
        case .all: return nil
        case .custom: return .days(from, to)
        }
    }
    static func matching(_ period: Period?) -> (preset: RangePreset, from: Date, to: Date) {
        let now = Date()
        let p: RangePreset = period == nil ? .all : allCases.first { $0 != .custom && $0 != .all && $0.period(now, now) == period } ?? .custom
        return (p, period?.start ?? Fmt.calendar.date(byAdding: .month, value: -1, to: now)!, period?.lastDay ?? now)
    }
}

struct RangePicker: View {
    @Binding var preset: RangePreset
    @Binding var from: Date
    @Binding var to: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollViewReader { reader in ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { ForEach(RangePreset.allCases) { p in Button { withAnimation(.snappy) { preset = p } } label: { Chip(text: p.rawValue, symbol: p == .custom ? "calendar" : nil, on: preset == p) }.buttonStyle(.plain).id(p) } }.padding(.horizontal, 20)
            }.onAppear { reader.scrollTo(preset, anchor: .center) } }.padding(.horizontal, -20)
            if preset == .custom {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) { field("Fra", $from); field("Til", $to); Spacer(minLength: 0) }
                    VStack(alignment: .leading) { field("Fra", $from); field("Til", $to) }
                }
            }
        }
    }
    private func field(_ t: String, _ d: Binding<Date>) -> some View { HStack(spacing: 6) { Text(t).foregroundStyle(Color.soft).fixedSize(); DatePicker(t, selection: d, displayedComponents: .date).labelsHidden() } }
}

/// Alt du har kjøpt, samlet på tvers av butikker.
struct ItemsView: View {
    @EnvironmentObject var store: Store
    @State private var preset: RangePreset = .year
    @State private var from = Fmt.calendar.date(byAdding: .month, value: -1, to: Date())!
    @State private var to = Date()
    @State private var project: UUID?
    @State private var query = ""
    @State private var merging = false

    var body: some View {
        NavigationStack(path: store.path(.items)) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.data.products.isEmpty {
                        Empty(symbol: "chart.bar.fill", title: "Varene dine havner her", text: "Når du legger inn kvitteringer, samles like varer med mengde og sum, uansett butikk.", button: "Legg til kvittering") { store.scan = ScanRequest() }
                    } else {
                        RangePicker(preset: $preset, from: $from, to: $to)
                        if query.isEmpty, !store.data.unsorted.isEmpty { UnsortedRow() }
                        ItemsList(period: preset.period(from, to), project: project, query: query, header: true, folders: true)
                        links
                    }
                }.padding(20)
            }
            .screen().navigationTitle("Varer").routes()
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Søk etter en vare")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Prosjekt", selection: $project) { Text("Alle prosjekter").tag(UUID?.none); ForEach(store.data.projects) { Text($0.label).tag(UUID?.some($0.id)) } }
                    } label: { Label(store.data.project(project)?.name ?? "Alle prosjekter", systemImage: project == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill") }
                }
            }
            .sheet(isPresented: $merging) { MergeView().environmentObject(store) }
        }
    }

    @ViewBuilder private var links: some View {
        let n = store.data.mergeSuggestions().count
        VStack(spacing: 0) {
            if n > 0 {
                Button { merging = true } label: { ListRow(title: "Er dette samme vare?", subtitle: n == 1 ? "Ett forslag å se på" : "\(n) forslag å se på", chevron: true) { Badge(symbol: "arrow.triangle.merge", color: .warn) } }.padding(.vertical, 8)
                Divider().overlay(Color.line).padding(.leading, 52)
            }
            NavigationLink(value: Route.prices) { ListRow(title: "Prisene dine", subtitle: "Hva har blitt dyrere, og hvor er det billigst?", chevron: true) { Badge(symbol: "chart.line.uptrend.xyaxis", color: .tint(2)) } }.padding(.vertical, 8)
            Divider().overlay(Color.line).padding(.leading, 52)
            NavigationLink(value: Route.shopping) { ListRow(title: "Handleliste", subtitle: "Med pris og billigste butikk", chevron: true) { Badge(symbol: "checklist", color: .tint(0)) } }.padding(.vertical, 8)
        }.buttonStyle(.plain).padding(.horizontal, 14).padding(.vertical, 4).surface().padding(.top, 6)
    }
}

/// Avdeling, gruppe og vare. Brukes i Varer og inne i prosjekter.
struct ItemsList: View {
    @EnvironmentObject var store: Store
    var period: Period?
    var project: UUID?
    var query = ""
    var header = false
    /// Vis de store mappene først, for eksempel «Byggevarehandel».
    var folders = false
    var area: Catalog.Area?

    var body: some View {
        let all = store.data.groupStats(in: period, project: project).filter { g in area.map { Catalog.area(department: g.group.department) == $0 } ?? true }
        let stats = query.isEmpty ? all : filter(all)
        if stats.isEmpty {
            Empty(symbol: "shippingbox", title: query.isEmpty ? "Ingen varer i perioden" : "Ingen treff på «\(query)»", text: query.isEmpty ? "Velg en annen periode." : "Prøv et kortere ord eller en annen periode.")
        } else {
            let total = stats.reduce(0) { $0 + $1.total }
            if header {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Fmt.kr(total)).figure(34)
                    Text("\(stats.reduce(0) { $0 + $1.products.count }) varer i \(stats.count) grupper" + (period.map { ", \($0.title)" } ?? "")).font(.subheadline).foregroundStyle(Color.soft)
                }.padding(.top, 2)
            }
            if !query.isEmpty {
                let products = stats.flatMap { g in g.products }
                RowCard(items: products) { p in productRow(p) }
            } else if folders && Set(stats.map { Catalog.area(department: $0.group.department) }).count > 1 {
                areas(stats, total)
            } else {
                let order = Dictionary(grouping: stats, by: { $0.group.department }).map { (name: $0.key, groups: $0.value, sum: $0.value.reduce(0) { $0 + $1.total }) }.sorted { $0.sum > $1.sum }
                ForEach(order, id: \.name) { d in
                    HStack(alignment: .firstTextBaseline) {
                        Text(d.name).font(.headline).accessibilityAddTraits(.isHeader); Spacer()
                        Text(Fmt.kr(d.sum, exact: false)).font(.subheadline).foregroundStyle(Color.soft).monospacedDigit()
                    }.padding(.top, 8)
                    ForEach(d.groups) { g in GroupCard(g: g, period: period, project: project) }
                }
            }
        }
    }

    private struct AreaStat: Identifiable { var area: Catalog.Area; var groups: [GroupStat]; var sum: Ore; var id: String { area.id } }

    private func areas(_ stats: [GroupStat], _ total: Ore) -> some View {
        let list = Dictionary(grouping: stats) { Catalog.area(department: $0.group.department) }.map { AreaStat(area: $0.key, groups: $0.value, sum: $0.value.reduce(0) { $0 + $1.total }) }.sorted { $0.sum > $1.sum }
        return VStack(spacing: 12) {
            ForEach(list) { a in
                NavigationLink(value: Route.area(a.area, period, project)) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            Badge(symbol: a.area.symbol, color: .tint(a.area.color), size: 48, solid: true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(a.area.rawValue).font(.headline)
                                Text(a.groups.prefix(3).map(\.group.name).joined(separator: ", ")).font(.subheadline).foregroundStyle(Color.soft).lineLimit(1)
                            }
                            Spacer(minLength: 6)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.soft.opacity(0.7)).accessibilityHidden(true)
                        }
                        HStack(spacing: 14) {
                            Text(Fmt.kr(a.sum, exact: false)).font(.title3.weight(.bold)).monospacedDigit().fixedSize()
                            Meter(value: Double(a.sum) / Double(max(1, total)), color: .tint(a.area.color), height: 7)
                        }
                    }.card().accessibilityElement(children: .combine)
                }.buttonStyle(.plain)
            }
        }
    }

    private func productRow(_ p: ProductStat) -> some View {
        NavigationLink(value: Route.product(p.id)) {
            ListRow(title: p.product.name, subtitle: Analytics.quantityText(p.quantities) + ", " + p.product.group.lowercased(), value: Fmt.kr(p.total), chevron: true) { EmojiBadge(emoji: Catalog.info(p.product.group).emoji) }
        }.buttonStyle(.plain)
    }

    private func filter(_ s: [GroupStat]) -> [GroupStat] {
        let words = Matcher.key(query).split(separator: " ").map(String.init)
        return s.compactMap { g in
            let hits = g.products.filter { p in
                let hay = Matcher.key(p.product.name) + " " + p.product.aliases.joined(separator: " ") + " " + TextTools.normalize(g.group.name)
                return words.allSatisfy { hay.contains($0) }
            }
            return hits.isEmpty ? nil : GroupStat(group: g.group, products: hits)
        }
    }
}

/// Varene i en gruppe, hver for seg: 48x98, 48x98 impregnert og 48x68 hvit er tre ulike varer.
struct GroupCard: View {
    var g: GroupStat
    var period: Period?
    var project: UUID?
    private let limit = 5
    var body: some View {
        // Varer appen ikke kjenner, står med sitt eget navn. Gruppen sier ingenting om dem.
        let loose = Catalog.looseGroups.contains(g.group.name)
        VStack(spacing: 0) {
            if g.products.count > 1 && !loose {
                NavigationLink(value: Route.group(g.id, period, project)) {
                    HStack(spacing: 8) {
                        Text(g.group.emoji).accessibilityHidden(true)
                        Text(g.group.name).font(.subheadline.weight(.semibold)); Spacer(minLength: 8)
                        Text(Fmt.kr(g.total, exact: false)).font(.subheadline.weight(.semibold)).monospacedDigit()
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.soft.opacity(0.7)).accessibilityHidden(true)
                    }.foregroundStyle(Color.brand).frame(minHeight: 42).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Divider().overlay(Color.line)
            }
            ForEach(g.products.prefix(loose ? 50 : limit)) { p in
                NavigationLink(value: Route.product(p.id)) {
                    ListRow(title: p.product.name, subtitle: Analytics.quantityText(p.quantities) + (g.products.count == 1 && !loose ? ", " + g.group.name.lowercased() : p.stores > 1 ? " fra \(p.stores) butikker" : ""), value: Fmt.kr(p.total, exact: false), chevron: true) { EmojiBadge(emoji: g.group.emoji) }
                }.buttonStyle(.plain).padding(.vertical, 8)
                if p.id != g.products.prefix(loose ? 50 : limit).last?.id { Divider().overlay(Color.line).padding(.leading, 52) }
            }
            if !loose && g.products.count > limit {
                Divider().overlay(Color.line)
                NavigationLink(value: Route.group(g.id, period, project)) { Text("Se alle \(g.products.count)").font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle()) }.buttonStyle(.plain)
            }
        }.padding(.horizontal, 14).padding(.vertical, 4).surface()
    }
}

/// Alt i én stor mappe, for eksempel Byggevarehandel.
struct AreaDetail: View {
    @EnvironmentObject var store: Store
    var area: Catalog.Area
    var project: UUID?
    @State private var preset: RangePreset
    @State private var from: Date
    @State private var to: Date
    @State private var query = ""

    init(area: Catalog.Area, period: Period?, project: UUID?) {
        self.area = area; self.project = project
        let r = RangePreset.matching(period)
        _preset = State(initialValue: r.preset); _from = State(initialValue: r.from); _to = State(initialValue: r.to)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                RangePicker(preset: $preset, from: $from, to: $to)
                ItemsList(period: preset.period(from, to), project: project, query: query, header: true, area: area)
            }.padding(20)
        }.screen().navigationTitle(area.rawValue).navigationBarTitleDisplayMode(.large).searchable(text: $query, prompt: "Søk i \(area.rawValue.lowercased())")
    }
}

struct UnsortedRow: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let n = store.data.unsorted.count
        NavigationLink(value: Route.unsorted) {
            ListRow(title: n == 1 ? "1 ny vare" : "\(n) nye varer", subtitle: "Registrert automatisk. Finn dem hos butikken hvis du vil.", chevron: true) { Badge(symbol: "questionmark", color: .warn) }.card(12)
        }.buttonStyle(.plain)
    }
}

/// Varer appen ikke kjenner. Et trykk, velg gruppe, ferdig.
struct UnsortedView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Product?
    var body: some View {
        let list = store.data.unsorted
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if list.isEmpty { Empty(symbol: "checkmark.circle.fill", title: "Alt er sortert", text: "Når appen møter en vare den ikke kjenner, spør den deg her.") } else {
                    Text("Disse er registrert med navnet fra kvitteringen. Trykk på en for å se den på kvitteringen og finne den hos butikken. Appen husker svaret.").font(.subheadline).foregroundStyle(Color.soft)
                    RowCard(items: list) { p in
                        let s = store.data.stat(for: p.id)
                        Button { editing = p } label: { ListRow(title: p.name, subtitle: s?.purchases.first?.store, value: s.map { Fmt.kr($0.total) }, chevron: true) { EmojiBadge(emoji: Catalog.info(p.group).emoji) } }.buttonStyle(.plain)
                    }
                }
            }.padding(20)
        }.screen().navigationTitle("Nye varer").navigationBarTitleDisplayMode(.large).sheet(item: $editing) { UnknownItem(product: $0).environmentObject(store) }
    }
}

struct MonthBars: View {
    var purchases: [Purchase]
    private struct Bar: Identifiable { var id: Date; var sum: Double }
    var body: some View {
        let bars = Dictionary(grouping: purchases) { Period.month(containing: $0.date).start }.map { Bar(id: $0.key, sum: Double($0.value.reduce(0) { $0 + $1.line.total }) / 100) }.sorted { $0.id < $1.id }.suffix(12)
        if bars.count > 1 {
            Chart(Array(bars)) { b in
                BarMark(x: .value("Måned", b.id, unit: .month), y: .value("Kroner", b.sum), width: .ratio(0.62)).foregroundStyle(Color.brand).cornerRadius(5)
                    .accessibilityLabel(Fmt.month(b.id)).accessibilityValue(Fmt.kr(Int(b.sum * 100), exact: false))
            }
            .chartXAxis { AxisMarks(values: .stride(by: .month, count: bars.count > 7 ? 2 : 1)) { v in AxisValueLabel { if let d = v.as(Date.self) { Text(Fmt.months[Fmt.calendar.component(.month, from: d) - 1].prefix(3)) } } } }
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in AxisGridLine().foregroundStyle(Color.line); AxisValueLabel() } }
            .frame(height: 150).card()
        }
    }
}

struct GroupDetail: View {
    @EnvironmentObject var store: Store
    var name: String
    var project: UUID?
    @State private var preset: RangePreset
    @State private var from: Date
    @State private var to: Date

    init(name: String, period: Period?, project: UUID?) {
        self.name = name; self.project = project
        let r = RangePreset.matching(period)
        _preset = State(initialValue: r.preset); _from = State(initialValue: r.from); _to = State(initialValue: r.to)
    }

    var body: some View {
        let g = store.data.groupStats(in: preset.period(from, to), project: project).first { $0.id == name }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                RangePicker(preset: $preset, from: $from, to: $to)
                if let g {
                    HStack(alignment: .top) {
                        stat("Brukt", Fmt.kr(g.total)); Spacer(minLength: 16)
                        stat("Kjøpt", Analytics.quantityText(g.quantities))
                    }.card()
                    MonthBars(purchases: g.purchases)
                    Heading("Fordelt på vare")
                    RowCard(items: g.products) { p in
                        NavigationLink(value: Route.product(p.id)) {
                            ListRow(title: p.product.name, subtitle: Analytics.quantityText(p.quantities) + (p.stores > 1 ? " fra \(p.stores) butikker" : " fra \(p.purchases[0].store)"), value: Fmt.kr(p.total), chevron: true) { EmojiBadge(emoji: g.group.emoji) }
                        }.buttonStyle(.plain)
                    }
                } else { Empty(symbol: "shippingbox", title: "Ingen kjøp i perioden", text: "Velg en annen periode.") }
            }.padding(20)
        }.screen().navigationTitle(name).navigationBarTitleDisplayMode(.large)
    }
    private func stat(_ t: String, _ v: String) -> some View { VStack(alignment: .leading, spacing: 3) { Text(t).font(.subheadline).foregroundStyle(Color.soft); Text(v).figure(24) }.accessibilityElement(children: .combine) }
}

struct ProductDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var id: UUID
    @State private var editing = false
    @State private var merging = false
    @State private var finding = false

    var body: some View {
        ScrollView {
            if let s = store.data.stat(for: id) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        EmojiBadge(emoji: Catalog.info(s.product.group).emoji, size: 54)
                        VStack(alignment: .leading, spacing: 2) { Text(s.product.name).font(.title2.weight(.bold)); Text(s.product.group).font(.subheadline).foregroundStyle(Color.soft) }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .top) { stat("Brukt totalt", Fmt.kr(s.total)); Spacer(minLength: 16); stat("Kjøpt", Analytics.quantityText(s.quantities)) }
                        if s.withoutPrice > 0 { Text(s.withoutPrice == 1 ? "Ett kjøp er uten pris." : "\(s.withoutPrice) kjøp er uten pris.").font(.footnote).foregroundStyle(Color.soft) }
                    }.card()
                    prices(s)
                    Button { store.update { $0.shopping.append(ShoppingItem(name: s.product.name, productID: id)) }; store.say("Lagt på handlelisten"); Haptic.success() } label: { Label("Legg på handlelisten", systemImage: "checklist") }.buttonStyle(PrimaryButton(quiet: true))
                    Heading(s.purchases.count == 1 ? "1 kjøp" : "\(s.purchases.count) kjøp")
                    RowCard(items: s.purchases) { p in
                        NavigationLink(value: Route.receipt(p.receiptID)) {
                            ListRow(title: p.store, subtitle: Fmt.date(p.date), value: p.line.hasPrice ? Fmt.kr(p.line.total) : "Ukjent pris", valueNote: Fmt.qty(p.line.quantity, p.line.unit), chevron: true) { Badge(symbol: "doc.text.image", color: .tint(2)) }
                        }.buttonStyle(.plain)
                    }
                    names(s.product)
                    if let l = s.product.link, let u = URL(string: l) { Link(destination: u) { Label("Se varen på nettsiden", systemImage: "safari") }.buttonStyle(PrimaryButton(quiet: true)) }
                    else { Button { finding = true } label: { Label("Finn varen hos \(s.purchases.first?.store ?? "butikken")", systemImage: "magnifyingglass") }.buttonStyle(PrimaryButton(quiet: true)) }
                }.padding(20)
            }
        }
        .screen().navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .primaryAction) { Menu {
            Button { editing = true } label: { Label("Endre navn og gruppe", systemImage: "pencil") }
            Button { finding = true } label: { Label("Finn varen hos butikken", systemImage: "magnifyingglass") }
            Button { merging = true } label: { Label("Slå sammen med en annen vare", systemImage: "arrow.triangle.merge") }
        } label: { Label("Mer", systemImage: "ellipsis.circle") } } }
        .sheet(isPresented: $editing) { if let p = store.data.product(id) { ProductEditor(product: p).environmentObject(store) } }
        .sheet(isPresented: $finding) { if let p = store.data.product(id) { FindProduct(product: p).environmentObject(store) } }
        .sheet(isPresented: $merging) { if let p = store.data.product(id) { MergePicker(product: p) { dismiss() }.environmentObject(store) } }
    }

    private func stat(_ t: String, _ v: String) -> some View { VStack(alignment: .leading, spacing: 3) { Text(t).font(.subheadline).foregroundStyle(Color.soft); Text(v).figure(24) }.accessibilityElement(children: .combine) }

    @ViewBuilder private func prices(_ s: ProductStat) -> some View {
        let shops = Analytics.storePrices(s.purchases)
        let unit = s.quantities.first?.unit ?? "stk"
        let points = s.purchases.filter { $0.line.hasPrice && $0.line.unit == unit }.reversed().map { $0 }
        if points.count > 1 {
            Heading("Pris per \(unit)")
            Chart(points) { p in
                LineMark(x: .value("Dato", p.date), y: .value("Pris", Double(p.line.unitPrice) / 100)).foregroundStyle(Color.brand.opacity(0.55)).interpolationMethod(.monotone)
                PointMark(x: .value("Dato", p.date), y: .value("Pris", Double(p.line.unitPrice) / 100)).foregroundStyle(Color.brand).symbolSize(55)
                    .accessibilityLabel("\(p.store), \(Fmt.date(p.date))").accessibilityValue(Fmt.kr(p.line.unitPrice))
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) { _ in AxisGridLine().foregroundStyle(Color.line); AxisValueLabel() } }
            .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { v in AxisValueLabel { if let d = v.as(Date.self) { Text(Fmt.dayMonth(d)) } } } }
            .frame(height: 150).card()
        }
        if shops.count > 1 {
            Heading("Billigst hos \(shops[0].store)")
            RowCard(items: shops) { p in
                ListRow(title: p.store, subtitle: "Sist \(Fmt.date(p.date))", value: Fmt.kr(p.price), valueNote: p.id == shops[0].id ? nil : "+" + Fmt.kr(p.price - shops[0].price)) { Badge(symbol: p.id == shops[0].id ? "star.fill" : "storefront.fill", color: p.id == shops[0].id ? .good : .tint(11)) }
            }
        }
    }

    @ViewBuilder private func names(_ p: Product) -> some View {
        if p.aliases.count > 1 {
            Heading("Navn på kvitteringene")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(p.aliases, id: \.self) { a in
                    HStack { Text(a.capitalizedFirst); Spacer(); Button("Skill ut") { store.update { $0.splitProduct(id, alias: a) }; store.say("Skilt ut som egen vare") }.font(.subheadline.weight(.semibold)).frame(minHeight: 44) }
                    if a != p.aliases.last { Divider().overlay(Color.line) }
                }
            }.card(12)
            Text("Appen ser på disse som samme vare. Skill ut det som ikke hører hjemme.").font(.footnote).foregroundStyle(Color.soft)
        }
    }
}

struct ProductEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var product: Product
    @State private var query = ""
    var body: some View {
        NavigationStack {
            List {
                Section { ReceiptPeek(product: product.id, height: 170).listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                Section("Navn") { TextField("Navn", text: $product.name) }
                Section("Gruppe") {
                    let own = store.data.customGroups.filter { query.isEmpty || $0.lowercased().contains(query.lowercased()) }
                    let q = query.trimmingCharacters(in: .whitespaces)
                    let known = Catalog.groups.filter { query.isEmpty || $0.name.lowercased().contains(query.lowercased()) }
                    if !q.isEmpty && !known.contains(where: { $0.name.lowercased() == q.lowercased() }) && !own.contains(where: { $0.lowercased() == q.lowercased() }) {
                        Button { store.update { $0.customGroups.append(q.capitalizedFirst) }; product.group = q.capitalizedFirst; query = "" } label: { Label("Lag gruppen «\(q.capitalizedFirst)»", systemImage: "plus") }
                    }
                    ForEach(own, id: \.self) { g in pick(g, "📦") }
                    ForEach(known) { g in pick(g.name, g.emoji) }
                }
            }.searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Finn eller lag gruppe").navigationTitle("Endre vare").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Lagre") {
                        var more = 0; store.update { more = $0.teach(product) }; if more > 0 { store.say(more == 1 ? "Én lignende vare er også flyttet" : "\(more) lignende varer er også flyttet") }; dismiss()
                    }.disabled(product.name.trimmingCharacters(in: .whitespaces).isEmpty) }
                }
        }
    }
    private func pick(_ g: String, _ e: String) -> some View {
        Button { product.group = g } label: { HStack { Text(e); Text(g).foregroundStyle(Color.ink); Spacer(); if product.group == g { Image(systemName: "checkmark").foregroundStyle(Color.brand) } } }
    }
}

struct MergePicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var product: Product
    var done: () -> Void
    @State private var query = ""
    var body: some View {
        NavigationStack {
            let list = store.data.products.filter { $0.id != product.id && (query.isEmpty ? $0.group == product.group : ($0.name + " " + $0.group).lowercased().contains(query.lowercased())) }.sorted { $0.name < $1.name }
            List(list) { p in
                Button {
                    store.update { $0.mergeProducts(product.id, into: p.id); if let i = $0.products.firstIndex(where: { $0.id == p.id }) { $0.products[i].edited = true } }
                    store.say("Slått sammen til \(p.name)"); dismiss(); done()
                } label: { HStack { Text(Catalog.info(p.group).emoji); VStack(alignment: .leading) { Text(p.name).foregroundStyle(Color.ink); Text(p.group).font(.footnote).foregroundStyle(Color.soft) } } }
            }
            .overlay { if list.isEmpty { Empty(symbol: "magnifyingglass", title: "Ingen varer", text: "Søk etter varen du vil slå sammen med.") } }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Søk i alle varer")
            .navigationTitle("Samme som …").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } } }
        }
    }
}

/// Ett forslag om gangen: samme vare eller ikke?
struct MergeView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                if let (a, b) = store.data.mergeSuggestions(limit: 1).first {
                    Spacer(minLength: 0)
                    Text("Er dette samme vare?").font(.title2.weight(.bold))
                    ScrollView { VStack(spacing: 10) { ReceiptPeek(product: a.id, height: 130); Image(systemName: "equal").font(.title3.weight(.bold)).foregroundStyle(Color.soft).accessibilityHidden(true); ReceiptPeek(product: b.id, height: 130) } }.id(a.id.uuidString + b.id.uuidString)
                    Spacer(minLength: 0)
                    Button("Ja, slå dem sammen") { withAnimation { store.update { $0.mergeProducts(b.id, into: a.id) } }; Haptic.success() }.buttonStyle(PrimaryButton())
                    Button("Nei, de er forskjellige") { withAnimation { store.update { $0.notSame.append(ProductPair(a.id, b.id)) } }; Haptic.tap() }.buttonStyle(PrimaryButton(quiet: true))
                } else { Spacer(); Empty(symbol: "checkmark.circle.fill", title: "Alt er sortert", text: "Du får nye forslag når appen finner varer som ligner.", button: "Ferdig") { dismiss() }; Spacer() }
            }.padding(20).screen().toolbar { ToolbarItem(placement: .cancellationAction) { Button("Lukk") { dismiss() } } }
        }
    }
}

struct PricesView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let changes = store.data.priceChanges()
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let i = store.data.personalInflation() {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Din egen prisvekst").font(.subheadline).foregroundStyle(Color.soft)
                        Text((i.percent >= 0 ? "+" : "−") + Fmt.number(abs(i.percent), decimals: 1) + " %").figure(40).foregroundStyle(i.percent > 0 ? Color.bad : Color.good)
                        Text("Regnet ut fra \(i.count) varer du har kjøpt mer enn én gang, og hvor mye du bruker på dem.").font(.subheadline).foregroundStyle(Color.soft)
                    }.card(18)
                }
                if changes.isEmpty { Empty(symbol: "chart.line.uptrend.xyaxis", title: "Trenger flere kjøp", text: "Når du har kjøpt samme vare to ganger med et par ukers mellomrom, ser du prisendringen her.") } else {
                    list("Har blitt dyrere", changes.filter { $0.percent > 0.5 }.sorted { $0.percent > $1.percent })
                    list("Har blitt billigere", changes.filter { $0.percent < -0.5 }.sorted { $0.percent < $1.percent })
                    list("Samme pris", changes.filter { abs($0.percent) <= 0.5 })
                }
            }.padding(20)
        }.screen().navigationTitle("Prisene dine").navigationBarTitleDisplayMode(.large)
    }
    private func changeRow(_ x: AppData.PriceChange) -> some View {
        let sign: String = x.percent > 0 ? "+" : x.percent < 0 ? "−" : ""
        let color: Color = x.percent > 0.5 ? .bad : x.percent < -0.5 ? .good : .ink
        return ListRow(title: x.product.name, subtitle: "\(Fmt.kr(x.from)) → \(Fmt.kr(x.to))", value: sign + Fmt.number(abs(x.percent), decimals: 0) + " %",
                       valueNote: "siden \(Fmt.dayMonth(x.since))", valueColor: color, chevron: true) { EmojiBadge(emoji: Catalog.info(x.product.group).emoji) }
    }
    @ViewBuilder private func list(_ t: String, _ c: [AppData.PriceChange]) -> some View {
        if !c.isEmpty {
            Heading(t)
            RowCard(items: c) { x in
                NavigationLink(value: Route.product(x.id)) { changeRow(x) }.buttonStyle(.plain)
            }
        }
    }
}

struct ShoppingView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    @FocusState private var focused: Bool
    var body: some View {
        let items = store.data.shopping
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                entryField
                let hints = QuickEntry.suggestions(text, data: store.data, limit: 5)
                if !hints.isEmpty { Flow { ForEach(hints) { p in Button { append(p.name, p.id) } label: { Chip(text: p.name) }.buttonStyle(.plain) } } }
                if items.isEmpty { Empty(symbol: "checklist", title: "Handlelisten er tom", text: "Skriv inn en vare. Har du kjøpt den før, ser du hva den kostet og hvor den var billigst.") } else {
                    let sum = expected(items)
                    if sum > 0 { Text("Omtrent \(Fmt.kr(sum, exact: false)) ut fra det du har betalt før").font(.subheadline).foregroundStyle(Color.soft) }
                    RowCard(items: items.filter { !$0.done } + items.filter { $0.done }) { i in row(i) }
                    if items.contains(where: \.done) { Button("Fjern det som er krysset av", action: clearDone).frame(maxWidth: .infinity, minHeight: 44).font(.subheadline.weight(.semibold)) }
                }
            }.padding(20)
        }.hideKeyboardOnScroll().screen().navigationTitle("Handleliste").navigationBarTitleDisplayMode(.large)
    }

    private var entryField: some View {
        HStack(spacing: 10) {
            TextField("Legg til vare", text: $text).focused($focused).submitLabel(.done).onSubmit(add).padding(.horizontal, 14).frame(minHeight: 48).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
            Button(action: add) { Image(systemName: "plus").font(.headline).foregroundStyle(Color.onBrand).frame(width: 48, height: 48).background(Color.brand, in: RoundedRectangle(cornerRadius: 14)) }.accessibilityLabel("Legg til")
        }
    }

    private func expected(_ items: [ShoppingItem]) -> Ore {
        var sum: Ore = 0
        for i in items where !i.done { if let p = price(i) { sum += Int((Double(p.price) * i.quantity).rounded()) } }
        return sum
    }

    private func clearDone() { withAnimation { store.update { d in d.shopping.removeAll { $0.done } } } }

    private func price(_ i: ShoppingItem) -> StorePrice? { i.productID.flatMap { store.data.cheapest($0) } }

    private func row(_ i: ShoppingItem) -> some View {
        let p = price(i)
        return HStack(spacing: 10) {
            Button { withAnimation { set(i.id) { $0.done.toggle() } }; Haptic.tap() } label: {
                ListRow(title: i.name, subtitle: p.map { "Billigst sist hos \($0.store), \(Fmt.kr($0.price))" }) { Image(systemName: i.done ? "checkmark.circle.fill" : "circle").font(.system(size: 26)).foregroundStyle(i.done ? Color.brand : Color.soft).frame(width: 40) }.opacity(i.done ? 0.5 : 1)
            }.buttonStyle(.plain).accessibilityAddTraits(i.done ? .isSelected : [])
            Menu {
                Stepper("Antall", value: Binding(get: { i.quantity }, set: { v in set(i.id) { $0.quantity = max(1, v) } }))
                ForEach([1.0, 2, 3, 4, 5, 6, 10], id: \.self) { n in Button(Fmt.number(n)) { set(i.id) { $0.quantity = n } } }
                Button("Fjern", role: .destructive) { withAnimation { store.update { $0.shopping.removeAll { $0.id == i.id } } } }
            } label: { Text(Fmt.number(i.quantity)).font(.headline).monospacedDigit().frame(minWidth: 44, minHeight: 44).background(Color.raised, in: RoundedRectangle(cornerRadius: 12)) }.accessibilityLabel("Antall \(Fmt.number(i.quantity))")
        }
    }

    private func set(_ id: UUID, _ f: (inout ShoppingItem) -> Void) { store.update { d in if let i = d.shopping.firstIndex(where: { $0.id == id }) { f(&d.shopping[i]) } } }
    private func append(_ n: String, _ p: UUID?, _ q: Double = 1) { withAnimation { store.update { $0.shopping.append(ShoppingItem(name: n, quantity: q, productID: p)) } }; text = "" }
    private func add() {
        let parsed = QuickEntry.parse(text, data: store.data).lines
        if parsed.isEmpty { let t = text.trimmingCharacters(in: .whitespaces); if !t.isEmpty { append(t.capitalizedFirst, nil) } }
        for l in parsed { append(store.data.product(l.productID)?.name ?? l.name, l.productID, l.quantity) }
        focused = true
    }
}
