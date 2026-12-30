import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var home: HouseholdSync
    @State private var share: ShareItem?
    @State private var importing = false
    @State private var pending: URL?
    @State private var working = false
    @State private var error: String?
    @State private var wiping = false

    var body: some View {
        List {
            Section {
                NavigationLink(value: Route.household) { HStack { label("Husstand", "person.2.fill", 0); Spacer(); Text(home.isOn ? "Deles" : "Av").foregroundStyle(Color.soft) } }
            } footer: { Text("Del kvitteringer, budsjett og handleliste med dem du bor med.") }
            Section("Trygghet") {
                toggle("Lås appen med Face ID", "faceid", 0, \.lock)
                Toggle(isOn: Binding(get: { store.data.settings.reminders }, set: { on in
                    if on { Task { if await Reminders.ask() { store.update { $0.settings.reminders = true } } else { error = "Varsler er slått av for appen. Slå dem på i Innstillinger på telefonen." } } } else { store.update { $0.settings.reminders = false } }
                })) { label("Varsle om regninger og garantier", "bell.fill", 5) }
            }
            Section {
                Picker(selection: set(\.monthStart)) { ForEach(1...28, id: \.self) { Text("den \($0).").tag($0) } } label: { label("Måneden starter", "calendar", 2) }
            } footer: { Text("Velg lønningsdagen din hvis du vil at budsjettet skal følge den.") }
            Section {
                Button { backup() } label: { label("Lag sikkerhetskopi", "square.and.arrow.up", 0) }
                Button { if home.isOn { error = shared } else { importing = true } } label: { label("Hent inn sikkerhetskopi", "square.and.arrow.down", 4) }
                Button { export(Export.lines(store.data), "Full kontroll varer") } label: { label("Alle varer til Excel (CSV)", "tablecells", 10) }
                Button { export(Export.money(store.data), "Full kontroll betalinger") } label: { label("Alle betalinger til Excel (CSV)", "tablecells", 10) }
            } header: { Text("Dataene dine") } footer: { Text((home.isOn ? "Dataene ligger på telefonene i husstanden og i iCloud." : "Alt ligger bare på denne telefonen.") + " Lagre en sikkerhetskopi i Filer eller iCloud Drive av og til. Den inneholder også bildene.") }
            if SmartSort.isAvailable {
                Section { toggle("Sorter ukjente varer smartere", "sparkles", 6, \.smartAI) } footer: { Text("Bruker Apple Intelligence på telefonen. Beløp blir aldri endret av den.") }
            }
            Section("Om") {
                Link(destination: URL(string: "https://anderkdobelikethat.github.io/full-kontroll/privacy.html")!) { label("Personvern", "hand.raised.fill", 11) }
                HStack { label("Versjon", "info.circle.fill", 11); Spacer(); Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "").foregroundStyle(Color.soft) }
            }
            Section { Button("Slett alt innhold", role: .destructive) { if home.isOn { error = shared } else { wiping = true } }.foregroundStyle(Color.bad) }
        }
        .scrollContentBackground(.hidden).screen().navigationTitle("Innstillinger").navigationBarTitleDisplayMode(.inline)
        .overlay { if working { ProgressView("Vent litt …").padding(24).background(Color.card, in: RoundedRectangle(cornerRadius: 18)) } }
        .sheet(item: $share) { ShareSheet(url: $0.url) }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { if case .success(let u) = $0 { pending = u } }
        .alert("Det gikk ikke", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") {} } message: { Text(error ?? "") }
        .confirmationDialog("Erstatte alt i appen med sikkerhetskopien?", isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), titleVisibility: .visible, presenting: pending) { u in
            Button("Erstatt alt", role: .destructive) { restore(u) }
        } message: { _ in Text("Det som ligger i appen nå, blir borte.") }
        .confirmationDialog("Slette alt innhold?", isPresented: $wiping, titleVisibility: .visible) { Button("Slett alt", role: .destructive) { store.deleteEverything(); store.say("Alt er slettet") } } message: { Text("Alle kvitteringer, bilder, prosjekter og budsjetter slettes. Dette kan ikke angres.") }
    }

    /// Å erstatte eller slette alt ville ellers skjedd hos alle.
    private let shared = "Dataene deles med husstanden. Forlat husstanden først, så de andre ikke mister noe."
    private func label(_ t: String, _ s: String, _ c: Int) -> some View { HStack(spacing: 12) { Badge(symbol: s, color: .tint(c), size: 32); Text(t).foregroundStyle(Color.ink) } }
    private func set<T>(_ k: WritableKeyPath<AppSettings, T>) -> Binding<T> { Binding(get: { store.data.settings[keyPath: k] }, set: { v in store.update { $0.settings[keyPath: k] = v } }) }
    private func toggle(_ t: String, _ s: String, _ c: Int, _ k: WritableKeyPath<AppSettings, Bool>) -> some View { Toggle(isOn: set(k)) { label(t, s, c) } }
    private func export(_ s: String, _ n: String) { if let u = Export.write(s, name: n) { share = ShareItem(url: u) } else { error = "Filen kunne ikke lages." } }
    private func backup() {
        working = true; let d = store.data
        Task { let r = await Task.detached { Result { try Storage.makeBackup(d) } }.value; working = false
            switch r { case .success(let u): share = ShareItem(url: u); case .failure: error = "Sikkerhetskopien kunne ikke lages. Er det nok plass på telefonen?" } }
    }
    private func restore(_ u: URL) {
        working = true
        Task { let r = await Task.detached { Result { try Storage.readBackup(u) } }.value; working = false
            switch r { case .success(let d): store.restore(d); store.say("Sikkerhetskopien er hentet inn"); case .failure(let e): error = (e as? LocalizedError)?.errorDescription ?? "Filen kunne ikke leses." } }
    }
}
