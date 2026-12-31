import SwiftUI

/// Delt skjerm: bildet av kvitteringen og en lesbar liste over det som ble kjøpt.
struct ReceiptDetail: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var id: UUID
    enum Mode: Int { case stacked, side, list, image }
    @AppStorage("kvitteringsvisning") private var mode: Mode = .stacked
    @State private var selected: UUID?
    @State private var page = 0
    @State private var fraction = 0.42
    @State private var dragStart: Double?
    @State private var editing = false
    @State private var confirmDelete = false
    @State private var fullImage = false
    @State private var share: ShareItem?
    @State private var reread: Receipt?
    @State private var reading = false

    var body: some View {
        Group { if let r = store.data.receipts.first(where: { $0.id == id }) { content(r) } else { Color.paper } }
            .screen().navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func content(_ r: Receipt) -> some View {
        let images = r.pages.compactMap { Storage.image($0) }
        GeometryReader { g in
            let wide = g.size.width > g.size.height
            if images.isEmpty || mode == .list { details(r, images) }
            else if mode == .image { picture(r, images) }
            else if wide || mode == .side {
                HStack(spacing: 0) { picture(r, images).frame(width: g.size.width * (wide ? 0.45 : 0.42)); Color.line.frame(width: 1); details(r, images, narrow: !wide) }
            } else {
                VStack(spacing: 0) {
                    picture(r, images).frame(height: g.size.height * fraction)
                    handle(g.size.height)
                    details(r, images)
                }
            }
        }
        .navigationTitle(r.store)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if !images.isEmpty {
                    Menu {
                        Picker("Visning", selection: $mode) {
                            Label("Bilde over varer", systemImage: "rectangle.split.1x2").tag(Mode.stacked)
                            Label("Side ved side", systemImage: "rectangle.split.2x1").tag(Mode.side)
                            Label("Bare varer", systemImage: "list.bullet").tag(Mode.list)
                            Label("Bare bildet", systemImage: "photo").tag(Mode.image)
                        }
                    } label: { Label("Visning", systemImage: "rectangle.split.1x2") }
                }
                Menu {
                    Button { editing = true } label: { Label("Endre", systemImage: "pencil") }
                    if !images.isEmpty { Button { read(r, images) } label: { Label("Les på nytt", systemImage: "text.viewfinder") }.disabled(reading) }
                    if let n = r.pages.indices.contains(page) ? r.pages[page] : nil { Button { share = ShareItem(url: Storage.imageURL(n)) } label: { Label("Del bildet", systemImage: "square.and.arrow.up") } }
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Slett", systemImage: "trash") }
                } label: { Label("Mer", systemImage: "ellipsis.circle") }
            }
        }
        .sheet(isPresented: $editing) { ReceiptEditor(receipt: r).environmentObject(store) }
        .sheet(item: $reread) { ReceiptEditor(receipt: $0, title: "Se over og lagre").environmentObject(store) }
        .overlay { if reading { VStack(spacing: 12) { ProgressView(); Text("Leser kvitteringen på nytt").font(.headline) }.padding(24).background(Color.card, in: RoundedRectangle(cornerRadius: 18)).shadow(color: .shade, radius: 12, y: 4) } }
        .sheet(item: $share) { ShareSheet(url: $0.url) }
        .fullScreenCover(isPresented: $fullImage) { ImageViewer(images: images) }
        .confirmationDialog("Slette kvitteringen fra \(r.store)?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Slett kvittering og bilde", role: .destructive) { dismiss(); store.delete(r); store.say("Kvitteringen er slettet") }
        } message: { Text("Den tas ut av alle oversikter. Dette kan ikke angres.") }
    }

    /// Leser bildet en gang til med den nyeste lesingen. Ingenting endres før brukeren lagrer.
    private func read(_ r: Receipt, _ images: [UIImage]) {
        reading = true
        Task {
            let p = await ReceiptReader.read(images, findPaper: false).parsed
            reading = false
            guard !p.lines.isEmpty else { store.say("Fant ingen varer på bildet"); return }
            var n = r; n.lines = p.lines; n.text = p.text; n.total = p.total ?? r.total; n.vat = p.vat ?? r.vat; n.date = p.date ?? r.date
            // Prosjektet du har valgt for en vare, blir med videre.
            for i in n.lines.indices { n.lines[i].projectID = r.lines.first { $0.name == n.lines[i].name }?.projectID }
            reread = n
        }
    }

    private func picture(_ r: Receipt, _ images: [UIImage]) -> some View {
        let p = min(page, images.count - 1)
        let line = ReceiptLine.grouped(r.lines).map(\.line).first { $0.id == selected }
        return ZoomImage(image: images[p], focus: line?.page == p ? line?.box : nil).background(Color.raised).clipped()
            .overlay(alignment: .bottomTrailing) {
                Button { fullImage = true } label: { Image(systemName: "arrow.up.left.and.arrow.down.right").font(.subheadline.weight(.bold)).frame(width: 40, height: 40).background(Color.card, in: Circle()) }.padding(10).accessibilityLabel("Vis bildet i full skjerm")
            }
            .overlay(alignment: .bottomLeading) {
                if images.count > 1 {
                    HStack(spacing: 2) {
                        Button { page = max(0, p - 1) } label: { Image(systemName: "chevron.left").frame(width: 40, height: 40) }.disabled(p == 0).accessibilityLabel("Forrige side")
                        Text("\(p + 1) av \(images.count)").font(.footnote.weight(.semibold))
                        Button { page = min(images.count - 1, p + 1) } label: { Image(systemName: "chevron.right").frame(width: 40, height: 40) }.disabled(p == images.count - 1).accessibilityLabel("Neste side")
                    }.background(Color.card, in: Capsule()).padding(10)
                }
            }.accessibilityLabel("Bilde av kvitteringen")
    }

    private func handle(_ height: CGFloat) -> some View {
        ZStack { Color.paper; Capsule().fill(Color.soft.opacity(0.5)).frame(width: 44, height: 5) }.frame(height: 22).contentShape(Rectangle())
            .gesture(DragGesture(coordinateSpace: .global).onChanged { v in
                let s = dragStart ?? fraction; dragStart = s; fraction = min(0.75, max(0.15, s + v.translation.height / height))
            }.onEnded { _ in dragStart = nil })
            .accessibilityLabel("Størrelse på bildet").accessibilityAdjustableAction { fraction = min(0.75, max(0.15, fraction + ($0 == .increment ? 0.1 : -0.1))) }
    }

    private func details(_ r: Receipt, _ images: [UIImage], narrow: Bool = false) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(Fmt.kr(r.total)).figure(narrow ? 24 : 32)
                    Text(Fmt.date(r.date) + (r.kind == .invoice ? ", faktura" : "")).foregroundStyle(Color.soft)
                    if let p = store.data.project(r.projectID) { Label(p.name, systemImage: p.symbol).font(.subheadline).foregroundStyle(Color.soft).padding(.top, 2) }
                    if let by = r.by, by != store.data.settings.myName { Label("Lagt inn av \(by)", systemImage: "person.fill").font(.subheadline).foregroundStyle(Color.soft) }
                    if images.isEmpty && !r.pages.isEmpty && store.household.isOn { Label("Bildet hentes fra iCloud", systemImage: "icloud.and.arrow.down").font(.subheadline).foregroundStyle(Color.soft) }
                }
                if r.kind == .invoice { InvoiceBox(receipt: r) }
                if narrow { compact(r) } else {
                    LineList(lines: r.lines, type: r.storeType, selected: selected, grouped: true) { l in
                        withAnimation(.snappy) { selected = selected == l.id ? nil : l.id; if selected != nil { page = l.page } }
                    }
                }
                if r.lines.isEmpty { Text("Bare summen er ført.").foregroundStyle(Color.soft) }
                else if !r.balances && r.lines.allSatisfy(\.hasPrice) { Text("Varene blir \(Fmt.kr(r.lineSum)), men summen er \(Fmt.kr(r.total)).").font(.subheadline).foregroundStyle(Color.warn) }
                if let v = r.vat { Text("Av dette er \(Fmt.kr(v)) mva.").font(.subheadline).foregroundStyle(Color.soft) }
                if !r.note.isEmpty { Text(r.note).card() }
                if r.kind == .receipt { ProtectionBox(receipt: r) }
            }.padding(narrow ? 12 : 20)
        }
    }

    /// Smal liste for side ved side.
    private func compact(_ r: Receipt) -> some View {
        let shown = ReceiptLine.grouped(r.lines).map(\.line)
        return VStack(spacing: 0) {
            ForEach(shown) { l in
                Button { withAnimation(.snappy) { selected = selected == l.id ? nil : l.id; if selected != nil { page = l.page } } } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(l.name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        HStack { Text(Fmt.qty(l.quantity, l.unit)).foregroundStyle(Color.soft); Spacer(); Text(l.hasPrice ? Fmt.kr(l.total) : "Ukjent").fontWeight(.semibold) }.font(.footnote).monospacedDigit()
                    }.padding(10).frame(maxWidth: .infinity, alignment: .leading).background(selected == l.id ? Color.brand.opacity(0.14) : .clear).contentShape(Rectangle())
                }.buttonStyle(.plain)
                if l.id != shown.last?.id { Divider().overlay(Color.line) }
            }
        }.background(Color.card, in: RoundedRectangle(cornerRadius: 14)).clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct InvoiceBox: View {
    @EnvironmentObject var store: Store
    var receipt: Receipt
    var body: some View {
        let i = receipt.invoice ?? InvoiceInfo()
        let late = !i.paid && (i.due ?? .distantFuture) < Fmt.calendar.startOfDay(for: Date())
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(i.paid ? "Betalt" : late ? "Forfalt" : "Skal betales").font(.headline).foregroundStyle(i.paid ? Color.good : late ? Color.bad : Color.ink)
                    if let d = i.due { Text("Forfall \(Fmt.date(d))").font(.subheadline).foregroundStyle(Color.soft) }
                }
                Spacer()
                Button(i.paid ? "Angre" : "Merk som betalt") { var r = receipt; var n = i; n.paid.toggle(); r.invoice = n; store.change(r); Haptic.success() }
                    .font(.subheadline.weight(.semibold)).padding(.horizontal, 14).frame(minHeight: 44).foregroundStyle(i.paid ? Color.brand : Color.onBrand).background(i.paid ? Color.brand.opacity(0.13) : Color.brand, in: Capsule())
            }
            if let k = i.kid { copy("KID", k) }
            if let a = i.account { copy("Kontonummer", a) }
            if let n = i.number { copy("Fakturanummer", n) }
        }.card()
    }
    private func copy(_ l: String, _ v: String) -> some View {
        Button { UIPasteboard.general.string = v; store.say("\(l) er kopiert") } label: {
            HStack { Text(l).foregroundStyle(Color.soft); Spacer(); Text(v).monospacedDigit(); Image(systemName: "doc.on.doc").foregroundStyle(Color.brand) }.font(.subheadline).frame(minHeight: 36).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityHint("Kopierer")
    }
}

