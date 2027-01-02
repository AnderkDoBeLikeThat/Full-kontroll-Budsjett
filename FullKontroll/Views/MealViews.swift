import SwiftUI

private var todayKey: Int { Day.key(Date()) }

// MARK: - Ukeplan

struct WeekView: View {
    @EnvironmentObject var store: Store
    @State private var day = Day.key(Date())
    @State private var picking: PickDay?
    @State private var checking = false

    var body: some View {
        let week = Day.week(of: day)
        let coming = week.filter { $0 >= todayKey }
        let planned = week.flatMap { store.data.meals(on: $0) }
        let waiting = planned.filter { $0.day >= todayKey && $0.shopped != true }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header(week)
                VStack(spacing: 10) { ForEach(week, id: \.self) { d in dayRow(d) } }
                if !waiting.isEmpty {
                    Button { checking = true } label: { Label("Hva har du fra før?", systemImage: "checklist") }.buttonStyle(PrimaryButton())
                    Text("Kryss av det du har hjemme. Resten til \(waiting.count == 1 ? "middagen" : "de \(waiting.count) middagene") legges i handlelisten.").font(.subheadline).foregroundStyle(Color.soft)
                } else if planned.contains(where: { $0.shopped == true }) {
                    NavigationLink(value: Route.shopping) { Label("Alt ligger i handlelisten", systemImage: "checkmark.circle.fill") }.buttonStyle(PrimaryButton(quiet: true))
                }
                if coming.contains(where: { store.data.meals(on: $0).isEmpty }) {
                    Button { suggest(coming) } label: { Label(planned.isEmpty ? "Foreslå middager for uka" : "Foreslå resten av uka", systemImage: "wand.and.stars") }.buttonStyle(PrimaryButton(quiet: true))
                }
                links
            }.padding(20)
        }
        .screen().navigationTitle("Middager").navigationBarTitleDisplayMode(.large)
        .sheet(item: $picking) { MealPicker(day: $0.day, replacing: $0.replacing).environmentObject(store) }
        .sheet(isPresented: $checking) { PantrySheet(meals: waiting.map(\.id)).environmentObject(store) }
        .onAppear { if Demo.pantry { Demo.pantry = false; checking = true }; if Demo.picking { Demo.picking = false; picking = PickDay(day: todayKey) } }
    }

    private func header(_ week: [Int]) -> some View {
        let current = week.contains(todayKey)
        return HStack {
            Button { withAnimation { day = Day.add(day, -7) } } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }.accessibilityLabel("Forrige uke")
            Spacer()
            VStack(spacing: 2) {
                Text(current ? "Denne uka" : "Uke \(Day.weekNumber(week[0]))").font(.headline)
                Text("\(Fmt.dayMonth(Day.date(week[0]))) til \(Fmt.dayMonth(Day.date(week[6])))").font(.subheadline).foregroundStyle(Color.soft)
            }.onTapGesture { withAnimation { day = todayKey } }
            Spacer()
            Button { withAnimation { day = Day.add(day, 7) } } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }.accessibilityLabel("Neste uke")
        }.font(.headline).buttonStyle(.plain).padding(.horizontal, 4).padding(.vertical, 6).surface()
    }

    private func dayRow(_ d: Int) -> some View {
        let meals = store.data.meals(on: d), isToday = d == todayKey
        return HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 1) {
                Text(Day.name(d).prefix(3).capitalized).font(.footnote.weight(.semibold))
                Text("\(d % 100)").font(.title3.weight(.bold)).monospacedDigit()
            }
            .frame(width: 46, height: 50).foregroundStyle(isToday ? Color.onBrand : Color.ink)
            .background(isToday ? Color.brand : Color.raised, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .accessibilityElement(children: .ignore).accessibilityLabel(Day.title(d, today: todayKey))
            VStack(alignment: .leading, spacing: 6) {
                if meals.isEmpty {
                    Button { picking = PickDay(day: d) } label: {
                        HStack { Text(d < todayKey ? "Legg inn hva dere spiste" : "Velg middag").foregroundStyle(d < todayKey ? Color.soft : Color.brand).font(.body.weight(.medium)); Spacer(); Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(Color.brand) }
                            .frame(minHeight: 50).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                } else {
                    ForEach(meals) { m in mealRow(m) }
                }
            }
        }.padding(.horizontal, 12).padding(.vertical, 8).surface().opacity(d < todayKey ? 0.75 : 1)
    }

    private func mealRow(_ m: Meal) -> some View {
        HStack(spacing: 8) {
            NavigationLink(value: Route.meal(m.id)) {
                HStack(spacing: 10) {
                    Text(m.emoji).font(.system(size: 28)).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(m.title).font(.body.weight(.semibold)).lineLimit(2).multilineTextAlignment(.leading)
                        status(m)
                    }
                    Spacer(minLength: 0)
                }.frame(minHeight: 50).contentShape(Rectangle())
            }.buttonStyle(.plain)
            Menu {
                Button { picking = PickDay(day: m.day, replacing: m.id) } label: { Label("Bytt middag", systemImage: "arrow.triangle.2.circlepath") }
                Menu { ForEach(Day.week(of: m.day).filter { $0 != m.day }, id: \.self) { d in Button(Day.name(d).capitalizedFirst) { move(m, to: d) } } } label: { Label("Flytt til", systemImage: "calendar") }
                Button { picking = PickDay(day: m.day) } label: { Label("Legg til en rett til", systemImage: "plus") }
                Button(role: .destructive) { withAnimation { store.update { $0.remove(meal: m.id) } } } label: { Label("Fjern", systemImage: "trash") }
            } label: { Image(systemName: "ellipsis").font(.headline).foregroundStyle(Color.soft).frame(width: 40, height: 50).contentShape(Rectangle()) }.accessibilityLabel("Valg for \(m.title)")
        }
    }

    @ViewBuilder private func status(_ m: Meal) -> some View {
        if m.shopped == true { Label("I handlelisten", systemImage: "checkmark").font(.footnote.weight(.medium)).foregroundStyle(Color.good) }
        else if store.data.needsOwnItems(m) { if m.day >= todayKey { Label("Ingen varer lagt til", systemImage: "exclamationmark.circle").font(.footnote.weight(.medium)).foregroundStyle(Color.warn) } }
        else {
            let t = store.data.variant(of: m)?.minutes ?? 0
            Text(m.manual == true ? "Egne varer" : "\(t > 0 ? "\(Recipe.time(t)) · " : "")\(m.portions) \(m.portions == 1 ? "person" : "personer")").font(.footnote).foregroundStyle(Color.soft)
        }
    }

    private func move(_ m: Meal, to d: Int) { withAnimation { store.update { x in if let i = x.mealList.firstIndex(where: { $0.id == m.id }) { x.mealList[i].day = d } } } }

    private func suggest(_ days: [Int]) {
        withAnimation { store.update { d in for k in days where d.meals(on: k).isEmpty { d.put(d.newMeal(d.suggestMeal(for: k), day: k)) } } }
        Haptic.success(); store.say("Trykk på prikkene for å bytte en middag")
    }

    private var links: some View {
        VStack(spacing: 0) {
            link(.shopping, "Handleliste", shoppingText, "checklist", 0)
            Divider().overlay(Color.line).padding(.leading, 52)
            link(.mealCalendar, "Kalender og statistikk", "Hva dere har spist, og hvor ofte", "calendar", 2)
            Divider().overlay(Color.line).padding(.leading, 52)
            link(.recipes, "Oppskrifter", "\(Cookbook.dishes.count) ferdige retter, og dine egne", "book.fill", 1)
        }.buttonStyle(.plain).padding(.horizontal, 14).padding(.vertical, 4).surface().padding(.top, 6)
    }
    private var shoppingText: String { let n = store.data.shopping.filter { !$0.done }.count; return n == 0 ? "Listen er tom" : "\(n) \(n == 1 ? "vare" : "varer") igjen" }
    private func link(_ r: Route, _ t: String, _ s: String, _ symbol: String, _ c: Int) -> some View {
        NavigationLink(value: r) { ListRow(title: t, subtitle: s, chevron: true) { Badge(symbol: symbol, color: .tint(c)) } }.padding(.vertical, 8)
    }
}

