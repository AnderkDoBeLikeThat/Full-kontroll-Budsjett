import SwiftUI

/// Lønnsslipper, samlet per år.
struct PayslipsView: View {
    @EnvironmentObject var store: Store
    @State private var editing: PayslipDraft?
    private struct Year: Identifiable { var id: Int; var slips: [Entry] }

    var body: some View {
        let years = Dictionary(grouping: store.data.payslips) { Fmt.calendar.component(.year, from: $0.date) }.map { Year(id: $0.key, slips: $0.value) }.sorted { $0.id > $1.id }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if years.isEmpty { Empty(symbol: "banknote", title: "Ingen lønnsslipper ennå", text: "Ta bilde av lønnsslippen eller velg PDF-en, så fyller appen ut lønnen for deg.") }
                ForEach(years) { y in
                    let net = y.slips.reduce(0) { $0 + $1.amount }, gross = y.slips.reduce(0) { $0 + ($1.payslip?.gross ?? 0) }, tax = y.slips.reduce(0) { $0 + ($1.payslip?.tax ?? 0) }
                    Heading(String(y.id))
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) { Text("Utbetalt").font(.subheadline).foregroundStyle(Color.soft); Text(Fmt.kr(net, exact: false)).figure(32) }
                        if gross > 0 {
                            HStack { small("Før skatt", Fmt.kr(gross, exact: false)); Spacer(); small("Skatt", Fmt.kr(tax, exact: false)); Spacer(); small("Skatt i prosent", Fmt.number(Double(tax) / Double(gross) * 100, decimals: 1) + " %") }
                        }
                    }.card(18)
                    RowCard(items: y.slips) { e in
                        Button { editing = PayslipDraft(entry: e) } label: {
                            ListRow(title: Fmt.month(e.date).capitalizedFirst, subtitle: e.payslip?.employer, value: Fmt.kr(e.amount), valueNote: Fmt.dayMonth(e.date), chevron: true) { Badge(symbol: "banknote.fill", color: .good) }
                        }.buttonStyle(.plain)
                    }
                }
                Button { store.scan = ScanRequest(source: .payslip) } label: { Label("Legg til lønnsslipp", systemImage: "plus") }.buttonStyle(PrimaryButton())
            }.padding(20)
        }.screen().navigationTitle("Lønn").navigationBarTitleDisplayMode(.large)
            .sheet(item: $editing) { d in NavigationStack { PayslipForm(draft: d) { editing = nil }.toolbar { ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { editing = nil } } } }.environmentObject(store) }
    }
    private func small(_ t: String, _ v: String) -> some View { VStack(alignment: .leading, spacing: 2) { Text(t).font(.footnote).foregroundStyle(Color.soft); Text(v).font(.body.weight(.semibold)).monospacedDigit() }.accessibilityElement(children: .combine) }
}

struct PayslipDraft: Identifiable {
    let id = UUID()
    var entry: Entry
    var images: [UIImage] = []
    var unsure: Set<String> = []
    var isNew = false

    init(entry: Entry) { self.entry = entry }
    init(parsed p: ParsedPayslip, images: [UIImage], employer: String?) {
        entry = Entry(title: "Lønn", amount: p.net ?? 0, isIncome: true, categoryID: "lonn", date: p.date ?? Date(),
                      payslip: Payslip(employer: p.employer ?? employer ?? "", gross: p.gross, tax: p.tax))
        self.images = images; isNew = true
        unsure = images.isEmpty ? [] : p.unsure
        if entry.payslip?.employer.isEmpty == false { unsure.remove("employer") }
    }
}

/// Kontroll av lønnsslippen før den føres som inntekt.
struct PayslipForm: View {
    @EnvironmentObject var store: Store
    @State var draft: PayslipDraft
    var done: () -> Void
    @State private var net: Ore?
    @State private var gross: Ore?
    @State private var tax: Ore?
    @State private var employer: String
    @State private var keepImage = true
    @State private var showImage = false

    init(draft: PayslipDraft, done: @escaping () -> Void) {
        _draft = State(initialValue: draft); self.done = done
        let s = draft.entry.payslip ?? Payslip()
        _net = State(initialValue: draft.entry.amount > 0 ? draft.entry.amount : nil)
        _gross = State(initialValue: s.gross); _tax = State(initialValue: s.tax); _employer = State(initialValue: s.employer)
    }

