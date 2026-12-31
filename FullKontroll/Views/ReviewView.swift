import SwiftUI

/// Kontroll før lagring. Først spørsmålene appen er i tvil om, så resten.
struct ReviewView: View {
    @EnvironmentObject var store: Store
    @State var draft: Draft
    var left: Int
    var done: (Draft?) -> Void
    @State private var editing: ReceiptLine?
    @State private var showImage = false
    @State private var confirmDiscard = false
    @State private var hadDoubts = false

    private var r: Receipt { draft.receipt }
    private var diff: Ore { r.total - r.lineSum }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                status
                ForEach(draft.doubts) { d in
                    DoubtCard(doubt: d, draft: draft) { answer(d, $0) }.transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                if let other = store.data.duplicate(of: r) {
                    notice("Denne ligner på en du har fra før", "\(other.store), \(Fmt.date(other.date)), \(Fmt.kr(other.total)).", "doc.on.doc.fill")
                } else if let e = store.data.matchingEntry(for: r) {
                    notice("Betalingen kan være ført allerede", "«\(e.title)» på \(Fmt.kr(e.amount)), \(Fmt.date(e.date)).", "doc.on.doc.fill")
                }
                ReceiptFields(receipt: $draft.receipt)
                HStack {
                    Heading(r.lines.isEmpty ? "Varer" : "\(r.lines.count) \(r.lines.count == 1 ? "vare" : "varer")")
                    if !draft.images.isEmpty { Button { showImage = true } label: { Label("Se bildet", systemImage: "photo") }.font(.subheadline.weight(.semibold)).padding(.top, 10) }
                }
                LineList(lines: r.lines, type: r.storeType, doubtful: doubtful) { editing = $0 }
                Button { editing = ReceiptLine(raw: "", name: "", total: max(0, diff)) } label: { Label("Legg til vare", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true))
                if !r.lines.isEmpty && !r.balances {
                    Text(diff > 0 ? "Varene er \(Fmt.kr(diff)) lavere enn summen." : "Varene er \(Fmt.kr(-diff)) høyere enn summen.").font(.subheadline).foregroundStyle(Color.warn)
                }
            }.padding(20)
        }
        .hideKeyboardOnScroll()
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                Button(draft.doubts.isEmpty ? "Lagre" : "Lagre uten å svare på \(draft.doubts.count == 1 ? "spørsmålet" : "\(draft.doubts.count) spørsmål")") { done(draft) }
                    .buttonStyle(PrimaryButton(quiet: !draft.doubts.isEmpty)).disabled(r.total <= 0)
                if left > 1 { Text("\(left - 1) kvitteringer igjen").font(.footnote).foregroundStyle(Color.soft) }
            }.padding(.horizontal, 20).padding(.vertical, 10).background(Color.paper)
        }
        .navigationTitle(r.kind == .invoice ? "Faktura" : "Kvittering").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .primaryAction) { Button("Forkast", role: .destructive) { confirmDiscard = true } } }
        .confirmationDialog("Forkaste kvitteringen?", isPresented: $confirmDiscard, titleVisibility: .visible) { Button("Forkast", role: .destructive) { done(nil) } }
        .sheet(item: $editing) { l in
            LineEditor(line: l, image: image(l), projectID: r.projectID, store: r.store, type: r.storeType) { apply($0, original: l) } delete: {
                draft.receipt.lines.removeAll { $0.id == l.id }; clear(l.id)
            }.environmentObject(store)
        }
        .fullScreenCover(isPresented: $showImage) { ImageViewer(images: draft.images) }
        .onAppear { hadDoubts = !draft.doubts.isEmpty }
    }

    private var status: some View {
        HStack(spacing: 14) {
            Image(systemName: draft.doubts.isEmpty ? "checkmark.seal.fill" : "questionmark.circle.fill").font(.system(size: 30)).foregroundStyle(draft.doubts.isEmpty ? Color.good : Color.warn)
            VStack(alignment: .leading, spacing: 2) {
                Text(draft.doubts.isEmpty ? (hadDoubts ? "Takk, da er alt avklart" : draft.proven ? "Alt stemmer" : "Klar til å lagres") : "Jeg vil dobbeltsjekke litt med deg").font(.headline)
                Text(draft.proven ? "Lest \(draft.passes) ganger. Varene blir nøyaktig \(Fmt.kr(r.total))." : "Lest \(draft.passes) ganger.").font(.subheadline).foregroundStyle(Color.soft)
            }
        }.card()
    }

    private func notice(_ t: String, _ d: String, _ s: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: s).foregroundStyle(Color.warn)
            VStack(alignment: .leading, spacing: 2) { Text(t).font(.subheadline.weight(.semibold)); Text(d).font(.subheadline).foregroundStyle(Color.soft) }
        }.card()
    }

    private var doubtful: Set<UUID> {
        Set(draft.doubts.compactMap { switch $0.field { case .amount(let i), .quantity(let i), .name(let i): return i; default: return nil } })
    }

    private func image(_ l: ReceiptLine) -> UIImage? {
        guard let b = l.box, draft.images.indices.contains(l.page) else { return nil }
        return draft.images[l.page].crop(b, padding: 0.5)
    }

    private func clear(_ id: UUID) {
        withAnimation {
            draft.doubts.removeAll { switch $0.field { case .amount(let i), .quantity(let i), .name(let i): return i == id; default: return false } }
            settle()
        }
    }

    private func apply(_ l: ReceiptLine, original: ReceiptLine) {
        if let i = draft.receipt.lines.firstIndex(where: { $0.id == l.id }) { draft.receipt.lines[i] = l } else { draft.receipt.lines.append(l) }
        clear(l.id)
    }

    /// Når regnestykket går opp, trengs ikke spørsmålene om beløp lenger.
    private func settle() {
        guard draft.receipt.balances else { return }
        draft.doubts.removeAll { switch $0.field { case .missing, .total, .amount: return true; default: return false } }
    }

    private func answer(_ d: Doubt, _ a: DoubtCard.Answer) {
        withAnimation {
            switch (d.field, a) {
            case (.store, .text(let s)):
                draft.receipt.store = s
                if let t = Stores.type(of: s) { draft.receipt.storeType = t; draft.receipt.categoryID = t.defaultCategory }
            case (.date, .date(let v)): draft.receipt.date = Fmt.calendar.date(bySettingHour: 12, minute: 0, second: 0, of: v) ?? v
            case (.total, .amount(let v)): draft.receipt.total = v
            case (.amount(let id), .amount(let v)): edit(id) { $0.total = v }
            case (.quantity(let id), .quantity(let v)): edit(id) { $0.quantity = v }
            case (.name(let id), .text(let v)): edit(id) { $0.name = v }
            case (.missing, .text(let name)):
                // Appen vet både navnet og hva som mangler på summen.
                var line = ReceiptLine(raw: name, name: name, total: max(0, diff)); line.quantity = 1
                draft.receipt.lines.append(line)
            case (.missing, .addLine): editing = ReceiptLine(raw: "", name: "", total: max(0, diff)); return
            default: break
            }
            draft.doubts.removeAll { $0.id == d.id }
            settle()
        }
        Haptic.tap()
    }

    private func edit(_ id: UUID, _ f: (inout ReceiptLine) -> Void) {
        if let i = draft.receipt.lines.firstIndex(where: { $0.id == id }) { f(&draft.receipt.lines[i]) }
    }
}