struct PickDay: Identifiable { let id = UUID(); var day: Int; var replacing: UUID? }

/// Kortet på forsiden.
struct DinnerCard: View {
    @EnvironmentObject var store: Store
    var body: some View {
        let meals = store.data.meals(on: todayKey)
        let left = store.data.shopping.filter { !$0.done }.count
        VStack(spacing: 0) {
            if let m = meals.first {
                NavigationLink(value: Route.meal(m.id)) { ListRow(title: meals.map(\.title).joined(separator: " og "), subtitle: "Middag i dag", chevron: true) { EmojiBadge(emoji: m.emoji) } }.padding(.vertical, 8)
            } else {
                NavigationLink(value: Route.meals) { ListRow(title: "Hva blir det til middag?", subtitle: "Planlegg uka, så lages handlelisten", chevron: true) { EmojiBadge(emoji: "🍽️") } }.padding(.vertical, 8)
            }
            Divider().overlay(Color.line)
            HStack(spacing: 0) {
                NavigationLink(value: Route.meals) { Label("Ukeplan", systemImage: "calendar").frame(maxWidth: .infinity, minHeight: 46).contentShape(Rectangle()) }
                Divider().overlay(Color.line).frame(height: 24)
                NavigationLink(value: Route.shopping) { Label(left > 0 ? "Handleliste (\(left))" : "Handleliste", systemImage: "checklist").frame(maxWidth: .infinity, minHeight: 46).contentShape(Rectangle()) }
            }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand)
        }.buttonStyle(.plain).padding(.horizontal, 14).padding(.top, 2).surface()
    }
}

// MARK: - Velge rett

/// Retter med søk og filter. Brukes både når du velger middag og når du blar i oppskrifter.
struct DishList<Row: View>: View {
    @EnvironmentObject var store: Store
    @Binding var query: String
    @State private var filter = "Alle"
    @ViewBuilder var row: (Dish) -> Row

