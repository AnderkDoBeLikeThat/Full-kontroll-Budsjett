import SwiftUI

struct ProjectsView: View {
    @EnvironmentObject var store: Store
    @State private var creating = false
    @State private var showArchived = false
    var body: some View {
        NavigationStack(path: store.path(.projects)) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12, alignment: .top)], spacing: 12) {
                        ForEach(store.activeProjects) { p in NavigationLink(value: Route.project(p.id)) { ProjectTile(project: p) }.buttonStyle(.plain) }
                        Button { creating = true } label: {
                            VStack(spacing: 10) { Image(systemName: "plus").font(.title2.weight(.bold)); Text("Nytt prosjekt").font(.headline) }.foregroundStyle(Color.brand).frame(maxWidth: .infinity, minHeight: 166)
                                .background { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.brand.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }.contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                    let old = store.data.projects.filter(\.archived)
                    if !old.isEmpty {
                        DisclosureGroup("Avsluttede prosjekter (\(old.count))", isExpanded: $showArchived) {
                            RowCard(items: old) { p in NavigationLink(value: Route.project(p.id)) { ListRow(title: p.name, value: Fmt.kr(store.data.spent(project: p.id)), chevron: true) { Badge(symbol: p.symbol, color: .tint(p.color)) } }.buttonStyle(.plain) }.padding(.top, 8)
                        }.font(.headline).padding(.top, 8)
                    }
                }.padding(20)
            }.screen().navigationTitle("Prosjekter").routes()
                .sheet(isPresented: $creating) { ProjectEditor(project: nil).environmentObject(store) }
        }
    }
}

struct ProjectTile: View {
    @EnvironmentObject var store: Store
    var project: Project
    var body: some View {
        let spent = store.data.spent(project: project.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Badge(symbol: project.symbol, color: .tint(project.color), size: 44, solid: true); Spacer(minLength: 0)
                if project.isPrivate == true { Image(systemName: "lock.fill").font(.footnote.weight(.bold)).foregroundStyle(Color.soft).frame(width: 28, height: 28).background(Color.raised, in: Circle()).accessibilityLabel("Privat") }
            }
            Text(project.name).font(.headline).lineLimit(2).multilineTextAlignment(.leading).frame(maxWidth: .infinity, minHeight: 42, alignment: .topLeading)
            VStack(alignment: .leading, spacing: 6) {
                Text(Fmt.kr(spent, exact: false)).figure(20)
                if let b = project.budget, b > 0 { Meter(value: Double(spent) / Double(b), color: .tint(project.color), height: 6); Text("av \(Fmt.kr(b, exact: false))").font(.footnote).foregroundStyle(Color.soft) }
            }
        }.padding(16).frame(maxWidth: .infinity, minHeight: 166, alignment: .topLeading).surface(20).accessibilityElement(children: .combine)
    }
}