/// Ett spørsmål, med utsnittet av bildet det gjelder.
struct DoubtCard: View {
    enum Answer { case text(String), amount(Ore), date(Date), quantity(Double), addLine, fine }
    var doubt: Doubt
    var draft: Draft
    var answer: (Answer) -> Void
    @State private var own = false
    @State private var text = ""
    @State private var ore: Ore?
    @State private var day = Date()

    private var line: ReceiptLine? {
        switch doubt.field { case .amount(let i), .quantity(let i), .name(let i): return draft.receipt.lines.first { $0.id == i }; default: return nil }
    }
    private var cropped: UIImage? {
        if let l = line, let b = l.box, draft.images.indices.contains(l.page) { return draft.images[l.page].crop(b, padding: 0.6) }
        if doubt.field == .store || doubt.field == .date { return draft.images.first?.crop(Box(x: 0.02, y: 0, w: 0.96, h: 0.2)) }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(doubt.question).font(.headline).fixedSize(horizontal: false, vertical: true)
            if let cropped {
                Image(uiImage: cropped).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 150).background(Color.raised)
                    .clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityLabel("Utsnitt av kvitteringen")
            }
            Flow {
                ForEach(doubt.amounts, id: \.self) { v in choice(Fmt.kr(v)) { answer(.amount(v)) } }
                ForEach(doubt.dates, id: \.self) { v in choice(Fmt.date(v)) { answer(.date(v)) } }
                ForEach(doubt.names, id: \.self) { v in choice(doubt.field == .missing ? "\(v), \(Fmt.kr(draft.receipt.total - draft.receipt.lineSum))" : v) { answer(.text(v)) } }
                ForEach(doubt.quantities, id: \.self) { v in choice(Fmt.number(v)) { answer(.quantity(v)) } }
                if doubt.field == .missing {
                    if draft.receipt.lineSum < draft.receipt.total { choice(doubt.names.isEmpty ? "Legg til varen" : "En annen vare") { answer(.addLine) } }
                    choice("Det er greit") { answer(.fine) }
                } else if !own { choice("Noe annet") { own = true } }
            }
            if own || (doubt.amounts.isEmpty && doubt.dates.isEmpty && doubt.names.isEmpty && doubt.quantities.isEmpty && doubt.field != .missing) { input }
        }
        .card().overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.warn.opacity(0.55), lineWidth: 1.5) }
        .onAppear { day = draft.receipt.date }
    }

    private func choice(_ t: String, _ f: @escaping () -> Void) -> some View { Button(action: f) { Chip(text: t).frame(minHeight: 44) }.buttonStyle(.plain) }

    @ViewBuilder private var input: some View {
        HStack(spacing: 10) {
            switch doubt.field {
            case .store, .name: TextField("Skriv her", text: $text).textFieldStyle(.roundedBorder).submitLabel(.done).onSubmit(send)
            case .date: DatePicker("Dato", selection: $day, in: ...Date().addingTimeInterval(86400), displayedComponents: .date).labelsHidden(); Spacer()
            case .quantity: TextField("Antall", text: $text).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
            default: AmountField(title: "Beløp", ore: $ore).padding(.horizontal, 10).frame(minHeight: 40).background(Color.raised, in: RoundedRectangle(cornerRadius: 10))
            }
            Button("Bruk", action: send).font(.headline).frame(minWidth: 56, minHeight: 44)
        }
    }

    private func send() {
        switch doubt.field {
        case .store, .name: let t = text.trimmingCharacters(in: .whitespaces); if !t.isEmpty { answer(.text(t)) }
        case .date: answer(.date(day))
        case .quantity: if let q = Fmt.parseNumber(text), q > 0 { answer(.quantity(q)) }
        default: if let ore { answer(.amount(ore)) }
        }
    }
}