    var body: some View {
        let list = shown
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { ForEach(filters, id: \.self) { f in Button { filter = f } label: { Chip(text: f, on: f == filter) }.buttonStyle(.plain).accessibilityAddTraits(f == filter ? .isSelected : []) } }.padding(.horizontal, 20)
            }.padding(.horizontal, -20)
            if list.isEmpty { Text(filter == "Favoritter" ? "Trykk på hjertet i en oppskrift, så finner du den igjen her." : filter == "Mine" ? "Du har ikke laget egne oppskrifter ennå." : "Ingen retter passer.").font(.subheadline).foregroundStyle(Color.soft).card() }
            else { RowCard(items: list) { d in row(d) } }
        }
    }

    private var filters: [String] { ["Alle", "Favoritter", "Mine", "Under 30 min", "Ferdigprodukt"] + Cookbook.types }

    private var shown: [Dish] {
        let fav = Set(store.data.settings.favoriteMeals ?? []), q = TextTools.normalize(query)
        var list = store.data.ownDishes + Cookbook.dishes.sorted { $0.name.compare($1.name, locale: Locale(identifier: "nb_NO")) == .orderedAscending }
        if !q.isEmpty {
            // Søk treffer også på varer, så du kan finne noe å lage av det du har.
            return list.filter { d in TextTools.normalize(d.name).contains(q) || d.variants.contains { v in v.items.contains { $0.kind != .basic && TextTools.normalize($0.name).contains(q) } } }
        }
        switch filter {
        case "Alle": break
        case "Favoritter": list = list.filter { fav.contains($0.id) }
        case "Mine": list = list.filter(\.isOwn)
        case "Under 30 min": list = list.filter { $0.minutes > 0 && $0.minutes < 30 }
        case "Ferdigprodukt": list = list.filter { $0.variants.contains { $0.name == "Med ferdigprodukt" } }
        default: list = list.filter { $0.type == filter }
        }
        return list
    }
}

struct DishRow: View {
    @EnvironmentObject var store: Store
    var dish: Dish
    var chevron = true
    var body: some View {
        let last = store.data.lastHad(dish.id, before: todayKey + 1)
        let detail: String = [dish.minutes > 0 ? "Fra " + Recipe.time(dish.minutes) : "", last.map { "sist " + Day.title($0, today: todayKey) } ?? (dish.isOwn ? "min oppskrift" : dish.type.lowercased())].filter { !$0.isEmpty }.joined(separator: " · ")
        ListRow(title: dish.name, subtitle: detail.capitalizedFirst, chevron: chevron) { EmojiBadge(emoji: dish.emoji) }
    }
}

struct MealPicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var day: Int
    var replacing: UUID?
    @State private var query = ""
    init(day: Int, replacing: UUID? = nil) { self.day = day; self.replacing = replacing }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    own
                    DishList(query: $query) { d in
                        HStack(spacing: 8) {
                            NavigationLink { MealDraft(meal: store.data.newMeal(d, day: day), replacing: replacing) { dismiss() } } label: { DishRow(dish: d, chevron: false) }.buttonStyle(.plain)
                            Button { use(store.data.newMeal(d, day: day)) } label: { Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(Color.brand).frame(width: 44, height: 44) }.buttonStyle(.plain).accessibilityLabel("Velg \(d.name)")
                        }
                    }
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle("Middag \(Day.title(day, today: todayKey))").navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Søk etter rett eller vare")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } } }
        }
    }

    private var own: some View {
        let t = query.trimmingCharacters(in: .whitespaces).capitalizedFirst
        return NavigationLink { MealDraft(meal: Meal(day: day, title: t, portions: store.data.settings.mealPortions ?? 4, manual: true, by: store.data.settings.myName), replacing: replacing) { dismiss() } } label: {
            ListRow(title: t.isEmpty ? "Skriv inn egen middag" : "Bruk «\(t)»", subtitle: "Uten oppskrift. Da velger du varene selv.", chevron: true) { Badge(symbol: "square.and.pencil", color: .tint(2)) }
        }.buttonStyle(.plain).card(14)
    }

    private func use(_ m: Meal) {
        store.update { d in if let r = replacing { d.remove(meal: r) }; d.put(m) }
        Haptic.success(); dismiss()
    }
}

/// Ny middag som ikke er lagt i planen ennå.
struct MealDraft: View {
    @EnvironmentObject var store: Store
    @State var meal: Meal
    var replacing: UUID?
    var done: () -> Void
    var body: some View {
        ScrollView { MealBody(meal: $meal).padding(20) }
            .hideKeyboardOnScroll().screen().navigationTitle(meal.title.isEmpty ? "Egen middag" : meal.title).navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button("Legg til \(Day.title(meal.day, today: todayKey))") { save() }.buttonStyle(PrimaryButton()).disabled(meal.title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .padding(.horizontal, 20).padding(.vertical, 10).background(.bar)
            }
    }
    private func save() {
        meal.title = meal.title.trimmingCharacters(in: .whitespaces)
        store.update { d in if let r = replacing { d.remove(meal: r) }; d.put(meal) }
        Haptic.success(); done()
    }
}

