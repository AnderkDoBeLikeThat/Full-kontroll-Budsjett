import SwiftUI
import Charts

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var adding: EntryDraft?
    @State private var merging = false
    @State private var unknown: Product?
    @State private var finding: Product?

    var body: some View {
        let s = store.data.summary(now: Date())
        NavigationStack(path: store.path(.home)) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    hero(s)
                    actions
                    DinnerCard()
                    ask
                    recent
                    upcoming
                    budgets(s)
                    insights
                }.padding(20)
            }
            .screen().navigationTitle("Hjem").toolbarTitleDisplayMode(.inlineLarge).routes()
            .toolbar { ToolbarItem(placement: .primaryAction) { NavigationLink(value: Route.settings) { Label("Innstillinger", systemImage: "gearshape.fill") } } }
            .sheet(item: $adding) { EntryEditor(draft: $0).environmentObject(store) }
            .sheet(isPresented: $merging) { MergeView().environmentObject(store) }
            .sheet(item: $unknown) { UnknownItem(product: $0).environmentObject(store) }
            .sheet(item: $finding) { FindProduct(product: $0).environmentObject(store) }
            .onAppear {
                if let r = Demo.route { go(r); Demo.route = nil }
                if let (s, p) = Demo.sheet { Demo.sheet = nil; if s == "finn" { finding = p } else { unknown = p } }
            }
        }
    }

    private func go(_ r: Route) { store.paths[.home, default: NavigationPath()].append(r) }

    private var ask: some View {
        Button { store.askOpen = true } label: {
            HStack(spacing: 10) { Image(systemName: "sparkle.magnifyingglass").foregroundStyle(Color.brand); Text("Spør: hvor mye brukte jeg på …").foregroundStyle(Color.soft).lineLimit(1); Spacer() }
                .padding(.horizontal, 16).frame(minHeight: 50).background(Color.card, in: Capsule())
        }.buttonStyle(.plain).accessibilityLabel("Spør om pengene dine")
    }

    private func hero(_ s: MonthSummary) -> some View {
        NavigationLink(value: Route.economy) {
            VStack(alignment: .leading, spacing: 14) {
                if let day = s.perDay, let free = s.free { heroFree(s, day: day, free: free) } else { heroSpent(s) }
            }
            .padding(20).padding(.bottom, 10).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.white)
            .background(TornEdge().fill(LinearGradient(colors: [Color.brandLight, Color.brandDeep], startPoint: .topLeading, endPoint: .bottomTrailing))).clipShape(UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22, style: .continuous))
        }.buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityHint("Åpner økonomien")
    }

    private func heroSpent(_ s: MonthSummary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Brukt i \(Fmt.month(s.period.start))").font(.subheadline.weight(.medium)).opacity(0.85)
            Text(Fmt.kr(s.spent, exact: false)).figure(50)
            Text("Legg inn inntekt eller budsjett, så ser du hva du trygt kan bruke.").font(.subheadline).opacity(0.85).multilineTextAlignment(.leading)
        }
    }

    @ViewBuilder private func heroFree(_ s: MonthSummary, day: Ore, free: Ore) -> some View {
        let days: String = "\(s.daysLeft) \(s.daysLeft == 1 ? "dag" : "dager")"
        let after: Ore = store.data.billsAfterMonth(s, now: Date())
        let title: String = free >= 0 ? "Trygt å bruke per dag" : "Over det du har denne måneden"
        let detail: String = free >= 0 ? "\(Fmt.kr(free, exact: false)) igjen, \(days) til \(Fmt.dayMonth(s.period.end))" : "\(days) igjen av måneden"
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.weight(.medium)).opacity(0.85)
            Text(Fmt.kr(free >= 0 ? day : -free, exact: false)).figure(50)
            Text(detail).font(.subheadline).opacity(0.85)
            if after > 0 { Label("Sett av \(Fmt.kr(after, exact: false)) til regninger rett etter \(Fmt.dayMonth(s.period.end))", systemImage: "calendar.badge.exclamationmark").font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading).padding(.top, 4) }
        }
        heroBar(s, free: free)
        ViewThatFits(in: .horizontal) {
            HStack { legend(s); Spacer(minLength: 0) }
            VStack(alignment: .leading, spacing: 4) { legend(s) }
        }.font(.footnote.weight(.medium))
    }

    private func heroBar(_ s: MonthSummary, free: Ore) -> some View {
        let income: Ore = s.income + s.upcomingIncome
        let whole: Double = Double(max(1, income > 0 ? income : s.spent + max(0, free)))
        let used: Double = min(1, Double(s.spent) / whole)
        let coming: Double = min(1 - used, Double(s.upcoming) / whole)
        return GeometryReader { g in
            HStack(spacing: 3) {
                Rectangle().fill(Color.white).frame(width: g.size.width * used)
                if coming > 0 { Rectangle().fill(Color.white.opacity(0.5)).frame(width: max(0, g.size.width * coming - 3)) }
                Spacer(minLength: 0)
            }.background(Color.white.opacity(0.2)).clipShape(Capsule())
        }.frame(height: 10).accessibilityHidden(true)
    }

    @ViewBuilder private func legend(_ s: MonthSummary) -> some View {
        Label("Brukt \(Fmt.kr(s.spent, exact: false))", systemImage: "circle.fill").labelStyle(Dot(opacity: 1))
        if s.upcoming > 0 { Label("Kommer \(Fmt.kr(s.upcoming, exact: false))", systemImage: "circle.fill").labelStyle(Dot(opacity: 0.5)) }
    }
    private struct Dot: LabelStyle {
        var opacity: Double
        func makeBody(configuration: Configuration) -> some View { HStack(spacing: 6) { Circle().fill(.white.opacity(opacity)).frame(width: 9, height: 9); configuration.title }.padding(.trailing, 8) }
    }

    private var actions: some View {
        HStack(alignment: .top, spacing: 10) {
            action("Skann", "camera.fill", 0) { store.scan = ScanRequest(source: .camera) }
            action("Uten kvittering", "square.and.pencil", 3) { store.scan = ScanRequest(source: .manual) }
            action("Lønn og inntekt", "banknote.fill", 2) { adding = EntryDraft(isIncome: true) }
            action("Økonomi", "chart.pie.fill", 6) { go(Route.economy) }
        }.dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
    private func action(_ t: String, _ s: String, _ c: Int, _ f: @escaping () -> Void) -> some View {
        Button(action: f) { VStack(spacing: 7) { Badge(symbol: s, color: .tint(c), size: 54, solid: true); Text(t).font(.footnote.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2) }.frame(maxWidth: .infinity) }.buttonStyle(.plain)
    }

    @ViewBuilder private var upcoming: some View {
        let u = store.data.upcoming(days: 14, now: Date()).filter { !$0.isIncome }.prefix(3)
        if !u.isEmpty {
            Heading("Kommer snart", actionTitle: "Faste poster") { go(Route.recurring) }
            RowCard(items: Array(u)) { x in UpcomingRow(item: x) }
        }
    }

    @ViewBuilder private func budgets(_ s: MonthSummary) -> some View {
        let b = store.data.budgetStatus(in: s.period).prefix(4)
        if !b.isEmpty {
            Heading("Budsjett", actionTitle: "Endre") { go(Route.budget) }
            VStack(spacing: 16) { ForEach(Array(b)) { BudgetRow(status: $0) } }.card()
        }
    }

    @ViewBuilder private var insights: some View {
        let tips = Insight.all(store.data)
        if !tips.isEmpty {
            Heading("Verdt å vite")
            RowCard(items: tips) { t in
                Button { if let r = t.route { go(r) } else { merging = true } } label: { ListRow(title: t.title, subtitle: t.text, chevron: true) { Badge(symbol: t.symbol, color: t.color) } }.buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private var recent: some View {
        let r = store.data.receipts.sorted { $0.date == $1.date ? $0.created > $1.created : $0.date > $1.date }.prefix(3)
        if r.isEmpty {
            Empty(symbol: "viewfinder", title: "Klar for den første kvitteringen", text: "Ta bilde av en du har liggende. Du slipper å skrive noe selv.", button: "Ta bilde") { store.scan = ScanRequest(source: .camera) }.card(0)
        } else { Heading("Siste kjøp") { store.tab = .receipts }; ReceiptRows(receipts: Array(r)) }
    }
}

struct UpcomingRow: View {
    @EnvironmentObject var store: Store
    var item: Upcoming
    var body: some View {
        let today = Fmt.calendar.startOfDay(for: Date())
        let days = Fmt.calendar.dateComponents([.day], from: today, to: Fmt.calendar.startOfDay(for: item.date)).day ?? 0
        let when = days < 0 ? "Forfalt \(Fmt.dayMonth(item.date))" : days == 0 ? "I dag" : days == 1 ? "I morgen" : "Om \(days) dager, \(Fmt.dayMonth(item.date))"
        switch item.source {
        case .invoice(let id):
            NavigationLink(value: Route.receipt(id)) { ListRow(title: item.title, subtitle: when, value: Fmt.kr(item.amount), valueColor: days < 0 ? .bad : .ink, chevron: true) { Badge(symbol: "doc.text.fill", color: days < 0 ? .bad : .tint(3)) } }.buttonStyle(.plain)
        case .recurring(let id):
            let c = store.data.category(store.data.recurring.first { $0.id == id }?.categoryID ?? "annet")
            ListRow(title: item.title, subtitle: when, value: Fmt.kr(item.amount)) { Badge(symbol: c.symbol, color: .tint(c.color)) }
        }
    }
}

struct Insight: Identifiable {
    var id: String { title }
    var title: String, text: String, symbol: String, color: Color
    /// nil åpner forslagene om like varer.
    var route: Route?

    static func all(_ d: AppData) -> [Insight] {
        var out: [Insight] = []
        let s = d.summary(now: Date())
        if let f = s.forecast, let free = s.free, f > s.spent + s.upcoming + max(0, free) {
            out.append(Insight(title: "Forbruket ligger an til \(Fmt.kr(f, exact: false))", text: "Det er mer enn du har denne måneden.", symbol: "exclamationmark.triangle.fill", color: .bad, route: .economy))
        }
        if let b = d.budgetStatus(in: s.period).first(where: { $0.fraction > 1 }) {
            out.append(Insight(title: "Budsjettet for \(b.category.name.lowercased()) er brukt opp", text: "\(Fmt.kr(-b.left, exact: false)) over.", symbol: b.category.symbol, color: .warn, route: .budget))
        }
        if let c = d.priceChanges(since: Fmt.calendar.date(byAdding: .month, value: -6, to: Date())).first(where: { $0.percent >= 8 }) {
            out.append(Insight(title: "\(c.product.name) er \(Fmt.number(c.percent, decimals: 0)) % dyrere", text: "Fra \(Fmt.kr(c.from)) til \(Fmt.kr(c.to)) siden \(Fmt.dayMonth(c.since)).", symbol: "chart.line.uptrend.xyaxis", color: .tint(1), route: .product(c.product.id)))
        }
        if let r = d.receipts.filter({ ($0.returnBy ?? .distantPast) >= Date() }).min(by: { $0.returnBy! < $1.returnBy! }), let t = r.returnBy, t.timeIntervalSinceNow < 86400 * 7 {
            out.append(Insight(title: "Kan byttes til \(Fmt.dayMonth(t))", text: "\(r.store), \(Fmt.kr(r.total)).", symbol: "arrow.uturn.left", color: .tint(2), route: .receipt(r.id)))
        }
        let n = d.mergeSuggestions().count
        if n > 0 { out.append(Insight(title: "Er dette samme vare?", text: n == 1 ? "Ett forslag å se på." : "\(n) forslag å se på.", symbol: "arrow.triangle.merge", color: .tint(6), route: nil)) }
        return Array(out.prefix(3))
    }
}

// MARK: - Inntekter og utgifter uten kvittering

struct EntryDraft: Identifiable { let id = UUID(); var isIncome = false; var entry: Entry? }

struct EntryRow: View {
    @EnvironmentObject var store: Store
    var entry: Entry
    var body: some View {
        let c = store.data.category(entry.categoryID)
        ListRow(title: entry.title, subtitle: entry.recurringID == nil ? c.name : "\(c.name), fast", value: (entry.isIncome ? "+" : "") + Fmt.kr(entry.amount), valueNote: Fmt.dayMonth(entry.date), valueColor: entry.isIncome ? .good : .ink) { Badge(symbol: c.symbol, color: .tint(c.color)) }
    }
}

struct EntryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var entry: Entry
    @State private var amount: Ore?
    @State private var repeats: Interval?
    private let isNew: Bool
    init(draft: EntryDraft) {
        isNew = draft.entry == nil
        let e = draft.entry ?? Entry(title: "", amount: 0, isIncome: draft.isIncome, categoryID: draft.isIncome ? "lonn" : "annet", date: Date())
        _entry = State(initialValue: e); _amount = State(initialValue: e.amount > 0 ? e.amount : nil)
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if isNew { Picker("Type", selection: $entry.isIncome) { Text("Utgift").tag(false); Text("Inntekt").tag(true) }.pickerStyle(.segmented).onChange(of: entry.isIncome) { _, i in entry.categoryID = i ? "lonn" : "annet" } }
                    if isNew && entry.isIncome {
                        Button { dismiss(); Task { try? await Task.sleep(for: .milliseconds(450)); store.scan = ScanRequest(source: .payslip) } } label: { Label("Les inn en lønnsslipp", systemImage: "doc.viewfinder") }.buttonStyle(PrimaryButton(quiet: true))
                    }
                    AmountField(title: "Beløp", ore: $amount, big: true).card(20)
                    VStack(spacing: 0) {
                        FieldRow(label: "Navn") { TextField(store.data.category(entry.categoryID).name, text: $entry.title).multilineTextAlignment(.trailing).font(.body.weight(.semibold)) }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Dato") { DatePicker("Dato", selection: $entry.date, displayedComponents: .date).labelsHidden() }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Kategori") { Picker("Kategori", selection: $entry.categoryID) { ForEach(store.data.categories.filter { $0.isIncome == entry.isIncome }) { Text($0.name).tag($0.id) } }.labelsHidden() }
                        if !entry.isIncome {
                            Divider().overlay(Color.line)
                            FieldRow(label: "Prosjekt") { Picker("Prosjekt", selection: $entry.projectID) { Text("Ingen").tag(UUID?.none); ForEach(store.activeProjects) { Text($0.label).tag(UUID?.some($0.id)) } }.labelsHidden() }
                        }
                        if isNew {
                            Divider().overlay(Color.line)
                            FieldRow(label: "Gjentas") { Picker("Gjentas", selection: $repeats) { Text("Aldri").tag(Interval?.none); ForEach(Interval.allCases) { Text($0.title).tag(Interval?.some($0)) } }.labelsHidden() }
                        }
                    }.padding(.horizontal, 16).padding(.vertical, 4).surface()
                    if !isNew { Button("Slett", role: .destructive) { store.update { $0.entries.removeAll { $0.id == entry.id } }; dismiss() }.frame(minHeight: 44).foregroundStyle(Color.bad) }
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle(isNew ? "Legg til" : "Endre").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Lagre", action: save).disabled((amount ?? 0) <= 0) }
                }
        }
    }
    private func save() {
        entry.amount = amount ?? 0
        if entry.title.trimmingCharacters(in: .whitespaces).isEmpty { entry.title = store.data.category(entry.categoryID).name }
        store.update { d in
            if let i = d.entries.firstIndex(where: { $0.id == entry.id }) { d.entries[i] = entry }
            else if let r = repeats { d.recurring.append(Recurring(title: entry.title, amount: entry.amount, isIncome: entry.isIncome, categoryID: entry.categoryID, interval: r, start: entry.date)) }
            else { var e = entry; e.by = d.settings.myName; d.entries.append(e) }
        }
        store.tick(); Haptic.success(); dismiss()
    }
}