/// Butikk, dato, sum og plassering. Brukes både før lagring og ved endring.
struct ReceiptFields: View {
    @EnvironmentObject var store: Store
    @Binding var receipt: Receipt

    var body: some View {
        VStack(spacing: 0) {
            FieldRow(label: "Butikk") {
                TextField("Navn", text: $receipt.store).multilineTextAlignment(.trailing).font(.body.weight(.semibold)).submitLabel(.done)
                    .onChange(of: receipt.store) { _, s in if let t = Stores.all.first(where: { $0.name.lowercased() == s.lowercased() })?.type { receipt.storeType = t; receipt.categoryID = t.defaultCategory } }
            }
            line
            FieldRow(label: "Dato") { DatePicker("Dato", selection: $receipt.date, displayedComponents: .date).labelsHidden() }
            line
            FieldRow(label: "Sum") { AmountField(title: "Sum", ore: Binding(get: { receipt.total }, set: { receipt.total = $0 ?? 0 })) }
            line
            FieldRow(label: "Prosjekt") {
                Picker("Prosjekt", selection: $receipt.projectID) { ForEach(store.data.projects.filter { !$0.archived || $0.id == receipt.projectID }) { Text($0.label).tag($0.id) } }.labelsHidden()
            }
            line
            FieldRow(label: "Hovedmappe") {
                Picker("Hovedmappe", selection: $receipt.storeType) { ForEach(StoreType.allCases) { Text($0.title).tag($0) } }.labelsHidden()
            }
            line
            FieldRow(label: "Kategori") {
                Picker("Kategori", selection: $receipt.categoryID) { ForEach(store.data.categories.filter { !$0.isIncome }) { Text($0.name).tag($0.id) } }.labelsHidden()
            }
            if receipt.kind == .invoice { invoice }
        }.padding(.horizontal, 16).padding(.vertical, 4).surface()
    }