/// Middag som er i planen. Endringer lagres med en gang.
struct MealScreen: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var id: UUID
    /// Åpnet fra «Hva har du fra før?», så knappen dit trengs ikke her.
    var nested = false
    @State private var checking = false
    init(id: UUID, nested: Bool = false) { self.id = id; self.nested = nested }
    var body: some View {
        if let m = store.data.mealList.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    MealBody(meal: Binding(get: { store.data.mealList.first { $0.id == id } ?? m }, set: { save($0) }))
                    Button("Fjern fra planen", role: .destructive) { store.update { $0.remove(meal: id) }; dismiss() }.frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(Color.bad)
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle(m.title).navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) { if m.day >= todayKey && !nested { bottom(m).padding(.horizontal, 20).padding(.vertical, 10).background(.bar) } }
            .sheet(isPresented: $checking) { PantrySheet(meals: [id]).environmentObject(store) }
        } else { Empty(symbol: "fork.knife", title: "Middagen er fjernet", text: "Den ligger ikke lenger i planen.").screen() }
    }

    @ViewBuilder private func bottom(_ m: Meal) -> some View {
        if m.shopped == true { Label("Varene ligger i handlelisten", systemImage: "checkmark.circle.fill").font(.subheadline.weight(.semibold)).foregroundStyle(Color.good).frame(maxWidth: .infinity, minHeight: 40) }
        else { Button { checking = true } label: { Label("Hva har du fra før?", systemImage: "checklist") }.buttonStyle(PrimaryButton()).disabled(store.data.needsOwnItems(m)) }
    }

    private func save(_ m: Meal) {
        var again = false
        store.update { again = $0.put(m) }
        if again { store.say("Varene er endret. Legg dem i handlelisten på nytt.") }
    }
}

enum Recipe {
    static func time(_ m: Int) -> String {
        if m < 60 { return "\(m) min" }
        return m % 60 == 0 ? "\(m / 60) t" : "\(m / 60) t \(m % 60) min"
    }
}

// MARK: - Oppskriften med valg

struct MealBody: View {
    @EnvironmentObject var store: Store
    @Binding var meal: Meal
    @State private var typed = ""
    @State private var finished: Set<Int> = []
    @State private var saved = false

    private var dish: Dish? { store.data.dish(meal.dish) }
    private var variant: RecipeVariant? { store.data.variant(of: meal) }
    private var manual: Bool { meal.manual == true || dish == nil }
    private var scale: Double { Double(max(1, meal.portions)) / Double(max(1, dish?.portions ?? 4)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            head
            if let d = dish { modes(d) }
            if manual { warning }
            settings
            if !manual, let v = variant { recipe(v) }
            ownItems
            if !manual, let v = variant, !v.steps.isEmpty { steps(v) }
            if store.data.needsOwnItems(meal) == false { keep }
        }
    }

    private var head: some View {
        HStack(spacing: 14) {
            EmojiBadge(emoji: meal.emoji, size: 64)
            VStack(alignment: .leading, spacing: 3) {
                if dish == nil { TextField("Hva skal dere ha?", text: $meal.title).font(.title2.weight(.bold)).submitLabel(.done) } else { Text(meal.title).font(.title2.weight(.bold)) }
                if let v = variant, !manual, v.minutes > 0 { Label("Omtrent \(Recipe.time(v.minutes))", systemImage: "clock").font(.subheadline).foregroundStyle(Color.soft) }
            }
            Spacer(minLength: 0)
            if let d = dish {
                let on = (store.data.settings.favoriteMeals ?? []).contains(d.id)
                Button { Haptic.tap(); store.update { x in var f = x.settings.favoriteMeals ?? []; if on { f.removeAll { $0 == d.id } } else { f.append(d.id) }; x.settings.favoriteMeals = f } } label: { Image(systemName: on ? "heart.fill" : "heart").font(.title3).foregroundStyle(on ? Color.bad : Color.soft).frame(width: 44, height: 44) }.buttonStyle(.plain).accessibilityLabel(on ? "Fjern som favoritt" : "Gjør til favoritt")
            }
        }
    }

    /// Hjemmelaget, med ferdigprodukt, eller velge varene selv.
    private func modes(_ d: Dish) -> some View {
        let at = Binding<Int>(get: { meal.manual == true ? -1 : min(meal.variant ?? 0, d.variants.count - 1) }, set: { n in
            var m = meal
            if n < 0 { m.manual = true } else { m.manual = nil; m.variant = n; m.swaps = nil; m.skipped = nil; m.extras = nil }
            finished = []; meal = m
        })
        return Picker("Hvordan", selection: at) {
            ForEach(d.variants.indices, id: \.self) { i in Text(d.variants[i].name == "Med ferdigprodukt" ? "Ferdigprodukt" : d.variants[i].name).tag(i) }
            Text("Velg selv").tag(-1)
        }.pickerStyle(.segmented)
    }

