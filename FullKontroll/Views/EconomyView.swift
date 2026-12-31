import SwiftUI
import Charts

struct EconomyView: View {
    @EnvironmentObject var store: Store
    @State private var offset = 0
    @State private var adding: EntryDraft?
    @State private var slip: PayslipDraft?

    var body: some View {
        let now = Date()
        let p = Period.month(containing: now, startDay: store.data.settings.monthStart).shifted(months: offset)
        let cats = store.data.spentByCategory(in: p).filter { $0.value > 0 }.map { Slice(category: store.data.category($0.key), sum: $0.value) }.sorted { $0.sum > $1.sum }
        let spent = cats.reduce(0) { $0 + $1.sum }
        let entries = store.data.entries.filter { p.contains($0.date) }.sorted { $0.date > $1.date }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    arrow("chevron.left", "Forrige måned") { offset -= 1 }
                    Text(store.data.settings.monthStart == 1 ? Fmt.month(p.start).capitalizedFirst : p.title).font(.headline).frame(maxWidth: .infinity)
                    arrow("chevron.right", "Neste måned") { offset += 1 }.disabled(offset >= 0).opacity(offset >= 0 ? 0.3 : 1)
                }
                VStack(spacing: 16) {
                    if cats.isEmpty { Text("Ingenting er brukt i denne måneden.").foregroundStyle(Color.soft).frame(maxWidth: .infinity, minHeight: 90) } else {
                        Chart(cats) { SectorMark(angle: .value("Sum", $0.sum), innerRadius: .ratio(0.68), angularInset: 1.5).cornerRadius(4).foregroundStyle(Color.tint($0.category.color)).accessibilityLabel($0.category.name).accessibilityValue(Fmt.kr($0.sum, exact: false)) }
                            .frame(height: 210).overlay { VStack(spacing: 2) { Text("Brukt").font(.subheadline).foregroundStyle(Color.soft); Text(Fmt.kr(spent, exact: false)).figure(25) }.frame(maxWidth: 130) }
                    }
                    let inn = store.data.income(in: p)
                    HStack { side("Inn", inn, .good); Spacer(); side("Ut", spent, .ink); Spacer(); side(inn >= spent ? "Til overs" : "Underskudd", abs(inn - spent), inn >= spent ? .good : .bad) }
                }.card(18)
                if !cats.isEmpty {
                    VStack(spacing: 14) { ForEach(cats) { s in
                        VStack(spacing: 7) {
                            HStack(spacing: 10) { Image(systemName: s.category.symbol).foregroundStyle(Color.tint(s.category.color)).frame(width: 24); Text(s.category.name); Spacer(); Text(Fmt.kr(s.sum, exact: false)).fontWeight(.semibold).monospacedDigit() }
                            Meter(value: Double(s.sum) / Double(max(1, cats[0].sum)), color: .tint(s.category.color), height: 6)
                        }.accessibilityElement(children: .combine)
                    } }.card()
                }
                VStack(spacing: 0) {
                    link(.payslips, "Lønn", payText, "banknote.fill", 10); div
                    link(.budget, "Budsjett", "Sett et tak per kategori", "gauge.with.needle.fill", 0); div
                    link(.recurring, "Faste poster", recurringText, "repeat", 6); div
                    link(.goals, "Sparemål", store.data.goals.isEmpty ? "Spar til noe du ønsker deg" : "\(store.data.goals.count) mål", "star.fill", 3); div
                    link(.months, "Måned for måned", "Se utviklingen over tid", "chart.bar.xaxis", 2)
                }.padding(.horizontal, 14).surface()
                Heading("Inntekter og utgifter", actionTitle: "Legg til") { adding = EntryDraft() }
                if entries.isEmpty { Text("Kvitteringer og fakturaer ligger under Kvitteringer.").font(.subheadline).foregroundStyle(Color.soft) } else {
                    RowCard(items: entries) { e in Button { if e.payslip != nil { slip = PayslipDraft(entry: e) } else { adding = EntryDraft(entry: e) } } label: { EntryRow(entry: e) }.buttonStyle(.plain) }
                }
            }.padding(20)
        }.screen().navigationTitle("Økonomi").navigationBarTitleDisplayMode(.large).sheet(item: $adding) { EntryEditor(draft: $0).environmentObject(store) }
            .sheet(item: $slip) { d in NavigationStack { PayslipForm(draft: d) { slip = nil }.toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { slip = nil } } } }.environmentObject(store) }
    }

    private struct Slice: Identifiable { var category: BudgetCategory; var sum: Ore; var id: String { category.id } }
    private var div: some View { Divider().overlay(Color.line).padding(.leading, 52) }
    private var payText: String { store.data.payslips.first.map { "Sist \(Fmt.kr($0.amount, exact: false)), \(Fmt.dayMonth($0.date))" } ?? "Les inn lønnsslipper" }
    private var recurringText: String {
        let m = store.data.recurring.filter { $0.active && !$0.isIncome }.reduce(0) { $0 + $1.monthly }
        return m > 0 ? "\(Fmt.kr(m, exact: false)) i måneden" : "Husleie, strøm og abonnementer"
    }
    private func link(_ r: Route, _ t: String, _ d: String, _ s: String, _ c: Int) -> some View { NavigationLink(value: r) { ListRow(title: t, subtitle: d, chevron: true) { Badge(symbol: s, color: .tint(c)) } }.buttonStyle(.plain).padding(.vertical, 8) }
    private func arrow(_ s: String, _ l: String, _ f: @escaping () -> Void) -> some View { Button { withAnimation(.snappy) { f() } } label: { Image(systemName: s).font(.headline).frame(width: 44, height: 44).background(Color.card, in: Circle()) }.accessibilityLabel(l) }
    private func side(_ t: String, _ v: Ore, _ c: Color) -> some View { VStack(alignment: .leading, spacing: 2) { Text(t).font(.footnote).foregroundStyle(Color.soft); Text(Fmt.kr(v, exact: false)).figure(18).foregroundStyle(c) }.accessibilityElement(children: .combine) }
}