    private var line: some View { Divider().overlay(Color.line) }
    private var info: Binding<InvoiceInfo> { Binding(get: { receipt.invoice ?? InvoiceInfo() }, set: { receipt.invoice = $0 }) }

    @ViewBuilder private var invoice: some View {
        line
        FieldRow(label: "Forfall") { DatePicker("Forfall", selection: Binding(get: { info.wrappedValue.due ?? receipt.date }, set: { info.wrappedValue.due = $0 }), displayedComponents: .date).labelsHidden() }
        line
        FieldRow(label: "KID") { TextField("Ingen", text: Binding(get: { info.wrappedValue.kid ?? "" }, set: { info.wrappedValue.kid = $0.isEmpty ? nil : $0 })).multilineTextAlignment(.trailing).keyboardType(.numberPad) }
        line
        FieldRow(label: "Kontonummer") { TextField("Ingen", text: Binding(get: { info.wrappedValue.account ?? "" }, set: { info.wrappedValue.account = $0.isEmpty ? nil : $0 })).multilineTextAlignment(.trailing).keyboardType(.numbersAndPunctuation) }
        line
        Toggle("Betalt", isOn: info.paid).frame(minHeight: 46).foregroundStyle(Color.soft)
    }
}

/// Lesbar vareliste.
struct LineList: View {
    @EnvironmentObject var store: Store
    var lines: [ReceiptLine]
    var type: StoreType = .annet
    var doubtful: Set<UUID> = []
    var selected: UUID?
    /// Like linjer vises som én vare. Ikke når linjene skal endres hver for seg.
    var grouped = false
    var tap: (ReceiptLine) -> Void