    private var warning: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Color.warn).font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text("Varene kommer ikke automatisk").font(.headline)
                Text("Her brukes ingen oppskrift. Skriv inn varene du trenger under, ellers kommer de ikke med i handlelisten.").font(.subheadline)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14).background(Color.warn.opacity(0.13), in: RoundedRectangle(cornerRadius: 16, style: .continuous)).accessibilityElement(children: .combine)
    }

    private var settings: some View {
        VStack(spacing: 0) {
            FieldRow(label: "Dag") { DatePicker("Dag", selection: Binding(get: { Day.date(meal.day) }, set: { meal.day = Day.key($0) }), displayedComponents: .date).labelsHidden() }
            if !manual {
                Divider().overlay(Color.line)
                FieldRow(label: "Personer") {
                    Text("\(meal.portions)").font(.headline).monospacedDigit()
                    Stepper("Personer", value: Binding(get: { meal.portions }, set: { n in meal.portions = n; store.update { $0.settings.mealPortions = n } }), in: 1...20).labelsHidden()
                }
            }
        }.padding(.horizontal, 16).padding(.vertical, 4).surface()
    }

    // MARK: Varer

    private func amount(_ i: Ingredient) -> String { i.amount.map { Cookbook.text(Measure(q: $0.q * scale, u: $0.u)) } ?? "" }

    @ViewBuilder private func recipe(_ v: RecipeVariant) -> some View {
        let needed = v.items.filter { $0.kind == .needed }, extra = v.items.filter { $0.kind == .extra }, basic = v.items.filter { $0.kind == .basic }
        Heading("Dette trenger du")
        RowCard(items: needed) { needRow($0) }
        if !extra.isEmpty {
            Heading("Godt tilbehør")
            Text("Kryss av det du vil ha med.").font(.subheadline).foregroundStyle(Color.soft)
            RowCard(items: extra) { extraRow($0) }
        }
        if !basic.isEmpty {
            Heading("Har du kanskje hjemme")
            RowCard(items: basic) { needRow($0) }
        }
    }

    private func needRow(_ i: Ingredient) -> some View {
        let off = (meal.skipped ?? []).contains(i.name)
        return HStack(spacing: 10) {
            line(i, off: off)
            if off { Button("Ta med") { skip(i, false) }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 44) }
            else { swapMenu(i, removable: true) }
        }
    }

    private func line(_ i: Ingredient, off: Bool) -> some View {
        let name = meal.swaps?[i.name] ?? i.name
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.body.weight(.medium)).strikethrough(off)
                if name != i.name { Text("I stedet for \(i.name.lowercased())").font(.footnote).foregroundStyle(Color.soft) }
            }
            Spacer(minLength: 6)
            Text(amount(i)).font(.subheadline).monospacedDigit().foregroundStyle(Color.soft)
        }.frame(minHeight: 44).opacity(off ? 0.5 : 1).accessibilityElement(children: .combine)
    }

    @ViewBuilder private func swapMenu(_ i: Ingredient, removable: Bool) -> some View {
        let options = i.swaps ?? [], now = meal.swaps?[i.name] ?? i.name
        Menu {
            if !options.isEmpty {
                Section("Bytt til") {
                    ForEach([i.name] + options, id: \.self) { o in Button { swap(i, o) } label: { if o == now { Label(o, systemImage: "checkmark") } else { Text(o) } } }
                }
            }
            if removable { Button(role: .destructive) { skip(i, true) } label: { Label("Ikke ta med", systemImage: "minus.circle") } }
        } label: {
            Group {
                if options.isEmpty { Image(systemName: "ellipsis").foregroundStyle(Color.soft) }
                else { Text("Bytt").font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).padding(.horizontal, 12).frame(minHeight: 34).background(Color.brand.opacity(0.13), in: Capsule()) }
            }.frame(minWidth: 52, minHeight: 44).contentShape(Rectangle())
        }.accessibilityLabel(options.isEmpty ? "Valg for \(i.name)" : "Bytt \(now)")
    }

    private func extraRow(_ i: Ingredient) -> some View {
        let on = (meal.extras ?? []).contains(i.name)
        return HStack(spacing: 10) {
            Button { Haptic.tap(); var e = meal.extras ?? []; if on { e.removeAll { $0 == i.name } } else { e.append(i.name) }; meal.extras = e.isEmpty ? nil : e } label: {
                HStack(spacing: 10) {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 24)).foregroundStyle(on ? Color.brand : Color.soft)
                    line(i, off: false)
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
            if on && !(i.swaps ?? []).isEmpty { swapMenu(i, removable: false) }
        }
    }

    private func swap(_ i: Ingredient, _ to: String) {
        var s = meal.swaps ?? [:]; s[i.name] = to == i.name ? nil : to; meal.swaps = s.isEmpty ? nil : s; Haptic.tap()
    }
    private func skip(_ i: Ingredient, _ on: Bool) {
        var s = meal.skipped ?? []; s.removeAll { $0 == i.name }; if on { s.append(i.name) }; withAnimation { meal.skipped = s.isEmpty ? nil : s }
    }

    private var ownItems: some View {
        VStack(alignment: .leading, spacing: 12) {
            Heading(manual ? "Varer du trenger" : "Legg til mer")
            ItemEntry(text: $typed, placeholder: "For eksempel 400 g kjøttdeig") { i in withAnimation { meal.items = (meal.items ?? []) + [i] } }
            if let items = meal.items, !items.isEmpty {
                RowCard(items: items) { i in
                    HStack {
                        Text(i.name).font(.body.weight(.medium)); Spacer(); Text(i.amount.map { Cookbook.text($0) } ?? "").font(.subheadline).foregroundStyle(Color.soft)
                        Button { withAnimation { let left = (meal.items ?? []).filter { $0.id != i.id }; meal.items = left.isEmpty ? nil : left } } label: { Image(systemName: "minus.circle").foregroundStyle(Color.bad).frame(width: 44, height: 44) }.buttonStyle(.plain).accessibilityLabel("Fjern \(i.name)")
                    }
                }
            }
        }
    }

    // MARK: Fremgangsmåte

    @ViewBuilder private func steps(_ v: RecipeVariant) -> some View {
        Heading("Slik gjør du")
        if let s = meal.swaps, !s.isEmpty {
            Text("Du har byttet " + s.sorted { $0.key < $1.key }.map { "\($0.key.lowercased()) med \($0.value.lowercased())" }.joined(separator: " og ") + ". Følg tiden på pakken for det du har byttet til.").font(.subheadline).foregroundStyle(Color.soft)
        }
        VStack(alignment: .leading, spacing: 14) {
            ForEach(v.steps.indices, id: \.self) { n in
                let done = finished.contains(n)
                Button { Haptic.tap(); if done { finished.remove(n) } else { finished.insert(n) } } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Group { if done { Image(systemName: "checkmark") } else { Text("\(n + 1)") } }.font(.subheadline.weight(.bold)).frame(width: 30, height: 30).foregroundStyle(done ? Color.onBrand : Color.brand).background(done ? Color.brand : Color.brand.opacity(0.13), in: Circle())
                        Text(v.steps[n]).multilineTextAlignment(.leading).padding(.top, 4).opacity(done ? 0.5 : 1)
                        Spacer(minLength: 0)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(done ? .isSelected : [])
            }
        }.card()
        if meal.portions != (dish?.portions ?? 4), dish?.isOwn != true { Text("Mengder inne i teksten, som vann, gjelder fire personer. Varene over er regnet om.").font(.footnote).foregroundStyle(Color.soft) }
    }

    /// Lager din egen utgave av retten med valgene du har gjort.
    private var keep: some View {
        Button {
            var title = meal.title.trimmingCharacters(in: .whitespaces)
            if title.isEmpty { title = "Min middag" }
            if store.data.dish(meal.dish)?.isOwn == false { title = "Min " + title.prefix(1).lowercased() + title.dropFirst() }
            let items = store.data.ingredients(meal).map { i in var i = i; i.id = UUID(); if i.kind == .extra { i.kind = .needed }; return i }
            let r = OwnRecipe(name: title, emoji: meal.emoji, minutes: manual ? 0 : variant?.minutes ?? 0, portions: manual ? 4 : meal.portions, items: items, steps: manual ? [] : variant?.steps ?? [], by: store.data.settings.myName)
            store.update { $0.recipeList.append(r) }
            saved = true; Haptic.success(); store.say("Lagret i Mine oppskrifter")
        } label: { Label(saved ? "Lagret i Mine oppskrifter" : "Lagre som egen oppskrift", systemImage: saved ? "checkmark" : "square.and.arrow.down") }
            .buttonStyle(PrimaryButton(quiet: true)).disabled(saved)
    }
}