    private var images: [UIImage] { draft.images.isEmpty ? (draft.entry.payslip?.pages ?? []).compactMap { Storage.image($0) } : draft.images }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if draft.isNew && !draft.images.isEmpty {
                    let ok = draft.unsure.isEmpty
                    HStack(spacing: 14) {
                        Image(systemName: ok ? "checkmark.seal.fill" : "questionmark.circle.fill").font(.system(size: 30)).foregroundStyle(ok ? Color.good : Color.warn)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ok ? "Lønnsslippen er lest" : "Se over det som er merket").font(.headline)
                            Text(ok ? "Kontroller tallene før du lagrer." : "Jeg er ikke sikker på alt.").font(.subheadline).foregroundStyle(Color.soft)
                        }
                    }.card()
                }
                VStack(spacing: 6) {
                    HStack(spacing: 6) { Text("Utbetalt til deg").font(.subheadline).foregroundStyle(Color.soft); mark("net") }
                    AmountField(title: "Utbetalt", ore: $net, big: true)
                }.card(20)
                VStack(spacing: 0) {
                    FieldRow(label: "Arbeidsgiver") { TextField("Navn", text: $employer).multilineTextAlignment(.trailing).font(.body.weight(.semibold)); mark("employer") }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Utbetalt dato") { DatePicker("Utbetalt dato", selection: $draft.entry.date, displayedComponents: .date).labelsHidden(); mark("date") }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Lønn før skatt") { AmountField(title: "Lønn før skatt", ore: $gross); mark("gross") }
                    Divider().overlay(Color.line)
                    FieldRow(label: "Skatt") { AmountField(title: "Skatt", ore: $tax); mark("tax") }
                }.padding(.horizontal, 16).padding(.vertical, 4).surface()
                if let g = gross, let n = net, n > g { Text("Utbetalt er høyere enn lønnen før skatt. Er det riktig?").font(.subheadline).foregroundStyle(Color.warn) }
                if !images.isEmpty { Button { showImage = true } label: { Label("Se lønnsslippen", systemImage: "photo") }.buttonStyle(PrimaryButton(quiet: true)) }
                if draft.isNew && !draft.images.isEmpty { Toggle("Ta vare på bildet", isOn: $keepImage).card() }
                if store.household.isOn { Label("Lønnen deles med husstanden" + (draft.isNew && keepImage && !draft.images.isEmpty ? ", også bildet." : "."), systemImage: "person.2.fill").font(.footnote).foregroundStyle(Color.soft) }
                if !draft.isNew { Button("Slett", role: .destructive, action: remove).frame(maxWidth: .infinity, minHeight: 44).foregroundStyle(Color.bad) }
            }.padding(20)
        }
        .hideKeyboardOnScroll().screen().navigationTitle("Lønnsslipp").navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { Button("Lagre", action: save).buttonStyle(PrimaryButton()).disabled((net ?? 0) <= 0).padding(.horizontal, 20).padding(.vertical, 10).background(Color.paper) }
        .fullScreenCover(isPresented: $showImage) { ImageViewer(images: images) }
        // I en husstand er det tryggest at bildet, med fødselsnummer og kontonummer, ikke deles uten at du velger det.
        .onAppear { if store.household.isOn { keepImage = false } }
    }

    @ViewBuilder private func mark(_ f: String) -> some View {
        if draft.unsure.contains(f) { Image(systemName: "questionmark.circle.fill").foregroundStyle(Color.warn).accessibilityLabel("Usikker") }
    }

    private func save() {
        var e = draft.entry
        var s = e.payslip ?? Payslip()
        s.employer = employer.trimmingCharacters(in: .whitespaces); s.gross = gross; s.tax = tax
        if draft.isNew && keepImage { s.pages = draft.images.compactMap { Storage.saveImage($0) } }
        e.amount = net ?? 0; e.payslip = s
        e.title = s.employer.isEmpty ? "Lønn" : "Lønn fra \(s.employer)"
        if draft.isNew { e.by = store.data.settings.myName }
        var replaced = false
        store.update { replaced = $0.addPayslip(e) }
        store.say(replaced ? "Lønnen er ført, og erstatter den faste" : "Lønnen er ført"); Haptic.success(); done()
    }

    private func remove() {
        let pages = draft.entry.payslip?.pages ?? []
        store.update { $0.entries.removeAll { $0.id == draft.entry.id } }
        Storage.deleteImages(pages); done()
    }
}