struct ProjectDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var id: UUID
    @State private var mode = 0
    @State private var editing = false
    @State private var share: ShareItem?
    @State private var working = false
    @State private var confirm = false
    @State private var budgeting = false

    var body: some View {
        ScrollView {
            if let p = store.data.project(id) {
                VStack(alignment: .leading, spacing: 14) {
                    head(p)
                    if !p.archived {
                        Button { store.scan = ScanRequest(source: .camera, project: id) } label: { Label("Ta bilde av kvittering", systemImage: "camera.fill") }.buttonStyle(PrimaryButton())
                        Button { store.scan = ScanRequest(project: id) } label: { Text("Bilde, PDF eller uten kvittering") }.font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 40)
                    }
                    Picker("Mappe", selection: $mode) { Text("Kvitteringer").tag(0); Text("Oversikt").tag(1) }.pickerStyle(.segmented)
                    let receipts = store.data.receipts.filter { $0.touches(id) }
                    let entries = store.data.entries.filter { $0.projectID == id }.sorted { $0.date > $1.date }
                    if mode == 0 {
                        if receipts.isEmpty && entries.isEmpty { Empty(symbol: "doc.text.image", title: "Ingen kvitteringer her ennå", text: "Alt du skanner inne i prosjektet, havner i mapper her.") }
                        if !receipts.isEmpty {
                            Folders(project: id)
                            Heading("Nyeste")
                            ReceiptRows(receipts: Array(receipts.sorted { $0.date > $1.date }.prefix(5)))
                        }
                        if !entries.isEmpty { Heading("Andre utgifter"); RowCard(items: entries) { EntryRow(entry: $0) } }
                    } else { ItemsList(period: nil, project: id, header: true) }
                }.padding(20)
            }
        }
        .screen().navigationBarTitleDisplayMode(.inline)
        .overlay { if working { ProgressView("Lager rapporten …").padding(24).surface() } }
        .toolbar { ToolbarItem(placement: .primaryAction) { Menu {
            Button { editing = true } label: { Label("Endre prosjektet", systemImage: "pencil") }
            Button { budgeting = true } label: { Label("Budsjett", systemImage: "gauge.with.needle.fill") }
            Button { report(true) } label: { Label("Rapport med bilder (PDF)", systemImage: "doc.richtext") }
            Button { report(false) } label: { Label("Rapport uten bilder (PDF)", systemImage: "doc.text") }
            Button { if let p = store.data.project(id), let u = Export.write(Export.lines(store.data, project: id), name: p.name + " varer") { share = ShareItem(url: u) } } label: { Label("Varer til Excel (CSV)", systemImage: "tablecells") }
            if id != store.data.everydayProjectID {
                Button { store.update { d in if let i = d.projects.firstIndex(where: { $0.id == id }) { d.projects[i].archived.toggle() } } } label: { Label(store.data.project(id)?.archived == true ? "Åpne igjen" : "Avslutt prosjektet", systemImage: "archivebox") }
                Button(role: .destructive) { confirm = true } label: { Label("Slett prosjektet", systemImage: "trash") }
            }
        } label: { Label("Mer", systemImage: "ellipsis.circle") } } }
        .sheet(isPresented: $editing) { ProjectEditor(project: store.data.project(id)).environmentObject(store) }
        .sheet(isPresented: $budgeting) { if let p = store.data.project(id) { ProjectBudget(project: p).environmentObject(store) } }
        .sheet(item: $share) { ShareSheet(url: $0.url) }
        .confirmationDialog("Slette prosjektet?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Slett prosjektet", role: .destructive) { dismiss(); remove() }
        } message: { Text("Kvitteringene slettes ikke. De flyttes til «\(store.data.project(store.everyday)?.name ?? "Dagligdags")»\(store.data.isPrivate(id) && store.household.isOn ? ", og blir synlige for husstanden" : "").") }
    }

    private func head(_ p: Project) -> some View {
        let spent = store.data.spent(project: id)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) { Badge(symbol: p.symbol, color: .tint(p.color), size: 50, solid: true); VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(.title2.weight(.bold))
                if p.isPrivate == true { Label("Privat", systemImage: "lock.fill").font(.subheadline).foregroundStyle(Color.soft) } else if store.household.isOn { Label("Felles", systemImage: "person.2.fill").font(.subheadline).foregroundStyle(Color.soft) }
            } }
            Text(Fmt.kr(spent)).figure(34)
            if let b = p.budget, b > 0 {
                Meter(value: Double(spent) / Double(b), color: .tint(p.color))
                Text(spent <= b ? "\(Fmt.kr(b - spent, exact: false)) igjen av \(Fmt.kr(b, exact: false))" : "\(Fmt.kr(spent - b, exact: false)) over budsjettet på \(Fmt.kr(b, exact: false))").font(.subheadline).foregroundStyle(spent <= b ? Color.soft : Color.bad)
            }
            Button { budgeting = true } label: { Label((p.budget ?? 0) > 0 ? "Endre budsjettet" : "Sett budsjett", systemImage: "gauge.with.needle.fill") }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 36)
            if !p.note.isEmpty { Text(p.note).font(.subheadline).foregroundStyle(Color.soft) }
        }.card(18)
    }

    private func report(_ images: Bool) {
        guard let p = store.data.project(id) else { return }
        working = true
        let d = store.data
        Task { let u = await Task.detached { ProjectReport.make(d, project: p, images: images) }.value; working = false; if let u { share = ShareItem(url: u) } else { store.say("Rapporten kunne ikke lages") } }
    }

    private func remove() {
        let home = store.everyday
        store.update { d in
            for i in d.receipts.indices {
                if d.receipts[i].projectID == id { d.receipts[i].projectID = home }
                for j in d.receipts[i].lines.indices where d.receipts[i].lines[j].projectID == id { d.receipts[i].lines[j].projectID = nil }
            }
            for i in d.entries.indices where d.entries[i].projectID == id { d.entries[i].projectID = nil }
            d.projects.removeAll { $0.id == id }
        }
    }
}

struct ProjectBudget: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var project: Project
    @State private var amount: Ore?
    init(project: Project) { self.project = project; _amount = State(initialValue: project.budget) }
    var body: some View {
        let spent = store.data.spent(project: project.id)
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    AmountField(title: "Budsjett", ore: $amount, big: true).card(20)
                    HStack { Text("Brukt til nå").foregroundStyle(Color.soft); Spacer(); Text(Fmt.kr(spent)).fontWeight(.semibold).monospacedDigit() }.card()
                    if let a = amount, a > 0 {
                        HStack { Text(a >= spent ? "Igjen" : "Over budsjettet").foregroundStyle(Color.soft); Spacer(); Text(Fmt.kr(abs(a - spent))).fontWeight(.semibold).monospacedDigit().foregroundStyle(a >= spent ? Color.good : Color.bad) }.card()
                    }
                    if (project.budget ?? 0) > 0 { Button("Fjern budsjettet", role: .destructive) { save(nil) }.frame(minHeight: 44).foregroundStyle(Color.bad) }
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle("Budsjett for \(project.name)").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Lagre") { save(amount) }.disabled((amount ?? 0) <= 0) }
                }
        }.presentationDetents([.medium, .large])
    }
    private func save(_ v: Ore?) {
        store.update { d in if let i = d.projects.firstIndex(where: { $0.id == project.id }) { d.projects[i].budget = v } }
        Haptic.success(); dismiss()
    }
}

