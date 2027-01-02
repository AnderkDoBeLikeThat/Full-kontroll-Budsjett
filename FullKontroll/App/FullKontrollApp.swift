import SwiftUI
import LocalAuthentication
import AppIntents

@main
struct FullKontrollApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var store = Demo.store()
    var body: some Scene {
        WindowGroup {
            RootView(home: store.household).environmentObject(store).environmentObject(store.household).tint(.brand).environment(\.locale, Locale(identifier: "nb_NO"))
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var locked = false
    @State private var covered = false
    @ObservedObject var home: HouseholdSync

    var body: some View {
        ZStack {
            if !store.data.settings.onboarded {
                Onboarding()
            } else {
                TabView(selection: $store.tab) {
                    HomeView().id(store.fresh[.home] ?? 0).tag(AppTab.home).toolbar(.hidden, for: .tabBar)
                    ReceiptsView().id(store.fresh[.receipts] ?? 0).tag(AppTab.receipts).toolbar(.hidden, for: .tabBar)
                    ItemsView().id(store.fresh[.items] ?? 0).tag(AppTab.items).toolbar(.hidden, for: .tabBar)
                    ProjectsView().id(store.fresh[.projects] ?? 0).tag(AppTab.projects).toolbar(.hidden, for: .tabBar)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { TabBar() }
                .ignoresSafeArea(.keyboard, edges: .bottom)
            }
            if let t = store.toast {
                VStack {
                    Label(t, systemImage: "checkmark.circle.fill").font(.subheadline.weight(.semibold)).padding(.horizontal, 18).padding(.vertical, 13)
                        .foregroundStyle(Color.paper).background(Color.ink, in: Capsule()).padding(.top, 8).padding(.horizontal, 16)
                    Spacer()
                }.transition(.move(edge: .top).combined(with: .opacity)).allowsHitTesting(false)
            }
            if locked || covered { LockView(locked: locked, unlock: unlock) }
        }
        .fullScreenCover(item: $store.scan) { ScanFlow(request: $0).environmentObject(store) }
        .sheet(isPresented: $store.askOpen) { AskView().environmentObject(store) }
        .sheet(isPresented: Binding(get: { home.invitation != nil }, set: { if !$0 { home.invitation = nil } })) {
            if let m = home.invitation { JoinView(metadata: m).environmentObject(store).environmentObject(home) }
        }
        .alert("Husstand", isPresented: Binding(get: { home.problem != nil && home.invitation == nil }, set: { if !$0 { home.problem = nil } })) { Button("OK") {} } message: { Text(home.problem ?? "") }
        .onReceive(NotificationCenter.default.publisher(for: AppDelegate.invited)) { _ in invited() }
        .onAppear { if !store.isDemo { home.resume(); invited() } }
        .onAppear { if store.data.settings.lock { locked = true; unlock() } }
        .onChange(of: phase) { _, p in
            switch p {
            case .active: covered = false; store.reloadIfLocked(); if !store.isDemo { home.resume(); home.wake() }; store.tick(); if locked { unlock() }
            case .inactive: covered = store.data.settings.lock
            case .background: store.flush(); if store.data.settings.lock { locked = true }
            @unknown default: break
            }
        }
        .onOpenURL(perform: open)
        .onReceive(NotificationCenter.default.publisher(for: .scanFromShortcut)) { _ in store.scan = ScanRequest(source: .camera) }
    }

    private func invited() {
        guard let m = AppDelegate.waiting else { return }
        AppDelegate.waiting = nil
        store.scan = nil; store.askOpen = false
        if home.isOn { home.problem = "Du er allerede med i en husstand. Forlat den først i Innstillinger." } else { home.invitation = m }
    }

    /// Filer og bilder som er delt til appen.
    private func open(_ url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let images = url.pathExtension.lowercased() == "pdf" ? ReceiptReader.pages(ofPDF: url)
            : (try? Data(contentsOf: url)).flatMap { UIImage(data: $0) }.map { [$0] } ?? []
        if images.isEmpty { store.say("Kunne ikke åpne filen") } else { store.scan = ScanRequest(source: .file, images: images) }
    }

    private func unlock() {
        let c = LAContext()
        guard c.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { locked = false; return }
        c.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Lås opp Full kontroll") { ok, _ in
            Task { @MainActor in if ok { withAnimation { locked = false } } }
        }
    }
}

struct LockView: View {
    var locked: Bool
    var unlock: () -> Void
    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "lock.fill").font(.system(size: 42, weight: .semibold)).foregroundStyle(Color.brand)
            Text("Full kontroll").font(.title.weight(.bold))
            if locked { Button("Lås opp", action: unlock).buttonStyle(PrimaryButton()).frame(maxWidth: 220) }
        }.frame(maxWidth: .infinity, maxHeight: .infinity).screen()
    }
}

struct TabBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.verticalSizeClass) private var vertical
    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            item(.home, "Hjem", "house.fill")
            item(.receipts, "Kvitteringer", "doc.text.image.fill")
            Button { Haptic.tap(); store.scan = ScanRequest() } label: {
                Image(systemName: "viewfinder").font(.system(size: 24, weight: .bold)).foregroundStyle(Color.onBrand)
                    .frame(width: 58, height: vertical == .compact ? 42 : 58).background(Color.brand, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }.accessibilityLabel("Legg til kvittering").padding(.horizontal, 4)
            item(.items, "Varer", "chart.bar.fill")
            item(.projects, "Prosjekter", "folder.fill")
        }
        .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 4)
        .background { Color.card.ignoresSafeArea().overlay(alignment: .top) { Color.line.frame(height: 0.7) } }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
    private func item(_ t: AppTab, _ name: String, _ symbol: String) -> some View {
        Button { store.open(t) } label: {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 20, weight: .semibold)).frame(height: 24)
                Text(name).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }.foregroundStyle(store.tab == t ? Color.brand : Color.soft).frame(maxWidth: .infinity, minHeight: 48).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel(name).accessibilityAddTraits(store.tab == t ? .isSelected : [])
    }
}

// MARK: - Snarvei og Siri

extension Notification.Name { static let scanFromShortcut = Notification.Name("scanFromShortcut") }

struct ScanIntent: AppIntent {
    static let title: LocalizedStringResource = "Skann kvittering"
    static let description = IntentDescription("Åpner kameraet i Full kontroll.")
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult {
        try? await Task.sleep(for: .milliseconds(500))
        NotificationCenter.default.post(name: .scanFromShortcut, object: nil)
        return .result()
    }
}

struct Shortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: ScanIntent(), phrases: ["Skann kvittering med \(.applicationName)", "Ny kvittering i \(.applicationName)"],
                    shortTitle: "Skann kvittering", systemImageName: "viewfinder")
    }
}