/// Felt for å skrive inn en vare, med forslag fra vanlige matvarer.
struct ItemEntry: View {
    @Binding var text: String
    var placeholder: String
    var add: (Ingredient) -> Void
    @FocusState private var focused: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                TextField(placeholder, text: $text).focused($focused).submitLabel(.done).onSubmit(go).padding(.horizontal, 14).frame(minHeight: 48).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
                Button(action: go) { Image(systemName: "plus").font(.headline).foregroundStyle(Color.onBrand).frame(width: 48, height: 48).background(Color.brand, in: RoundedRectangle(cornerRadius: 14)) }.accessibilityLabel("Legg til vare")
            }
            // «400 g kjø» foreslår «Kjøttdeig» og beholder mengden.
            let now = Cookbook.item(text)
            let hints = Groceries.suggestions(now?.name ?? "")
            if !hints.isEmpty { Flow { ForEach(hints, id: \.self) { n in Button { add(Ingredient(name: n, amount: now?.amount)); text = "" } label: { Chip(text: n) }.buttonStyle(.plain) } } }
        }
    }
    private func go() { if let i = Cookbook.item(text) { add(i); text = ""; focused = true } }
}

// MARK: - Har jeg fra før

struct PantrySheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var meals: [UUID]
    /// Varer du har hjemme.
    @State private var have: Set<String> = []
    @State private var buyBasics: Set<String> = []
    @State private var more: [Ingredient] = []
    @State private var typed = ""
    @State private var fixing: PickDay?

    private var list: [Meal] { store.data.mealList.filter { meals.contains($0.id) }.sorted { $0.day < $1.day } }

    var body: some View {
        let rows = store.data.pantry(for: list)
        let main = rows.filter { !$0.basic }, basics = rows.filter(\.basic)
        let buy = main.filter { !have.contains($0.id) } + basics.filter { buyBasics.contains($0.id) }
        let empty = list.filter { store.data.needsOwnItems($0) }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Kryss av det du har hjemme. Resten legges i handlelisten.").foregroundStyle(Color.soft)
                    ForEach(empty) { m in missing(m) }
                    ForEach(groups(main)) { g in
                        Text("\(g.section.emoji)  \(g.section.name)").font(.headline).padding(.top, 4).accessibilityAddTraits(.isHeader)
                        RowCard(items: g.rows) { r in check(r, on: have.contains(r.id)) { toggle(&have, r.id) } }
                    }
                    if !basics.isEmpty {
                        Heading("Dette har de fleste hjemme")
                        Text("Er du tom for noe, trykker du på det så kommer det i handlelisten.").font(.subheadline).foregroundStyle(Color.soft)
                        RowCard(items: basics) { r in check(r, on: !buyBasics.contains(r.id)) { toggle(&buyBasics, r.id) } }
                    }
                    Heading("Trenger du noe mer?")
                    ItemEntry(text: $typed, placeholder: "For eksempel melk") { i in withAnimation { more.append(i) } }
                    if !more.isEmpty { Flow { ForEach(more) { i in Button { withAnimation { more.removeAll { $0.id == i.id } } } label: { Chip(text: i.name, symbol: "xmark") }.buttonStyle(.plain).accessibilityHint("Fjerner varen") } } }
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle("Hva har du fra før?").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } } }
            .navigationDestination(item: $fixing) { f in if let id = f.replacing { MealScreen(id: id, nested: true) } }
            .safeAreaInset(edge: .bottom) {
                let n = buy.count + more.count
                Button(n == 0 ? "Jeg har alt" : "Legg \(n) \(n == 1 ? "vare" : "varer") i handlelisten") { save(buy) }.buttonStyle(PrimaryButton()).disabled(rows.isEmpty && more.isEmpty)
                    .padding(.horizontal, 20).padding(.vertical, 10).background(.bar)
            }
        }
    }

    private struct Group: Identifiable { var section: Groceries.Section; var rows: [PantryRow]; var id: String { section.name } }
    private func groups(_ rows: [PantryRow]) -> [Group] {
        let all = Groceries.sections + [Groceries.other], g = Dictionary(grouping: rows) { Groceries.order($0.name) }
        return g.keys.sorted().map { Group(section: all[min($0, all.count - 1)], rows: g[$0]!) }
    }

    private func toggle(_ s: inout Set<String>, _ id: String) { Haptic.tap(); if s.contains(id) { s.remove(id) } else { s.insert(id) } }

    private func check(_ r: PantryRow, on: Bool, _ tap: @escaping () -> Void) -> some View {
        let titles = Array(Set(r.parts.map(\.title))).sorted().joined(separator: ", ")
        return Button { withAnimation(.snappy) { tap() } } label: {
            ListRow(title: r.name, subtitle: titles, value: on ? "Har" : r.text, valueColor: on ? .good : .ink) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 26)).foregroundStyle(on ? Color.brand : Color.soft).frame(width: 40)
            }.opacity(on ? 0.6 : 1)
        }.buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : []).accessibilityHint(on ? "Har hjemme" : "Må kjøpes")
    }

    private func missing(_ m: Meal) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("«\(m.title)» har ingen varer", systemImage: "exclamationmark.triangle.fill").font(.headline).foregroundStyle(Color.warn)
            Text("Den er uten oppskrift, så varene må du legge til selv.").font(.subheadline)
            Button("Legg til varer") { fixing = PickDay(day: m.day, replacing: m.id) }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 40)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14).background(Color.warn.opacity(0.13), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func save(_ buy: [PantryRow]) {
        // Middager uten varer skal fortsatt minne om at varene mangler.
        let ready = list.filter { !store.data.needsOwnItems($0) }
        store.update { d in
            d.shop(buy, for: ready)
            for i in more { if let a = i.amount, !["stk", "pk"].contains(a.u) { d.addToList("\(i.name) \(Cookbook.text(a))", product: d.boughtProduct(i.name)) } else { d.addToList(i.name, quantity: i.amount?.q ?? 1) } }
        }
        let n = buy.count + more.count
        Haptic.success(); dismiss(); store.say(n == 0 ? "Da er du klar" : "\(n) \(n == 1 ? "vare" : "varer") lagt i handlelisten")
    }
}

