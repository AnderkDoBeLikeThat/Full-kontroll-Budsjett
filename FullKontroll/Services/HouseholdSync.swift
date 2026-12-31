import CloudKit
import SwiftUI

/// Deler dataene med husstanden gjennom iCloud.
///
/// Den som starter, har dataene i sin egen private iCloud. De andre får tilgang gjennom Apples egen deling.
/// Alt ligger også på hver telefon, så appen virker uten nett. `Household` fletter endringene.
@MainActor
final class HouseholdSync: ObservableObject, CKSyncEngineDelegate {
    enum Role: String, Codable { case owner, member }

    struct Member: Identifiable, Hashable { var id: String; var name: String; var isOwner: Bool; var accepted: Bool; var isMe: Bool }

    /// Det som må huskes mellom hver gang appen åpnes.
    private struct Saved: Codable {
        var role: Role
        var zoneName: String
        var zoneOwner: String
        var device = UUID().uuidString
        var engine: CKSyncEngine.State.Serialization?
        var base: Household.Records = [:]
        /// Postene slik iCloud kjenner dem. Trengs for å oppdage at noen andre har endret.
        var system: [String: Data] = [:]
        var images: Set<String> = []
        var lastSync: Date?
    }

    static let containerID = "iCloud.com.anderkdobelikethat.fullkontroll"
    /// Settes av TestFlight-bygget når appen er signert med iCloud. Uten dette ville iCloud-kallene krasjet.
    static let isAvailable = Bundle.main.object(forInfoDictionaryKey: "HusstandKlar") as? Bool ?? false

    @Published private(set) var role: Role?
    @Published private(set) var members: [Member] = []
    @Published private(set) var busy = false
    @Published private(set) var syncing = false
    @Published private(set) var lastSync: Date?
    @Published var problem: String?
    /// Invitasjon som venter på at brukeren svarer.
    @Published var invitation: CKShare.Metadata?
    @Published private(set) var share: CKShare?

    private weak var store: Store?
    private var saved: Saved?
    private var engine: CKSyncEngine?
    /// Fylles mens husstanden lastes ned første gang, før dataene her røres.
    private var incoming: (data: AppData, base: Household.Records)?
    private var pushTask: Task<Void, Never>?
    lazy var container = CKContainer(identifier: Self.containerID)

    private static var file: URL { Storage.root.appendingPathComponent("husstand.json") }
    private static let recordType = "Post", imageType = "Bilde", zone = "Husstand", imagePrefix = "bilde_"

    var isOn: Bool { role != nil }
    private var zoneID: CKRecordZone.ID? { saved.map { CKRecordZone.ID(zoneName: $0.zoneName, ownerName: $0.zoneOwner) } }
    private var database: CKDatabase { saved?.role == .member ? container.sharedCloudDatabase : container.privateCloudDatabase }

    init(store: Store) { self.store = store }

    #if DEBUG
    /// Bare til skjermbilder.
    func preview() {
        role = .owner; lastSync = Date()
        members = [Member(id: "1", name: "Kari", isOwner: true, accepted: true, isMe: true), Member(id: "2", name: "Ola", isOwner: false, accepted: true, isMe: false), Member(id: "3", name: "Nora", isOwner: false, accepted: false, isMe: false)]
    }
    #endif

    // MARK: Start og lagring

    func resume() {
        guard Self.isAvailable, engine == nil, saved == nil, let raw = try? Data(contentsOf: Self.file) else { return }
        guard var s = try? JSONDecoder().decode(Saved.self, from: raw) else { return }
        // Mangler dataene her, hentes alt på nytt. Uten dette ville det som mangler, blitt slettet hos de andre.
        if !Storage.intact { s.base = [:]; s.images = []; s.engine = nil }
        saved = s; role = s.role; lastSync = s.lastSync
        startEngine()
        localChanged()
        Task {
            await loadShare()
            // Ble appen avbrutt før invitasjonen var laget, lages den nå.
            if share == nil, self.saved?.role == .owner { try? await makeShare() }
        }
    }

    private func startEngine() {
        guard let saved else { return }
        var c = CKSyncEngine.Configuration(database: database, stateSerialization: saved.engine, delegate: self)
        c.automaticallySync = true
        engine = CKSyncEngine(c)
        // Stille varsler fra iCloud gjør at endringer fra de andre kommer med en gang.
        UIApplication.shared.registerForRemoteNotifications()
    }

