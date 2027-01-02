import SwiftUI
import Charts

/// Måneden med det dere har spist, og hvor ofte hver rett er laget.
struct MealCalendar: View {
    @EnvironmentObject var store: Store
    @State private var month = Fmt.calendar.dateInterval(of: .month, for: Date())!.start
    @State private var selected = Day.key(Date())
    @State private var wholeYear = false
    @State private var picking: PickDay?

    private var today: Int { Day.key(Date()) }
    private var year: Int { Day.key(month) / 10_000 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                calendar
                chosen
                ranking
            }.padding(20)
        }
        .screen().navigationTitle("Middagskalender").navigationBarTitleDisplayMode(.large)
        .sheet(item: $picking) { MealPicker(day: $0.day).environmentObject(store) }
    }

    private var calendar: some View {
        let first = Day.key(month)
        let count = Fmt.calendar.range(of: .day, in: .month, for: month)!.count
        let blanks = Day.week(of: first).firstIndex(of: first) ?? 0
        let byDay = Dictionary(grouping: store.data.mealList, by: \.day)
        return VStack(spacing: 8) {
            HStack {
                Button { step(-1) } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Forrige måned")
                Spacer(); Text(Fmt.month(month).capitalizedFirst).font(.headline); Spacer()
                Button { step(1) } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("Neste måned")
            }.font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(["ma", "ti", "on", "to", "fr", "lø", "sø"], id: \.self) { Text($0).font(.caption.weight(.semibold)).foregroundStyle(Color.soft).accessibilityHidden(true) }
                ForEach(0..<(blanks + count), id: \.self) { i in
                    if i < blanks { Color.clear.frame(height: 1) } else { cell(first + i - blanks, byDay[first + i - blanks] ?? []) }
                }
            }
        }.buttonStyle(.plain).card(12)
    }

    private func cell(_ d: Int, _ meals: [Meal]) -> some View {
        let on = d == selected
        return Button { Haptic.tap(); selected = d } label: {
            VStack(spacing: 0) {
                Text("\(d % 100)").font(.caption.weight(d == today ? .bold : .medium)).monospacedDigit().foregroundStyle(on ? Color.onBrand : d == today ? Color.brand : Color.soft)
                Text(meals.first?.emoji ?? " ").font(.system(size: 22)).opacity(d > today ? 0.5 : 1)
            }
            .frame(maxWidth: .infinity, minHeight: 50).background(on ? Color.brand : meals.isEmpty ? Color.clear : Color.raised, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }.accessibilityLabel("\(Day.title(d, today: today)), \(meals.isEmpty ? "ingen middag" : meals.map(\.title).joined(separator: " og "))").accessibilityAddTraits(on ? .isSelected : [])
    }

    private func step(_ n: Int) {
        let m = Fmt.calendar.date(byAdding: .month, value: n, to: month)!
        withAnimation { month = m; selected = Day.key(m) / 100 == today / 100 ? today : Day.key(m) }
    }

    private var chosen: some View {
        let meals = store.data.meals(on: selected)
        return VStack(alignment: .leading, spacing: 0) {
            Text(Day.title(selected, today: today).capitalizedFirst).font(.subheadline.weight(.semibold)).foregroundStyle(Color.soft).padding(.vertical, 6)
            ForEach(meals) { m in
                NavigationLink(value: Route.meal(m.id)) { ListRow(title: m.title, subtitle: m.manual == true ? "Egne varer" : store.data.variant(of: m)?.name, chevron: true) { EmojiBadge(emoji: m.emoji) } }.buttonStyle(.plain).padding(.vertical, 4)
            }
            Button { picking = PickDay(day: selected) } label: { Label(meals.isEmpty ? (selected > today ? "Velg middag" : "Legg inn hva dere spiste") : "Legg til en rett til", systemImage: "plus").font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 44) }.buttonStyle(.plain)
        }.card(14)
    }

    @ViewBuilder private var ranking: some View {
        let first = Day.key(month)
        let from = wholeYear ? year * 10_000 + 101 : first, to = wholeYear ? year * 10_000 + 1231 : first + 30
        let list = store.data.mealCounts(from: from, to: to, today: today)
        let total = list.reduce(0) { $0 + $1.count }
        Heading("Mest spist")
        Picker("Periode", selection: $wholeYear) { Text(Fmt.month(month).capitalizedFirst).tag(false); Text("Hele \(String(year))").tag(true) }.pickerStyle(.segmented)
        if list.isEmpty { Text("Ingen middager er lagt inn her ennå. Det du planlegger, telles når dagen er kommet.").font(.subheadline).foregroundStyle(Color.soft).card() } else {
            Text("\(total) \(total == 1 ? "middag" : "middager"), \(list.count) \(list.count == 1 ? "rett" : "ulike retter")").font(.subheadline).foregroundStyle(Color.soft)
            let top = Double(list[0].count)
            RowCard(items: list) { c in
                NavigationLink(value: Route.mealStats(c.id)) {
                    HStack(spacing: 12) {
                        EmojiBadge(emoji: c.emoji)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack { Text(c.title).font(.body.weight(.medium)).lineLimit(2); Spacer(); Text("\(c.count) \(c.count == 1 ? "gang" : "ganger")").font(.subheadline.weight(.semibold)).monospacedDigit() }
                            Meter(value: Double(c.count) / top, color: .tint(1), height: 6).accessibilityHidden(true)
                        }
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.soft.opacity(0.7)).accessibilityHidden(true)
                    }.frame(minHeight: 46).contentShape(Rectangle()).accessibilityElement(children: .combine)
                }.buttonStyle(.plain)
            }
        }
    }
}