extension PickDay: Hashable {
    static func == (a: PickDay, b: PickDay) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

// MARK: - Oppskrifter

struct RecipesView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var editing: OwnRecipe?
    @State private var showing: Dish?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Button { editing = OwnRecipe(name: "") } label: { Label("Lag egen oppskrift", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true))
                DishList(query: $query) { d in
                    HStack(spacing: 4) {
                        Button { showing = d } label: { DishRow(dish: d) }.buttonStyle(.plain)
                        if d.isOwn { Button { editing = store.data.recipeList.first { $0.id.uuidString == d.id } } label: { Image(systemName: "pencil").foregroundStyle(Color.brand).frame(width: 44, height: 44) }.buttonStyle(.plain).accessibilityLabel("Endre \(d.name)") }
                    }
                }
            }.padding(20)
        }
        .hideKeyboardOnScroll().screen().navigationTitle("Oppskrifter").navigationBarTitleDisplayMode(.large)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Søk etter rett eller vare")
        .sheet(item: $editing) { RecipeEditor(recipe: $0).environmentObject(store) }
        .sheet(item: $showing) { d in NavigationStack { MealDraft(meal: store.data.newMeal(d, day: todayKey)) { showing = nil; store.say("Lagt i planen") }.toolbar { ToolbarItem(placement: .cancellationAction) { Button("Lukk") { showing = nil } } } }.environmentObject(store) }
        .onAppear { if Demo.recipe { Demo.recipe = false; editing = store.data.recipeList.first } }
    }
}