    /// Dataene ligger foran i samme lagringskø, så de er skrevet før husstandsfilen. Da kan en avbrutt lagring aldri få gamle data til å se nye ut.
    private func persist() {
        guard let saved, let raw = try? JSONEncoder().encode(saved) else { return }
        Storage.write(raw, to: Self.file)
    }

    // MARK: Endringer herfra

    /// Kalles når noe er endret i appen. Venter litt, så flere endringer går samlet.
    func localChanged() {
        guard saved != nil, incoming == nil else { return }
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled { self?.queueChanges() }
        }
    }

    private func queueChanges() {
        guard let saved, let engine, let store, let zoneID, incoming == nil else { return }
        let changed = Household.changes(Household.split(store.data), since: saved.base)
        // Ekstra sperre: nesten alle kvitteringer borte på én gang er en feil, ikke et ønske.
        let receipts = saved.base.keys.filter { $0.hasPrefix("receipt_") }.count
        let hidden = store.data.privateNames
        let gone = changed.filter { $0.key.hasPrefix("receipt_") && $0.value == nil && !hidden.contains($0.key) }.count
        if gone > 20, gone * 2 > receipts {
            self.saved?.base = [:]; self.saved?.engine = nil; persist()
            startEngine(); Task { try? await self.engine?.fetchChanges() }
            return
        }
        var out: [CKSyncEngine.PendingRecordZoneChange] = changed.map { name, raw in
            let id = CKRecord.ID(recordName: name, zoneID: zoneID)
            return raw == nil ? .deleteRecord(id) : .saveRecord(id)
        }
        let used = Set(store.data.sharedOnly.imageNames)
        for p in used.subtracting(saved.images) where FileManager.default.fileExists(atPath: Storage.imageURL(p).path) { out.append(.saveRecord(CKRecord.ID(recordName: Self.imagePrefix + p, zoneID: zoneID))) }
        for p in saved.images.subtracting(used) { out.append(.deleteRecord(CKRecord.ID(recordName: Self.imagePrefix + p, zoneID: zoneID))) }
        if !out.isEmpty { engine.state.add(pendingRecordZoneChanges: out) }
    }

    private func record(_ id: CKRecord.ID, _ local: Household.Records) -> CKRecord? {
        guard let saved else { return nil }
        let name = id.recordName
        func known(_ type: String) -> CKRecord {
            if let raw = saved.system[name], let c = try? NSKeyedUnarchiver(forReadingFrom: raw) {
                c.requiresSecureCoding = true
                defer { c.finishDecoding() }
                if let r = CKRecord(coder: c) { return r }
            }
            return CKRecord(recordType: type, recordID: id)
        }
        if name.hasPrefix(Self.imagePrefix) {
            let url = Storage.imageURL(String(name.dropFirst(Self.imagePrefix.count)))
            guard FileManager.default.fileExists(atPath: url.path) else { return nil }
            let r = known(Self.imageType); r["fil"] = CKAsset(fileURL: url); r["enhet"] = saved.device
            return r
        }
        guard let raw = local[name] else { return nil }
        let r = known(Self.recordType)
        // Kryptert av iCloud, så innholdet ikke kan leses der.
        r.encryptedValues["innhold"] = raw; r["enhet"] = saved.device
        return r
    }

    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard syncEngine === engine else { return nil }
        let scope = context.options.scope
        // Små puljer, så én sending aldri blir for stor.
        let pending = Array(syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }.prefix(80))
        guard !pending.isEmpty, let store else { return nil }
        let local = Household.split(store.data)
        let pictures = Set(store.data.sharedOnly.imageNames.map { Self.imagePrefix + $0 })
        var records: [CKRecord.ID: CKRecord] = [:], gone: [CKSyncEngine.PendingRecordZoneChange] = []
        for case .saveRecord(let id) in pending { if !id.recordName.hasPrefix(Self.imagePrefix) || pictures.contains(id.recordName), let r = record(id, local) { records[id] = r } else { gone.append(.saveRecord(id)) } }
        syncEngine.state.remove(pendingRecordZoneChanges: gone)
        let ready = records
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending.filter { !gone.contains($0) }) { ready[$0] }
    }

    // MARK: Hendelser fra iCloud

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        guard syncEngine === engine else { return }
        switch event {
        case .stateUpdate(let e):
            saved?.engine = e.stateSerialization
            if incoming == nil { persist() }
        case .accountChange(let e):
            switch e.changeType {
            case .signIn: localChanged()
            case .signOut, .switchAccounts: stop("Du er logget ut av iCloud, så delingen er stoppet. Alt ligger fortsatt på telefonen.")
            @unknown default: break
            }
        case .fetchedDatabaseChanges(let e):
            for d in e.deletions where d.zoneID == zoneID {
                if d.reason == .encryptedDataReset, saved?.role == .owner { await rebuild() }
                else { stop(saved?.role == .member ? "Husstanden deles ikke lenger. Du har fortsatt en kopi av alt på denne telefonen." : "Husstanden er slettet fra iCloud. Alt ligger fortsatt på denne telefonen.") }
            }
        case .fetchedRecordZoneChanges(let e):
            receive(e.modifications.map(\.record), deleted: e.deletions.map(\.recordID))
        case .sentRecordZoneChanges(let e):
            await sent(e)
        case .willFetchChanges, .willSendChanges: syncing = true
        case .didFetchChanges, .didSendChanges:
            syncing = false
            if incoming == nil { saved?.lastSync = Date(); lastSync = Date(); persist() }
        default: break
        }
    }

    private func remember(_ r: CKRecord) {
        let c = NSKeyedArchiver(requiringSecureCoding: true)
        r.encodeSystemFields(with: c); c.finishEncoding()
        saved?.system[r.recordID.recordName] = c.encodedData
    }

    private func receive(_ records: [CKRecord], deleted: [CKRecord.ID]) {
        guard let zoneID, saved != nil else { return }
        var remote: [String: Data?] = [:]
        for r in records where r.recordID.zoneID == zoneID {
            let name = r.recordID.recordName
            if r is CKShare { Task { await loadShare() }; continue }
            remember(r)
            if r.recordType == Self.imageType {
                let file = String(name.dropFirst(Self.imagePrefix.count))
                // Bare vanlige bildenavn. En delt post skal aldri kunne bestemme en sti på telefonen.
                guard file.range(of: #"^[A-Za-z0-9-]+\.jpg$"#, options: .regularExpression) != nil, let from = (r["fil"] as? CKAsset)?.fileURL else { continue }
                if !FileManager.default.fileExists(atPath: Storage.imageURL(file).path) { try? FileManager.default.copyItem(at: from, to: Storage.imageURL(file)) }
                saved?.images.insert(file)
            } else if let raw = r.encryptedValues["innhold"] as? Data {
                // Vår egen sending som kommer i retur, er ikke en endring fra noen andre.
                if r["enhet"] as? String == saved?.device, incoming == nil { saved?.base[name] = raw } else { remote[name] = .some(raw) }
            }
        }
        for id in deleted where id.zoneID == zoneID {
            saved?.system[id.recordName] = nil
            if id.recordName.hasPrefix(Self.imagePrefix) { saved?.images.remove(String(id.recordName.dropFirst(Self.imagePrefix.count))) } else { remote[id.recordName] = .some(nil) }
        }
        apply(remote)
    }

    private func apply(_ remote: [String: Data?]) {
        if var i = incoming {
            for (name, raw) in remote { i.base[name] = raw; Household.set(name, raw, in: &i.data) }
            incoming = i
            return
        }
        guard let store, var base = saved?.base else { return }
        var unread: Set<String> = []
        if !remote.isEmpty { store.receive { unread = Household.receive(remote, into: &$0, base: &base) } }
        saved?.base = base
        if !unread.isEmpty { problem = "Noen i husstanden bruker en nyere utgave av appen. Oppdater appen her for å se alt." }
        persist()
        localChanged()
        // Skjermer som viser bilder, må tegnes på nytt når bildene kommer.
        store.objectWillChange.send()
    }

    private func sent(_ e: CKSyncEngine.Event.SentRecordZoneChanges) async {
        for r in e.savedRecords {
            remember(r)
            let name = r.recordID.recordName
            if name.hasPrefix(Self.imagePrefix) { saved?.images.insert(String(name.dropFirst(Self.imagePrefix.count))) }
            else if let raw = r.encryptedValues["innhold"] as? Data { saved?.base[name] = raw }
        }
        for id in e.deletedRecordIDs { forget(id.recordName) }
        var conflicts: [CKRecord] = [], recreate = false
        for f in e.failedRecordSaves {
            let name = f.record.recordID.recordName
            switch f.error.code {
            case .serverRecordChanged: if let s = f.error.serverRecord { conflicts.append(s) }
            case .unknownItem:
                // Slettet av noen andre mens den ble endret her: endringen gjelder, så den lages på nytt.
                saved?.system[name] = nil; saved?.base[name] = nil; saved?.images.remove(String(name.dropFirst(Self.imagePrefix.count)))
            case .zoneNotFound, .userDeletedZone:
                if saved?.role == .owner { recreate = true } else { stop("Husstanden deles ikke lenger. Du har fortsatt en kopi av alt på denne telefonen."); return }
            case .quotaExceeded: problem = saved?.role == .owner ? "iCloud-lagringen din er full, så endringene blir ikke delt. Frigjør plass i Innstillinger på telefonen." : "iCloud-lagringen til den som eier husstanden, er full. Endringene deles når det er plass igjen."
            case .permissionFailure: problem = "Du har ikke lov til å endre i denne husstanden. Be den som inviterte, om å gi deg tilgang."
            case .invalidArguments, .serverRejectedRequest: problem = "iCloud tok ikke imot endringene. Prøv igjen senere."
            default: break
            }
        }
        for (id, error) in e.failedRecordDeletes {
            if error.code == .unknownItem { forget(id.recordName) } else if error.code == .serverRecordChanged, let s = error.serverRecord { conflicts.append(s) }
        }
        if recreate { await rebuild(); return }
        if !conflicts.isEmpty { receive(conflicts, deleted: []) } else { persist(); localChanged() }
    }

    private func forget(_ name: String) {
        saved?.system[name] = nil; saved?.base[name] = nil
        if name.hasPrefix(Self.imagePrefix) { saved?.images.remove(String(name.dropFirst(Self.imagePrefix.count))) }
    }

    /// Eieren har mistet området i iCloud (for eksempel etter nullstilling). Alt lastes opp på nytt herfra.
    private func rebuild() async {
        guard let zoneID, saved?.role == .owner else { return }
        saved?.base = [:]; saved?.system = [:]; saved?.images = []
        engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: zoneID))])
        persist(); localChanged()
    }

    // MARK: Starte, bli med og forlate

    private func ready() async -> Bool {
        guard Self.isAvailable else { problem = "Deling er ikke slått på i denne utgaven av appen."; return false }
        do {
            if try await container.accountStatus() == .available { return true }
            problem = "Logg inn på iCloud i Innstillinger på telefonen for å dele med husstanden."
        } catch { problem = Self.explain(error) }
        return false
    }

    static func explain(_ e: Error) -> String {
        guard var c = e as? CKError else { return "Noe gikk galt med iCloud. Prøv igjen.\n\n\(e.localizedDescription)" }
        // Feilen for hver post sier mer enn samlefeilen.
        if c.code == .partialFailure, let inner = c.partialErrorsByItemID?.values.compactMap({ $0 as? CKError }).first(where: { $0.code != .batchRequestFailed }) { c = inner }
        let detail = (c.userInfo["ServerErrorDescription"] as? String) ?? (c.userInfo[NSUnderlyingErrorKey] as? NSError)?.localizedDescription ?? c.localizedDescription
        if detail.contains("production schema") { return "Delingen er ikke ferdig satt opp hos Apple ennå. Dataene dine er trygge på telefonen.\n\nTil utvikleren: \(detail)" }
        switch c.code {
        case .networkFailure, .networkUnavailable: return "Du er ikke på nett. Prøv igjen når du har dekning."
        case .notAuthenticated, .accountTemporarilyUnavailable: return "Logg inn på iCloud i Innstillinger på telefonen."
        case .quotaExceeded: return "iCloud-lagringen er full."
        case .participantMayNeedVerification: return "iCloud må bekrefte hvem du er. Åpne invitasjonen på nytt og følg stegene."
        case .unknownItem, .zoneNotFound: return "Invitasjonen gjelder ikke lenger. Be om en ny."
        case .serviceUnavailable, .requestRateLimited, .zoneBusy: return "iCloud er opptatt akkurat nå. Prøv igjen om litt."
        case .managedAccountRestricted: return "Apple-kontoen på telefonen har ikke lov til å dele med iCloud."
        default: return "Noe gikk galt med iCloud. Prøv igjen.\n\nTil utvikleren: \(c.code.rawValue), \(detail)"
        }
    }

    func start() async {
        guard !busy, saved == nil else { return }
        busy = true; defer { busy = false }
        guard await ready() else { return }
        do {
            let id = CKRecordZone.ID(zoneName: Self.zone, ownerName: CKCurrentUserDefaultName)
            let db = container.privateCloudDatabase
            // Finnes området fra før, er dette en ny telefon med samme Apple-konto. Da hentes alt derfra først.
            let exists = try await db.allRecordZones().contains { $0.zoneID == id }
            if !exists { _ = try await db.modifyRecordZones(saving: [CKRecordZone(zoneID: id)], deleting: []) }
            saved = Saved(role: .owner, zoneName: id.zoneName, zoneOwner: id.ownerName)
            if exists { try await download(bringMine: true) } else { startEngine() }
            try await makeShare()
            role = .owner
            persist(); queueChanges()
            try? await engine?.sendChanges()
        } catch { reset(); problem = Self.explain(error) }
    }

    private func makeShare() async throws {
        guard let zoneID else { return }
        let db = container.privateCloudDatabase
        if let s = try? await db.record(for: CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)) as? CKShare { use(s); return }
        let s = CKShare(recordZoneID: zoneID)
        s[CKShare.SystemFieldKey.title] = "Husstanden i Full kontroll" as CKRecordValue
        // Bare de som blir invitert, kommer inn. En lenke på avveie er ikke nok.
        s.publicPermission = .none
        let (saves, _) = try await db.modifyRecords(saving: [s], deleting: [])
        if let done = try saves[s.recordID]?.get() as? CKShare { use(done) }
    }

    private func use(_ s: CKShare) {
        share = s
        let f = PersonNameComponentsFormatter()
        let me = s.currentUserParticipant
        members = s.participants.enumerated().map { n0, p in
            let n = p.userIdentity.nameComponents.map { f.string(from: $0) } ?? ""
            let isMe = p == me
            let fallback = p.userIdentity.lookupInfo?.emailAddress ?? p.userIdentity.lookupInfo?.phoneNumber ?? "Invitert"
            return Member(id: p.userIdentity.userRecordID?.recordName ?? p.userIdentity.lookupInfo?.emailAddress ?? "medlem\(n0)", name: isMe ? (store?.data.settings.myName ?? (n.isEmpty ? "Deg" : n)) : (n.isEmpty ? fallback : n), isOwner: p.role == .owner, accepted: p.acceptanceStatus == .accepted, isMe: isMe)
        }
    }

    func loadShare() async {
        guard let zoneID, Self.isAvailable else { return }
        if let s = try? await database.record(for: CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)) as? CKShare { use(s) }
    }

    func join(_ m: CKShare.Metadata, bringMine: Bool) async {
        guard !busy else { return }
        guard saved == nil else { problem = "Du er allerede med i en husstand. Forlat den først."; return }
        busy = true; defer { busy = false }
        guard await ready() else { return }
        do {
            _ = try await container.accept(m)
            let id = m.share.recordID.zoneID
            saved = Saved(role: .member, zoneName: id.zoneName, zoneOwner: id.ownerName)
            try await download(bringMine: bringMine)
            role = .member; invitation = nil
            persist(); queueChanges()
            await loadShare()
            store?.say("Du er med i husstanden")
        } catch { reset(); problem = Self.explain(error) }
    }

    /// Henter hele husstanden før noe endres her. Går det galt, er dataene på telefonen urørt.
    private func download(bringMine: Bool) async throws {
        guard let store else { return }
        var empty = AppData(); empty.categories = []; empty.projects = []
        incoming = (empty, [:])
        startEngine()
        for wait in [0.0, 2, 4, 8] {
            if wait > 0 { try await Task.sleep(for: .seconds(wait)) }
            try await engine?.fetchChanges()
            if incoming?.base[Household.name(.shared, "alt")] != nil { break }
        }
        guard let got = incoming, got.base[Household.name(.shared, "alt")] != nil else {
            // Eierens eget område kan være tomt hvis appen ble avbrutt forrige gang. Da lastes alt opp herfra.
            if saved?.role == .owner { incoming = nil; return }
            throw CKError(.unknownItem)
        }
        // En kopi av det som lå her, i tilfelle noen angrer.
        if let raw = try? JSONEncoder().encode(store.data) { Storage.write(raw, to: Storage.root.appendingPathComponent("for-husstand.json")) }
        saved?.base = got.base
        incoming = nil
        store.receive { $0 = Household.join(mine: $0, household: got.data, bringMine: bringMine) }
    }

    /// Når appen åpnes: se om de andre har gjort noe.
    func wake() { if let engine, incoming == nil, (lastSync ?? .distantPast).timeIntervalSinceNow < -20 { Task { try? await engine.fetchChanges() } } }

    func refresh() async {
        guard let engine else { return }
        queueChanges()
        do { try await engine.fetchChanges(); try await engine.sendChanges() } catch { problem = Self.explain(error) }
        await loadShare()
    }

    /// Eieren avslutter for alle. Medlemmer går bare ut selv. Alt blir liggende på telefonen.
    func leave() async {
        guard let zoneID, let was = saved?.role, !busy else { return }
        busy = true; defer { busy = false }
        do {
            // Send det siste først, så de andre ikke mister noe.
            queueChanges(); try? await engine?.sendChanges()
            if was == .owner { _ = try await container.privateCloudDatabase.modifyRecordZones(saving: [], deleting: [zoneID]) }
            else { _ = try await container.sharedCloudDatabase.modifyRecords(saving: [], deleting: [CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)]) }
            reset(); store?.say(was == .owner ? "Delingen er avsluttet" : "Du har forlatt husstanden")
        } catch { problem = Self.explain(error) }
    }

    private func stop(_ why: String) { reset(); problem = why }

    private func reset() {
        pushTask?.cancel(); engine = nil; saved = nil; incoming = nil; role = nil; members = []; share = nil; lastSync = nil; syncing = false
        // I samme kø som skrivingen, så en lagring som venter ikke legger filen tilbake.
        Storage.remove(Self.file)
    }
}

