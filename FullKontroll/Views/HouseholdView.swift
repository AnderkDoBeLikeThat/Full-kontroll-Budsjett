import SwiftUI
import CloudKit

struct HouseholdView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var home: HouseholdSync
    @State private var inviting = false
    @State private var leaving = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if home.isOn { active } else { intro }
            }.padding(20)
        }
        .screen().navigationTitle("Husstand").navigationBarTitleDisplayMode(.large).hideKeyboardOnScroll()
        .refreshable { if home.isOn { await home.refresh() } }
        .task { if home.isOn { await home.loadShare() } }
        .sheet(isPresented: $inviting) { if let s = home.share { InviteSheet(share: s, container: home.container) { Task { await home.loadShare() } }.ignoresSafeArea() } }
        .confirmationDialog(home.role == .owner ? "Avslutte delingen for alle?" : "Forlate husstanden?", isPresented: $leaving, titleVisibility: .visible) {
            Button(home.role == .owner ? "Avslutt delingen" : "Forlat husstanden", role: .destructive) { Task { await home.leave() } }
        } message: { Text("Alle beholder det som ligger på telefonen sin, men endringer deles ikke lenger.") }
    }

    private var name: Binding<String> { Binding(get: { store.data.settings.myName ?? "" }, set: { v in store.update { $0.settings.myName = v.isEmpty ? nil : String(v.prefix(30)) } }) }

    private var nameField: some View {
        HStack { Text("Navnet ditt").foregroundStyle(Color.soft); TextField("Vises for de andre", text: name).multilineTextAlignment(.trailing).textContentType(.givenName).submitLabel(.done) }
            .frame(minHeight: 44).card()
    }

    @ViewBuilder private var intro: some View {
        Text("Del kvitteringer, budsjett og handleliste med dem du bor med. Det én legger inn, dukker opp hos alle.").font(.body)
        nameField
        VStack(alignment: .leading, spacing: 14) {
            point("person.2.fill", "Alle bruker sin egen telefon", "Alle kan skanne, endre og krysse av i handlelisten.")
            point("wifi.slash", "Virker uten nett", "Endringene deles når telefonen er på nett igjen.")
            point("lock.icloud.fill", "Ligger i iCloud", "Bare de du inviterer, får se det. Du trenger ikke ny konto.")
        }.frame(maxWidth: .infinity, alignment: .leading).card()
        SharingList()
        if HouseholdSync.isAvailable || store.isDemo {
            Button { Task { await home.start(); if home.isOn && home.share != nil { inviting = true } } } label: { if home.busy { ProgressView().tint(.onBrand) } else { Label("Start husstanden", systemImage: "person.badge.plus") } }.buttonStyle(PrimaryButton()).disabled(home.busy)
            Text("Har du fått en invitasjon? Trykk på lenken i meldingen, så åpnes den her.").font(.footnote).foregroundStyle(Color.soft)
        } else {
            Text("Deling er ikke slått på i denne utgaven av appen ennå.").font(.subheadline).foregroundStyle(Color.soft)
        }
    }

    private func point(_ s: String, _ t: String, _ d: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Badge(symbol: s, color: .brand, size: 40)
            VStack(alignment: .leading, spacing: 2) { Text(t).font(.headline); Text(d).font(.subheadline).foregroundStyle(Color.soft) }
        }.accessibilityElement(children: .combine)
    }

    @ViewBuilder private var active: some View {
        HStack(spacing: 12) {
            Image(systemName: home.syncing ? "arrow.triangle.2.circlepath.icloud.fill" : "checkmark.icloud.fill").font(.title2).foregroundStyle(Color.brand)
            VStack(alignment: .leading, spacing: 2) {
                Text(home.syncing ? "Oppdaterer …" : "Deles med husstanden").font(.headline)
                if let d = home.lastSync { Text("Sist oppdatert \(d.formatted(.relative(presentation: .named).locale(Locale(identifier: "nb_NO"))))").font(.subheadline).foregroundStyle(Color.soft) }
            }
            Spacer(minLength: 0)
            Button { Task { await home.refresh() } } label: { Image(systemName: "arrow.clockwise").font(.headline).frame(width: 44, height: 44) }.accessibilityLabel("Oppdater nå")
        }.card()
        Heading("Medlemmer")
        RowCard(items: home.members) { m in
            ListRow(title: m.isMe ? "\(m.name) (deg)" : m.name, subtitle: m.isOwner ? "Startet husstanden" : m.accepted ? "Med i husstanden" : "Har ikke svart ennå") {
                Badge(symbol: m.accepted ? "person.fill" : "hourglass", color: .tint(abs(m.id.hashValue % 11)))
            }
        }
        if home.role == .owner { Button { inviting = true } label: { Label("Inviter flere", systemImage: "person.badge.plus") }.buttonStyle(PrimaryButton()).disabled(home.share == nil) }
        SharingList()
        nameField
        Text("Felles prosjekter, budsjett, inntekter, faste poster, sparemål og handleliste deles. Låsing og varsler velger hver enkelt selv.").font(.footnote).foregroundStyle(Color.soft)
        Button(home.role == .owner ? "Avslutt delingen" : "Forlat husstanden", role: .destructive) { leaving = true }.frame(maxWidth: .infinity, minHeight: 48).foregroundStyle(Color.bad).disabled(home.busy)
    }
}

/// Vises når noen har trykket på en invitasjon.
struct JoinView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var home: HouseholdSync
    @Environment(\.dismiss) private var dismiss
    var metadata: CKShare.Metadata
    @State private var bring = true

    private var owner: String { metadata.ownerIdentity.nameComponents.map { PersonNameComponentsFormatter().string(from: $0) } ?? "" }
    private var hasData: Bool { !store.data.receipts.isEmpty || !store.data.entries.isEmpty || !store.data.recurring.isEmpty }

    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 16) {
            Badge(symbol: "person.2.fill", color: .brand, size: 60)
            Text(owner.isEmpty ? "Bli med i husstanden" : "Bli med i husstanden til \(owner)").font(.title.weight(.bold))
            Text("Dere deler kvitteringer, budsjett, prosjekter og handleliste. Alle kan legge til og endre.").foregroundStyle(Color.soft)
            if hasData {
                Toggle(isOn: $bring) { VStack(alignment: .leading, spacing: 2) { Text("Ta med det jeg har").font(.headline); Text(bring ? "Kvitteringene i felles prosjekter blir synlige for de andre." : "Private prosjekter beholdes. Resten erstattes av husstandens.").font(.subheadline).foregroundStyle(Color.soft) } }.card()
                if bring || store.data.projects.contains(where: { $0.isPrivate == true }) { SharingList() }
            }
            Button { Task { await home.join(metadata, bringMine: hasData && bring); if home.isOn { dismiss() } } } label: { if home.busy { ProgressView().tint(.onBrand) } else { Text("Bli med") } }.buttonStyle(PrimaryButton()).disabled(home.busy)
            Button("Ikke nå") { home.invitation = nil; dismiss() }.frame(maxWidth: .infinity, minHeight: 44).disabled(home.busy)
        }
        .padding(24) }.screen().interactiveDismissDisabled(home.busy)
        .alert("Husstand", isPresented: Binding(get: { home.problem != nil }, set: { if !$0 { home.problem = nil } })) { Button("OK") {} } message: { Text(home.problem ?? "") }
    }
}