struct RecipeEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var recipe: OwnRecipe
    @State private var typed = ""
    @State private var step = ""
    @State private var deleting = false
    private let emojis = ["🍽️", "🍝", "🥩", "🍗", "🐟", "🍲", "🥘", "🌮", "🍕", "🍔", "🥗", "🍛", "🍜", "🥞", "🥔", "🌭", "🍳", "🥪"]

    private var isNew: Bool { !store.data.recipeList.contains { $0.id == recipe.id } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TextField("Navn på retten", text: $recipe.name).font(.title3.weight(.semibold)).card(14)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) { ForEach(emojis, id: \.self) { e in Button { recipe.emoji = e } label: { Text(e).font(.title2).frame(width: 46, height: 46).background(e == recipe.emoji ? Color.brand.opacity(0.25) : Color.card, in: RoundedRectangle(cornerRadius: 13)) }.buttonStyle(.plain).accessibilityAddTraits(e == recipe.emoji ? .isSelected : []) } }
                    }
                    VStack(spacing: 0) {
                        FieldRow(label: "Varene er til") { Text("\(recipe.portions) \(recipe.portions == 1 ? "person" : "personer")").font(.headline); Stepper("Personer", value: $recipe.portions, in: 1...20).labelsHidden() }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Tid") { Text(recipe.minutes == 0 ? "Ikke satt" : Recipe.time(recipe.minutes)).font(.headline); Stepper("Tid", value: $recipe.minutes, in: 0...480, step: 5).labelsHidden() }
                    }.padding(.horizontal, 16).padding(.vertical, 4).surface()
                    items
                    steps
                    if !isNew { Button("Slett oppskriften", role: .destructive) { deleting = true }.frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(Color.bad) }
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle(isNew ? "Ny oppskrift" : "Endre oppskrift").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Lagre", action: save).disabled(recipe.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
            .confirmationDialog("Slette oppskriften?", isPresented: $deleting, titleVisibility: .visible) { Button("Slett", role: .destructive) { store.update { $0.delete(recipe: recipe.id) }; dismiss() } } message: { Text("Middager i planen beholder varene sine.") }
        }
    }

    @ViewBuilder private var items: some View {
        Heading("Varer")
        Text("Det du skriver her, kommer i handlelisten når du velger retten.").font(.subheadline).foregroundStyle(Color.soft)
        ItemEntry(text: $typed, placeholder: "For eksempel 400 g kjøttdeig") { i in withAnimation { recipe.items.append(i) } }
        if !recipe.items.isEmpty {
            RowCard(items: recipe.items) { i in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) { Text(i.name).font(.body.weight(.medium)); if i.kind != .needed { Text(i.kind == .extra ? "Valgfritt tilbehør" : "Har vanligvis hjemme").font(.footnote).foregroundStyle(Color.soft) } }
                    Spacer()
                    Text(i.amount.map { Cookbook.text($0) } ?? "").font(.subheadline).foregroundStyle(Color.soft)
                    Menu {
                        Button("Må være med") { kind(i, .needed) }
                        Button("Valgfritt tilbehør") { kind(i, .extra) }
                        Button("Har vanligvis hjemme") { kind(i, .basic) }
                        Button("Fjern", role: .destructive) { withAnimation { recipe.items.removeAll { $0.id == i.id } } }
                    } label: { Image(systemName: "ellipsis").foregroundStyle(Color.soft).frame(width: 44, height: 44).contentShape(Rectangle()) }.accessibilityLabel("Valg for \(i.name)")
                }
            }
        }
    }

    @ViewBuilder private var steps: some View {
        Heading("Slik gjør du")
        ForEach(recipe.steps.indices, id: \.self) { n in
            HStack(alignment: .top, spacing: 10) {
                Text("\(n + 1)").font(.subheadline.weight(.bold)).foregroundStyle(Color.brand).frame(width: 26, height: 30)
                Text(recipe.steps[n]).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 5)
                Button { _ = withAnimation { recipe.steps.remove(at: n) } } label: { Image(systemName: "minus.circle").foregroundStyle(Color.bad).frame(width: 44, height: 34) }.buttonStyle(.plain).accessibilityLabel("Fjern steg \(n + 1)")
            }.card(10)
        }
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Skriv neste steg (valgfritt)", text: $step, axis: .vertical).lineLimit(1...5).padding(14).background(Color.card, in: RoundedRectangle(cornerRadius: 14))
            Button(action: addStep) { Image(systemName: "plus").font(.headline).foregroundStyle(Color.onBrand).frame(width: 48, height: 48).background(Color.brand, in: RoundedRectangle(cornerRadius: 14)) }.accessibilityLabel("Legg til steg")
        }
    }

    private func kind(_ i: Ingredient, _ k: Ingredient.Kind) { if let n = recipe.items.firstIndex(where: { $0.id == i.id }) { recipe.items[n].kind = k } }
    private func addStep() { let t = step.trimmingCharacters(in: .whitespacesAndNewlines); if !t.isEmpty { withAnimation { recipe.steps.append(t) }; step = "" } }
    private func save() {
        // Det som står igjen i feltene, skal ikke gå tapt.
        addStep(); if let i = Cookbook.item(typed) { recipe.items.append(i) }
        recipe.name = recipe.name.trimmingCharacters(in: .whitespaces).capitalizedFirst
        store.update { d in
            if let i = d.recipeList.firstIndex(where: { $0.id == recipe.id }) { d.recipeList[i] = recipe } else { var r = recipe; r.by = d.settings.myName; d.recipeList.append(r) }
        }
        Haptic.success(); dismiss()
    }
}