struct ProjectEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var project: Project
    private let isNew: Bool
    init(project: Project?) { isNew = project == nil; _project = State(initialValue: project ?? Project(name: "", symbol: "hammer.fill", color: 1)) }
    private let ideas = [("Oppussing av soverom", "bed.double.fill", 6), ("Oppussing av kjeller", "stairs", 1), ("Nytt bad", "shower.fill", 9), ("Hage og terrasse", "leaf.fill", 10), ("Ferie", "airplane", 4), ("Bil", "car.fill", 2)]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TextField("Navn på prosjektet", text: $project.name).font(.title3.weight(.semibold)).card()
                    if isNew && project.name.isEmpty { Flow { ForEach(ideas, id: \.0) { i in Button { project.name = i.0; project.symbol = i.1; project.color = i.2 } label: { Chip(text: i.0, symbol: i.1) }.buttonStyle(.plain) } } }
                    FieldRow(label: "Budsjett (valgfritt)") { AmountField(title: "Budsjett", ore: $project.budget) }.padding(.horizontal, 16).surface()
                    SharingChoice(isPrivate: Binding(get: { project.isPrivate == true }, set: { project.isPrivate = $0 ? true : nil }), blocked: isNew ? nil : store.whyNotPrivate(project.id))
                    TextField("Notat (valgfritt)", text: $project.note, axis: .vertical).lineLimit(1...4).card()
                    SymbolColorPicker(symbol: $project.symbol, color: $project.color).card()
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle(isNew ? "Nytt prosjekt" : "Endre prosjekt").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button(isNew ? "Opprett" : "Lagre") {
                        if project.budget == 0 { project.budget = nil }
                        store.update { d in if let i = d.projects.firstIndex(where: { $0.id == project.id }) { d.projects[i] = project } else { d.projects.append(project) } }; Haptic.success(); dismiss()
                    }.disabled(project.name.trimmingCharacters(in: .whitespaces).isEmpty) }
                }
        }
    }
}

/// Valget mellom felles og privat for ett prosjekt.
struct SharingChoice: View {
    @Binding var isPrivate: Bool
    var blocked: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Hvem kan se prosjektet?").font(.headline)
            Picker("Hvem kan se prosjektet?", selection: $isPrivate) { Label("Felles", systemImage: "person.2.fill").tag(false); Label("Privat", systemImage: "lock.fill").tag(true) }.pickerStyle(.segmented).disabled(blocked != nil && !isPrivate)
            Text(blocked != nil && !isPrivate ? blocked! : isPrivate ? "Bare du ser prosjektet og det som ligger i det. Det lagres bare på denne telefonen." : "Alle i husstanden ser prosjektet og kvitteringene i det.").font(.footnote).foregroundStyle(Color.soft)
        }.frame(maxWidth: .infinity, alignment: .leading).card()
    }
}

/// Alle prosjektene med en bryter for felles eller privat.
struct SharingList: View {
    @EnvironmentObject var store: Store
    @State private var asking: Project?
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading("Hva skal være felles?")
            RowCard(items: store.activeProjects) { p in
                let fixed = p.id == store.data.everydayProjectID
                Toggle(isOn: Binding(get: { p.isPrivate != true }, set: { on in
                    if on { store.setPrivate(p.id, false) }
                    else if store.whyNotPrivate(p.id) == nil, store.household.isOn { asking = p }
                    else { store.setPrivate(p.id, true) }
                })) {
                    HStack(spacing: 12) {
                        Badge(symbol: p.symbol, color: .tint(p.color), size: 38)
                        VStack(alignment: .leading, spacing: 2) { Text(p.name).font(.headline); Text(fixed ? "Alltid felles" : p.isPrivate == true ? "Privat, bare du ser det" : "Felles").font(.subheadline).foregroundStyle(Color.soft) }
                    }
                }.tint(.brand).disabled(fixed).frame(minHeight: 48)
            }
            Text("Kvitteringer følger prosjektet de ligger i. Private prosjekter lagres bare på denne telefonen.").font(.footnote).foregroundStyle(Color.soft)
        }
        .confirmationDialog("Gjøre «\(asking?.name ?? "")» privat?", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }), titleVisibility: .visible, presenting: asking) { p in
            Button("Gjør privat") { store.setPrivate(p.id, true) }
        } message: { _ in Text("Prosjektet og kvitteringene i det forsvinner fra telefonene til de andre. Du beholder alt.") }
    }
}