// MARK: - Invitasjoner fra systemet

/// iOS leverer invitasjonen til scenen, så SwiftUI-appen trenger en liten delegat.
final class AppDelegate: NSObject, UIApplicationDelegate {
    static let invited = Notification.Name("husstandInvitasjon")
    static var waiting: CKShare.Metadata?

    func application(_ application: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if let m = options.cloudKitShareMetadata { Self.deliver(m) }
        let c = UISceneConfiguration(name: nil, sessionRole: s.role)
        c.delegateClass = SceneDelegate.self
        return c
    }
    static func deliver(_ m: CKShare.Metadata) { waiting = m; NotificationCenter.default.post(name: invited, object: nil) }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith m: CKShare.Metadata) { AppDelegate.deliver(m) }
}

/// Apples eget vindu for å invitere og fjerne folk.
struct InviteSheet: UIViewControllerRepresentable {
    var share: CKShare
    var container: CKContainer
    var changed: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(changed: changed) }
    func makeUIViewController(context: Context) -> UICloudSharingController {
        let c = UICloudSharingController(share: share, container: container)
        c.availablePermissions = [.allowPrivate, .allowReadWrite]
        c.delegate = context.coordinator
        c.modalPresentationStyle = .formSheet
        return c
    }
    func updateUIViewController(_ c: UICloudSharingController, context: Context) {}
    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        var changed: () -> Void
        init(changed: @escaping () -> Void) { self.changed = changed }
        func itemTitle(for c: UICloudSharingController) -> String? { "Husstanden i Full kontroll" }
        func cloudSharingController(_ c: UICloudSharingController, failedToSaveShareWithError error: Error) { changed() }
        func cloudSharingControllerDidSaveShare(_ c: UICloudSharingController) { changed() }
        func cloudSharingControllerDidStopSharing(_ c: UICloudSharingController) { changed() }
    }
}