/// En rett gjennom året: antall per måned og hvilke dager.
struct MealStats: View {
    @EnvironmentObject var store: Store
    var key: String
    @State private var year = Day.key(Date()) / 10_000
    init(key: String) { self.key = key }

    var body: some View {
        let today = Day.key(Date())
        let all = store.data.mealList.filter { $0.key == key && $0.day <= today }.sorted { $0.day > $1.day }
        let months = store.data.mealMonths(key, year: year, today: today), total = months.reduce(0, +)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    EmojiBadge(emoji: all.first?.emoji ?? "🍽️", size: 60)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(total) \(total == 1 ? "gang" : "ganger") i \(String(year))").font(.title2.weight(.bold))
                        if let l = all.first { Text("Sist \(Day.title(l.day, today: today)). \(all.count) \(all.count == 1 ? "gang" : "ganger") i alt.").font(.subheadline).foregroundStyle(Color.soft) }
                    }
                }
                VStack(spacing: 10) {
                    HStack {
                        Button { year -= 1 } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Året før")
                        Spacer(); Text(String(year)).font(.headline); Spacer()
                        Button { year += 1 } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.disabled(year >= today / 10_000).accessibilityLabel("Året etter")
                    }.buttonStyle(.plain)
                    Chart(0..<12, id: \.self) { m in
                        BarMark(x: .value("Måned", Self.short[m]), y: .value("Ganger", months[m]), width: .ratio(0.6)).foregroundStyle(Color.tint(1)).cornerRadius(4)
                            .annotation(position: .top) { if months[m] > 0 { Text("\(months[m])").font(.caption.weight(.semibold)).foregroundStyle(Color.ink) } }
                    }.chartYAxis(.hidden).chartYScale(domain: 0...(max(3, months.max() ?? 0) + 1)).chartXScale(domain: Self.short).frame(height: 170)
                }.card()
                Heading("Dagene")
                RowCard(items: all) { m in NavigationLink(value: Route.meal(m.id)) { ListRow(title: Day.name(m.day).capitalizedFirst + " " + Fmt.date(Day.date(m.day)), chevron: true) { EmojiBadge(emoji: m.emoji) } }.buttonStyle(.plain) }
            }.padding(20)
        }.screen().navigationTitle(all.first?.title ?? "Middag").navigationBarTitleDisplayMode(.inline)
    }
    private static let short = ["jan", "feb", "mar", "apr", "mai", "jun", "jul", "aug", "sep", "okt", "nov", "des"]
}