/// Åpent kjøp og reklamasjon.
struct ProtectionBox: View {
    @EnvironmentObject var store: Store
    var receipt: Receipt
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bytte og garanti").font(.headline)
            option("Kan byttes i", receipt.returnBy, [("14 dager", .day, 14), ("30 dager", .day, 30), ("60 dager", .day, 60), ("100 dager", .day, 100), ("365 dager", .day, 365)]) { r, d in r.returnBy = d }
            option("Garanti eller reklamasjon", receipt.warrantyUntil, [("1 år", .year, 1), ("2 år", .year, 2), ("5 år", .year, 5), ("10 år", .year, 10)]) { r, d in r.warrantyUntil = d }
            Text("Etter forbrukerkjøpsloven kan du reklamere i 2 år, og i 5 år på varer som er ment å vare vesentlig lenger.").font(.footnote).foregroundStyle(Color.soft)
        }.card()
    }
    private func option(_ t: String, _ now: Date?, _ list: [(String, Calendar.Component, Int)], _ set: @escaping (inout Receipt, Date?) -> Void) -> some View {
        Menu {
            ForEach(list, id: \.0) { o in Button(o.0) { save { set(&$0, Fmt.calendar.date(byAdding: o.1, value: o.2, to: receipt.date)) } } }
            if now != nil { Button("Fjern", role: .destructive) { save { set(&$0, nil) } } }
        } label: {
            HStack { Text(t).foregroundStyle(Color.ink); Spacer(); Text(now.map { "til \(Fmt.shortDate($0))" } ?? "Velg").fontWeight(.semibold); Image(systemName: "chevron.up.chevron.down").font(.footnote) }.font(.subheadline).frame(minHeight: 40).contentShape(Rectangle())
        }
    }
    private func save(_ f: (inout Receipt) -> Void) { var r = receipt; f(&r); store.change(r); Haptic.tap() }
}