    var body: some View {
        if !lines.isEmpty {
            let twins = ReceiptLine.grouped(lines)
            let shown = grouped ? twins.map(\.line) : lines
            VStack(spacing: 0) {
                ForEach(shown) { l in
                    Button { tap(l) } label: { row(l, twins) }.buttonStyle(.plain)
                    if l.id != shown.last?.id { Divider().overlay(Color.line) }
                }
            }.padding(.vertical, 5).surface().clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    /// «Står på 2 linjer» eller «linje 1 av 2», så det ikke ser ut som en feil.
    private func twin(_ l: ReceiptLine, _ twins: [(line: ReceiptLine, count: Int)]) -> String? {
        if grouped { return twins.first { $0.line.id == l.id }.flatMap { $0.count > 1 ? "står på \($0.count) linjer" : nil } }
        for t in twins where t.count > 1 {
            let all = lines.filter { ReceiptLine.grouped([t.line, $0]).count == 1 || $0.id == t.line.id }
            if let i = all.firstIndex(where: { $0.id == l.id }) { return "linje \(i + 1) av \(all.count) med samme vare" }
        }
        return nil
    }

    private func row(_ l: ReceiptLine, _ twins: [(line: ReceiptLine, count: Int)]) -> some View {
        let p = store.data.product(l.productID)
        let group = l.isDeposit ? Catalog.depositGroup : l.group ?? p?.group ?? store.data.guessGroup(l.name, type)
        var note: [String] = []
        if l.quantity != 1 || l.unit != "stk" { note.append(Fmt.qty(l.quantity, l.unit) + (l.hasPrice ? " à " + Fmt.kr(l.unitPrice) : "")) }
        if let t = twin(l, twins) { note.append(t) }
        if l.discount > 0 { note.append("rabatt " + Fmt.kr(l.discount)) }
        if l.estimated == true { note.append("pris fra forrige kjøp") }
        if !l.isDeposit && l.total >= 0 { note.append(group) }
        if let o = l.projectID, let pr = store.data.project(o) { note.append(pr.name) }
        // Er varen funnet hos butikken, vises det ekte navnet. Teksten fra kvitteringen står under.
        let real = p?.link != nil && !l.raw.isEmpty ? p?.name : nil
        if let real, real != l.name { note.append("«\(l.name)» på kvitteringen") }
        let subtitle = note.joined(separator: ", ")
        return HStack(spacing: 0) {
            ListRow(title: real ?? l.name, subtitle: subtitle, value: l.hasPrice ? Fmt.kr(l.total) : "Ukjent pris", valueColor: l.hasPrice ? .ink : .soft) {
                EmojiBadge(emoji: Catalog.info(group).emoji)
            }
            if doubtful.contains(l.id) { Image(systemName: "questionmark.circle.fill").foregroundStyle(Color.warn).padding(.leading, 8).accessibilityLabel("Usikker") }
        }.padding(.horizontal, 14).padding(.vertical, 8).background(selected == l.id ? Color.brand.opacity(0.14) : .clear)
    }
}

struct LineEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var line: ReceiptLine
    var image: UIImage?
    var projectID: UUID
    var store_: String
    var type: StoreType
    var save: (ReceiptLine) -> Void
    var delete: () -> Void
    @State private var qty = ""
    @State private var price: Ore?
    private let isNew: Bool

    init(line: ReceiptLine, image: UIImage?, projectID: UUID, store: String, type: StoreType, save: @escaping (ReceiptLine) -> Void, delete: @escaping () -> Void) {
        _line = State(initialValue: line); self.image = image; self.projectID = projectID; store_ = store; self.type = type; self.save = save; self.delete = delete
        isNew = line.name.isEmpty
        _qty = State(initialValue: Fmt.number(line.quantity)); _price = State(initialValue: line.hasPrice ? line.total : nil)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let image { Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 130).clipShape(RoundedRectangle(cornerRadius: 12)).accessibilityLabel("Utsnitt av kvitteringen") }
                    VStack(spacing: 0) {
                        FieldRow(label: "Vare") { TextField("Navn", text: $line.name).multilineTextAlignment(.trailing).font(.body.weight(.semibold)) }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Mengde") {
                            TextField("1", text: $qty).keyboardType(.decimalPad).multilineTextAlignment(.trailing).font(.body.weight(.semibold)).frame(maxWidth: 90)
                            Picker("Enhet", selection: $line.unit) { ForEach(units, id: \.self) { Text($0).tag($0) } }.labelsHidden()
                        }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Gruppe") {
                            NavigationLink { GroupList(group: Binding(get: { group }, set: { line.group = $0 })) } label: {
                                HStack(spacing: 6) { Text(Catalog.info(group).emoji); Text(group).fontWeight(.semibold).lineLimit(1); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)) }
                            }
                        }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Pris til sammen") { AmountField(title: "Pris til sammen", ore: $price) }
                        Divider().overlay(Color.line)
                        FieldRow(label: "Prosjekt") {
                            Picker("Prosjekt", selection: Binding(get: { line.projectID ?? projectID }, set: { line.projectID = $0 == projectID ? nil : $0 })) {
                                ForEach(store.activeProjects) { Text($0.label).tag($0.id) }
                            }.labelsHidden()
                        }
                    }.padding(.horizontal, 16).padding(.vertical, 4).surface()
                    if isNew || line.name.count >= 2 { suggestions }
                    Text("La prisen stå tom hvis du ikke vet hva varen kostet.").font(.footnote).foregroundStyle(Color.soft)
                    if !isNew { Button("Slett varen", role: .destructive) { delete(); dismiss() }.frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(Color.bad) }
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle(isNew ? "Ny vare" : "Endre vare").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Ferdig", action: finish).disabled(line.name.trimmingCharacters(in: .whitespaces).isEmpty) }
            }
        }.presentationDetents([.large])
    }

    private var group: String { line.group ?? store.data.product(line.productID)?.group ?? store.data.guessGroup(line.name, type) }
    private var units: [String] { let u = ["stk", "kg", "l", "m", "m²", "pk", "rull", "sekk", "pose", "boks", "plate", "sett", "timer", "kWh"]; return u.contains(line.unit) ? u : [line.unit] + u }

    @ViewBuilder private var suggestions: some View {
        let list = QuickEntry.suggestions(line.name, data: store.data, limit: 5).filter { $0.name != line.name }
        if !list.isEmpty {
            Text("Kjøpt før").font(.subheadline.weight(.semibold)).foregroundStyle(Color.soft)
            Flow {
                ForEach(list) { p in
                    Button {
                        line.name = p.name; line.productID = p.id
                        if isNew || price == nil {
                            var l = line; l.quantity = Fmt.parseNumber(qty) ?? 1
                            QuickEntry.fill(&l, data: store.data, store: store_)
                            if l.hasPrice { price = l.total; line.unit = l.unit; line.estimated = true }
                        }
                    } label: { Chip(text: p.name) }.buttonStyle(.plain)
                }
            }
        }
    }

    private func finish() {
        line.name = line.name.trimmingCharacters(in: .whitespaces)
        if line.raw.isEmpty { line.raw = line.name }
        if let q = Fmt.parseNumber(qty), q > 0 { line.quantity = q }
        if let price { if price != line.total { line.estimated = nil }; line.total = price; line.priceUnknown = nil } else { line.total = 0; line.priceUnknown = true; line.estimated = nil }
        save(line); dismiss()
    }
}