struct BudgetRow: View {
    var status: BudgetStatus
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Image(systemName: status.category.symbol).foregroundStyle(Color.tint(status.category.color)).frame(width: 24)
                Text(status.category.name).font(.body.weight(.medium)).lineLimit(1); Spacer()
                Text(status.left >= 0 ? "\(Fmt.kr(status.left, exact: false)) igjen" : "\(Fmt.kr(-status.left, exact: false)) over").font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(status.left >= 0 ? Color.ink : Color.bad)
            }
            Meter(value: status.fraction, color: .tint(status.category.color))
        }.accessibilityElement(children: .combine)
    }
}

struct BudgetView: View {
    @EnvironmentObject var store: Store
    @State private var newCategory = false
    var body: some View {
        let p = Period.month(containing: Date(), startDay: store.data.settings.monthStart)
        // Snittet av de tre siste hele månedene er et godt utgangspunkt.
        let past = (1...3).map { store.data.spentByCategory(in: p.shifted(months: -$0)) }
        let used = max(1, past.filter { !$0.isEmpty }.count)
        let now = store.data.spentByCategory(in: p)
        let sum = store.data.budgets.values.reduce(0, +)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) { Text("Budsjett per måned").font(.subheadline).foregroundStyle(Color.soft); Text(Fmt.kr(sum, exact: false)).figure(34) }.card(18)
                if past.contains(where: { !$0.isEmpty }) {
                    Button { store.update { d in for c in d.categories where !c.isIncome { let a = past.reduce(0) { $0 + ($1[c.id] ?? 0) } / used; if a > 5_000 { d.budgets[c.id] = (a + 9_999) / 10_000 * 10_000 } } }; Haptic.success() } label: { Label("Foreslå ut fra det jeg pleier å bruke", systemImage: "wand.and.stars") }.buttonStyle(PrimaryButton(quiet: true))
                }
                VStack(spacing: 0) {
                    let cats = store.data.categories.filter { !$0.isIncome }
                    ForEach(cats) { c in
                        HStack(spacing: 12) {
                            Badge(symbol: c.symbol, color: .tint(c.color), size: 38)
                            VStack(alignment: .leading, spacing: 1) { Text(c.name).font(.body.weight(.medium)); if let s = now[c.id], s > 0 { Text("Brukt \(Fmt.kr(s, exact: false))").font(.footnote).foregroundStyle(Color.soft) } }
                            Spacer(minLength: 6)
                            AmountField(title: "Budsjett for \(c.name)", ore: Binding(get: { store.data.budgets[c.id] }, set: { v in store.update { $0.budgets[c.id] = (v ?? 0) > 0 ? v : nil } })).frame(width: 112).padding(.horizontal, 10).frame(minHeight: 42).background(Color.raised, in: RoundedRectangle(cornerRadius: 11))
                        }.padding(.vertical, 8)
                        if c.id != cats.last?.id { Divider().overlay(Color.line).padding(.leading, 50) }
                    }
                }.card(14)
                Button { newCategory = true } label: { Label("Ny kategori", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true))
            }.padding(20)
        }.hideKeyboardOnScroll().screen().navigationTitle("Budsjett").navigationBarTitleDisplayMode(.large).sheet(isPresented: $newCategory) { CategoryEditor().environmentObject(store) }
    }
}