struct ReceiptEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var receipt: Receipt
    var title = "Endre"
    @State private var editing: ReceiptLine?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ReceiptFields(receipt: $receipt)
                    TextField("Notat", text: $receipt.note, axis: .vertical).lineLimit(1...5).card()
                    Heading("Varer")
                    LineList(lines: receipt.lines, type: receipt.storeType) { editing = $0 }
                    Button { editing = ReceiptLine(raw: "", name: "", total: max(0, receipt.total - receipt.lineSum)) } label: { Label("Legg til vare", systemImage: "plus") }.buttonStyle(PrimaryButton(quiet: true))
                }.padding(20)
            }
            .hideKeyboardOnScroll().screen().navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Avbryt") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Lagre") { store.change(receipt); store.say("Endringen er lagret"); dismiss() } }
            }
            .sheet(item: $editing) { l in
                LineEditor(line: l, image: crop(l), projectID: receipt.projectID, store: receipt.store, type: receipt.storeType) { n in
                    if let i = receipt.lines.firstIndex(where: { $0.id == n.id }) { receipt.lines[i] = n } else { receipt.lines.append(n) }
                } delete: { receipt.lines.removeAll { $0.id == l.id } }.environmentObject(store)
            }
        }.interactiveDismissDisabled()
    }
    private func crop(_ l: ReceiptLine) -> UIImage? {
        guard let b = l.box, receipt.pages.indices.contains(l.page) else { return nil }
        return Storage.image(receipt.pages[l.page])?.crop(b, padding: 0.5)
    }
}