/// Alle varegruppene, med søk.
struct GroupList: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @Binding var group: String
    @State private var query = ""
    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let hit = q.isEmpty ? nil : Catalog.classify(q)
        List {
            let own = store.data.customGroups.filter { q.isEmpty || $0.lowercased().contains(q) }
            if !own.isEmpty { Section("Egne grupper") { ForEach(own, id: \.self) { pick($0, "📦") } } }
            ForEach(Catalog.departments.filter { $0 != "Annet" }, id: \.self) { d in
                let g = Catalog.groups.filter { $0.department == d && (q.isEmpty || $0.name.lowercased().contains(q) || d.lowercased().contains(q) || $0.name == hit) }
                if !g.isEmpty { Section(d) { ForEach(g) { pick($0.name, $0.emoji) } } }
            }
        }.searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hva slags vare er det?").navigationTitle("Velg gruppe").navigationBarTitleDisplayMode(.inline)
    }
    private func pick(_ g: String, _ e: String) -> some View {
        Button { group = g; dismiss() } label: { HStack { Text(e); Text(g).foregroundStyle(Color.ink); Spacer(); if group == g { Image(systemName: "checkmark").foregroundStyle(Color.brand) } } }
    }
}

/// Bilde i full skjerm med zoom.
struct ImageViewer: View {
    var images: [UIImage]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        TabView {
            ForEach(images.indices, id: \.self) { i in ZoomImage(image: images[i], focus: nil).ignoresSafeArea().accessibilityLabel("Side \(i + 1)") }
        }.tabViewStyle(.page).background(Color.black.ignoresSafeArea())
            .overlay(alignment: .topTrailing) {
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundStyle(.white).frame(width: 44, height: 44).background(.black.opacity(0.55), in: Circle()) }.padding().accessibilityLabel("Lukk")
            }
    }
}