struct CategoryEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var c = BudgetCategory(id: UUID().uuidString, name: "", symbol: "tag.fill", color: 5)
    private let symbols = ["tag.fill", "cart.fill", "gamecontroller.fill", "music.note", "scissors", "bus.fill", "bicycle", "graduationcap.fill", "stethoscope", "cup.and.saucer.fill", "camera.fill", "phone.fill", "wifi", "drop.fill", "flame.fill", "tree.fill", "sailboat.fill", "banknote.fill", "gift.fill", "heart.fill"]
    var body: some View {
        NavigationStack {
            ScrollView { VStack(spacing: 16) { TextField("Navn", text: $c.name).font(.title3.weight(.semibold)).card(); Toggle("Dette er en inntekt", isOn: $c.isIncome).card(); SymbolColorPicker(symbol: $c.symbol, color: $c.color, symbols: symbols).card() }.padding(20) }
                .screen().navigationTitle("Ny kategori").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Opprett") { store.update { $0.categories.append(c) }; dismiss() }.disabled(c.name.trimmingCharacters(in: .whitespaces).isEmpty) } }
        }
    }
}

struct RecurringView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Recurring?
    var body: some View {
        let out = store.data.recurring.filter { !$0.isIncome }.sorted { $0.monthly > $1.monthly }, inn = store.data.recurring.filter(\.isIncome)
        let m = out.filter(\.active).reduce(0) { $0 + $1.monthly }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if store.data.recurring.isEmpty { Empty(symbol: "repeat", title: "Ingen faste poster ennå", text: "Legg inn lønn, husleie, strøm og abonnementer. Appen fører dem selv når de forfaller.") } else {
                    VStack(alignment: .leading, spacing: 3) { Text("Faste utgifter i måneden").font(.subheadline).foregroundStyle(Color.soft); Text(Fmt.kr(m, exact: false)).figure(34); Text("\(Fmt.kr(m * 12, exact: false)) i året").font(.subheadline).foregroundStyle(Color.soft) }.card(18)
                }
                if !inn.isEmpty { Heading("Inntekter"); list(inn) }
                let subs = out.filter { $0.categoryID == "abonnement" }, rest = out.filter { $0.categoryID != "abonnement" }
                if !rest.isEmpty { Heading("Utgifter"); list(rest) }
                if !subs.isEmpty { Heading("Abonnementer"); list(subs) }
                Button { editing = Recurring(title: "", amount: 0, categoryID: "abonnement", start: Date()) } label: { Label("Legg til fast post", systemImage: "plus") }.buttonStyle(PrimaryButton())
            }.padding(20)
        }.screen().navigationTitle("Faste poster").navigationBarTitleDisplayMode(.large).sheet(item: $editing) { RecurringEditor(item: $0).environmentObject(store) }
    }
    private func list(_ l: [Recurring]) -> some View {
        RowCard(items: l) { r in
            let c = store.data.category(r.categoryID)
            Button { editing = r } label: { ListRow(title: r.title, subtitle: r.active ? "\(r.interval.title), neste \(Fmt.dayMonth(r.next(Fmt.calendar)))" : "Satt på pause", value: Fmt.kr(r.amount), valueNote: r.interval == .month ? nil : "\(Fmt.kr(r.monthly, exact: false)) i mnd", chevron: true) { Badge(symbol: c.symbol, color: .tint(c.color)) }.opacity(r.active ? 1 : 0.55) }.buttonStyle(.plain)
        }
    }
}

struct RecurringEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var item: Recurring
    @State private var amount: Ore?
    @State private var next = Date()
    private var isNew: Bool { !store.data.recurring.contains { $0.id == item.id } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Picker("Type", selection: $item.isIncome) { Text("Utgift").tag(false); Text("Inntekt").tag(true) }.pickerStyle(.segmented).onChange(of: item.isIncome) { _, i in item.categoryID = i ? "lonn" : "abonnement" }
                    AmountField(title: "Beløp", ore: $amount, big: true).card(20)
                    VStack(spacing: 0) {
                        FieldRow(label: "Navn") { TextField("For eksempel Netflix", text: $item.title).multilineTextAlignment(.trailing).font(.body.weight(.semibold)) }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Hvor ofte") { Picker("Hvor ofte", selection: $item.interval) { ForEach(Interval.allCases) { Text($0.title).tag($0) } }.labelsHidden() }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Neste gang") { DatePicker("Neste gang", selection: $next, displayedComponents: .date).labelsHidden() }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Kategori") { Picker("Kategori", selection: $item.categoryID) { ForEach(store.data.categories.filter { $0.isIncome == item.isIncome }) { Text($0.name).tag($0.id) } }.labelsHidden() }
                        if !item.isIncome { Divider().overlay(Color.line); Toggle("Varsle dagen før", isOn: $item.remind).frame(minHeight: 46).foregroundStyle(Color.soft) }
                        if !isNew { Divider().overlay(Color.line); Toggle("Aktiv", isOn: $item.active).frame(minHeight: 46).foregroundStyle(Color.soft) }
                    }.padding(.horizontal, 16).padding(.vertical, 4).surface()
                    if !isNew { Button("Slett", role: .destructive) { store.update { $0.recurring.removeAll { $0.id == item.id } }; dismiss() }.frame(minHeight: 44).foregroundStyle(Color.bad); Text("Det som allerede er ført, blir stående.").font(.footnote).foregroundStyle(Color.soft) }
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle(isNew ? "Ny fast post" : "Endre").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Lagre", action: save).disabled((amount ?? 0) <= 0 || item.title.trimmingCharacters(in: .whitespaces).isEmpty) } }
        }.onAppear { amount = item.amount > 0 ? item.amount : nil; next = item.next(Fmt.calendar) }
    }
    private func save() {
        let c = Fmt.calendar
        item.amount = amount ?? 0
        let old = store.data.recurring.first { $0.id == item.id }
        // Bare en endret dato eller hyppighet starter tellingen på nytt, så 31. forblir den 31.
        if old == nil || old!.interval != item.interval || !c.isDate(old!.next(c), inSameDayAs: next) { item.start = c.date(bySettingHour: 12, minute: 0, second: 0, of: next) ?? next; item.posted = 0 }
        // En post som var på pause, skal ikke etterføres.
        if old?.active == false && item.active { while item.next(c) < c.startOfDay(for: Date()) { item.posted += 1 } }
        store.update { d in if let i = d.recurring.firstIndex(where: { $0.id == item.id }) { d.recurring[i] = item } else { d.recurring.append(item) } }
        if item.remind && !store.data.settings.reminders { Task { if await Reminders.ask() { store.update { $0.settings.reminders = true } } } }
        store.tick(); Haptic.success(); dismiss()
    }
}