/// Zoombart bilde som kan flytte seg til og markere en vare.
struct ZoomImage: UIViewRepresentable {
    var image: UIImage
    var focus: Box?

    final class View: UIScrollView, UIScrollViewDelegate {
        let picture = UIImageView(), mark = CAShapeLayer()
        var focus: Box?
        private var last = CGSize.zero
        init() {
            super.init(frame: .zero)
            delegate = self; maximumZoomScale = 8; minimumZoomScale = 1; showsVerticalScrollIndicator = false; showsHorizontalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            picture.isUserInteractionEnabled = true; addSubview(picture)
            mark.fillColor = UIColor(red: 1, green: 0.8, blue: 0.1, alpha: 0.32).cgColor; mark.strokeColor = UIColor(red: 0.85, green: 0.55, blue: 0, alpha: 1).cgColor; mark.lineWidth = 1.2
            picture.layer.addSublayer(mark)
            let t = UITapGestureRecognizer(target: self, action: #selector(toggle)); t.numberOfTapsRequired = 2; addGestureRecognizer(t)
        }
        required init?(coder: NSCoder) { nil }
        @objc private func toggle(_ g: UITapGestureRecognizer) {
            if zoomScale > 1.05 { setZoomScale(1, animated: true) } else {
                let p = g.location(in: picture), s = CGSize(width: bounds.width / 3, height: bounds.height / 3)
                zoom(to: CGRect(x: p.x - s.width / 2, y: p.y - s.height / 2, width: s.width, height: s.height), animated: true)
            }
        }
        func viewForZooming(in s: UIScrollView) -> UIView? { picture }
        func scrollViewDidZoom(_ s: UIScrollView) { center() }
        private func center() {
            contentInset = UIEdgeInsets(top: max(0, (bounds.height - picture.frame.height) / 2), left: max(0, (bounds.width - picture.frame.width) / 2), bottom: 0, right: 0)
        }
        override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.size != last, let i = picture.image, bounds.width > 0, bounds.height > 0 else { return }
            last = bounds.size
            zoomScale = 1
            // Høye kvitteringer fyller bredden, så teksten er lesbar med en gang.
            let k = min(bounds.width / i.size.width, max(bounds.height / i.size.height, bounds.width * 0.92 / i.size.width))
            picture.frame = CGRect(x: 0, y: 0, width: i.size.width * k, height: i.size.height * k)
            contentSize = picture.frame.size
            center(); show(animated: false)
        }
        func show(animated: Bool) {
            CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
            guard let b = focus, picture.bounds.width > 0 else { mark.path = nil; return }
            let w = picture.bounds.width, h = picture.bounds.height
            let r = CGRect(x: b.x * w, y: b.y * h, width: b.w * w, height: b.h * h).insetBy(dx: -5, dy: -3)
            mark.path = UIBezierPath(roundedRect: r, cornerRadius: 4).cgPath
            let tall = max(r.height * 5, r.width * bounds.height / max(bounds.width, 1) * 1.05)
            zoom(to: CGRect(x: r.minX - 4, y: r.midY - tall / 2, width: r.width + 8, height: tall), animated: animated)
        }
    }

    func makeUIView(context: Context) -> View { let v = View(); v.picture.image = image; v.focus = focus; return v }
    func updateUIView(_ v: View, context: Context) {
        if v.picture.image !== image { v.picture.image = image; v.setNeedsLayout() }
        if v.focus != focus { v.focus = focus; if focus == nil { v.setZoomScale(1, animated: true) }; v.show(animated: !UIAccessibility.isReduceMotionEnabled) }
    }
}