struct GoalsView: View {
    @EnvironmentObject var store: Store
    @State private var editing: Goal?
    @State private var paying: Goal?
    @State private var amount: Ore?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if store.data.goals.isEmpty { Empty(symbol: "star.fill", title: "Hva sparer du til?", text: "Lag et mål og se hvor mye du må legge av i måneden for å rekke det.") }
                ForEach(store.data.goals) { g in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Badge(symbol: g.symbol, color: .tint(g.color), size: 46)
                            VStack(alignment: .leading, spacing: 2) { Text(g.name).font(.headline); Text("\(Fmt.kr(g.saved, exact: false)) av \(Fmt.kr(g.target, exact: false))").font(.subheadline).foregroundStyle(Color.soft).monospacedDigit() }
                            Spacer()
                            Button { editing = g } label: { Image(systemName: "pencil").frame(width: 44, height: 44) }.accessibilityLabel("Endre \(g.name)")
                        }
                        Meter(value: min(1, Double(g.saved) / Double(max(1, g.target))), color: .tint(g.color), height: 12)
                        Text(advice(g)).font(.subheadline).foregroundStyle(Color.soft)
                        Button("Legg til sparing") { amount = nil; paying = g }.buttonStyle(PrimaryButton(quiet: true))
                    }.card(18)
                }
                Button { editing = Goal(name: "", target: 0) } label: { Label("Nytt sparemål", systemImage: "plus") }.buttonStyle(PrimaryButton())
            }.padding(20)
        }.screen().navigationTitle("Sparemål").navigationBarTitleDisplayMode(.large)
            .sheet(item: $editing) { GoalEditor(goal: $0).environmentObject(store) }
            .sheet(item: $paying) { g in
                NavigationStack {
                    VStack(spacing: 18) {
                        AmountField(title: "Beløp", ore: $amount, big: true).card(20)
                        HStack(spacing: 10) {
                            Button("Ta ut") { move(g, -(amount ?? 0)) }.buttonStyle(PrimaryButton(quiet: true))
                            Button("Sett inn") { move(g, amount ?? 0) }.buttonStyle(PrimaryButton())
                        }.disabled((amount ?? 0) <= 0)
                        Spacer()
                    }.padding(20).screen().navigationTitle(g.name).navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { paying = nil } } }
                }.presentationDetents([.medium])
            }
    }
    private func move(_ g: Goal, _ a: Ore) { withAnimation { store.update { d in if let i = d.goals.firstIndex(where: { $0.id == g.id }) { d.goals[i].saved = max(0, d.goals[i].saved + a) } } }; paying = nil; Haptic.success() }
    private func advice(_ g: Goal) -> String {
        let left = g.target - g.saved
        if left <= 0 { return "Målet er nådd!" }
        guard let d = g.deadline, d > Date() else { return "\(Fmt.kr(left, exact: false)) igjen." }
        let months = max(1, (Fmt.calendar.dateComponents([.day], from: Date(), to: d).day ?? 30) / 30)
        return "Legg av \(Fmt.kr((left + months - 1) / months, exact: false)) i måneden, så er du i mål \(Fmt.date(d))."
    }
}

struct GoalEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var goal: Goal
    @State private var target: Ore?
    @State private var dated = false
    @State private var day = Fmt.calendar.date(byAdding: .month, value: 6, to: Date())!
    private let symbols = ["star.fill", "airplane", "car.fill", "house.fill", "sofa.fill", "gift.fill", "laptopcomputer", "bicycle", "sailboat.fill", "heart.fill", "graduationcap.fill", "umbrella.fill"]
    private var exists: Bool { store.data.goals.contains { $0.id == goal.id } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    TextField("Hva sparer du til?", text: $goal.name).font(.title3.weight(.semibold)).card()
                    AmountField(title: "Mål", ore: $target, big: true).card(20)
                    VStack(spacing: 0) { Toggle("Ha en frist", isOn: $dated).frame(minHeight: 46); if dated { Divider(); FieldRow(label: "Frist") { DatePicker("Frist", selection: $day, in: Date()..., displayedComponents: .date).labelsHidden() } } }.padding(.horizontal, 16).surface()
                    SymbolColorPicker(symbol: $goal.symbol, color: $goal.color, symbols: symbols).card()
                    if exists { Button("Slett målet", role: .destructive) { store.update { $0.goals.removeAll { $0.id == goal.id } }; dismiss() }.frame(minHeight: 44).foregroundStyle(Color.bad) }
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle("Sparemål").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Lagre") {
                    goal.target = target ?? 0; goal.deadline = dated ? day : nil
                    store.update { d in if let i = d.goals.firstIndex(where: { $0.id == goal.id }) { d.goals[i] = goal } else { d.goals.append(goal) } }; dismiss()
                }.disabled(goal.name.isEmpty || (target ?? 0) <= 0) } }
        }.onAppear { target = goal.target > 0 ? goal.target : nil; dated = goal.deadline != nil; if let d = goal.deadline { day = d } }
    }
}

struct MonthsView: View {
    @EnvironmentObject var store: Store
    private struct Bar: Identifiable { var id: Date; var spent: Ore; var income: Ore }
    var body: some View {
        let now = Period.month(containing: Date(), startDay: store.data.settings.monthStart)
        let bars = (0..<12).map { i -> Bar in let p = now.shifted(months: -i); return Bar(id: p.start, spent: store.data.spent(in: p), income: store.data.income(in: p)) }.reversed().drop { $0.spent == 0 && $0.income == 0 }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if bars.count < 2 { Empty(symbol: "chart.bar.xaxis", title: "Kommer neste måned", text: "Når du har brukt appen i mer enn én måned, ser du utviklingen her.") } else {
                    Chart(Array(bars)) { b in
                        BarMark(x: .value("Måned", b.id, unit: .month), y: .value("Brukt", Double(b.spent) / 100), width: .ratio(0.6)).foregroundStyle(Color.brand).cornerRadius(5).accessibilityLabel(Fmt.month(b.id)).accessibilityValue(Fmt.kr(b.spent, exact: false))
                    }.chartXAxis { AxisMarks(values: .stride(by: .month, count: bars.count > 7 ? 2 : 1)) { v in AxisValueLabel { if let d = v.as(Date.self) { Text(Fmt.months[Fmt.calendar.component(.month, from: d) - 1].prefix(3)) } } } }
                        .chartYAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisGridLine().foregroundStyle(Color.line); AxisValueLabel() } }.frame(height: 220).card()
                    RowCard(items: bars.reversed()) { b in ListRow(title: Fmt.month(b.id).capitalizedFirst, subtitle: b.income > 0 ? "Inn \(Fmt.kr(b.income, exact: false))" : nil, value: Fmt.kr(b.spent, exact: false), valueNote: b.income > 0 ? (b.income >= b.spent ? "+" : "") + Fmt.kr(b.income - b.spent, exact: false) : nil) { Badge(symbol: "calendar", color: .tint(2)) } }
                }
            }.padding(20)
        }.screen().navigationTitle("Måned for måned").navigationBarTitleDisplayMode(.large)
    }
}
