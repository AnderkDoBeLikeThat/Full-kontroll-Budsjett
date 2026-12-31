import SwiftUI
import PhotosUI
import VisionKit
import UniformTypeIdentifiers

struct ScanFlow: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var request: ScanRequest

    enum Step { case choose, camera, split([UIImage], Bool), reading, review, manual, payslip(PayslipDraft) }
    @State private var step: Step = .choose
    @State private var project: UUID?
    @State private var photos: [PhotosPickerItem] = []
    @State private var filePicker = false
    @State private var queue: [[UIImage]] = []
    @State private var findPaper = false
    @State private var draft: Draft?
    @State private var progress = (1, "Leser kvitteringen")
    @State private var saved = 0
    @State private var salary = false
    @State private var error: String?
    @State private var started = false
    @State private var reading: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .choose: choose
                case .camera: DocumentCamera { pages in
                    if pages.isEmpty { step = .choose } else if pages.count == 1 { begin([pages], paper: false) } else { step = .split(pages, false) }
                }.ignoresSafeArea().toolbar(.hidden, for: .navigationBar)
                case .split(let pages, let paper): split(pages, paper)
                case .reading: ReadingView(image: queue.first?.first, step: progress.0, text: progress.1, left: queue.count)
                case .review: if let draft { ReviewView(draft: draft, left: queue.count, done: finished).id(draft.id) }
                case .payslip(let d): PayslipForm(draft: d) { nextSlip() }.id(d.id)
                case .manual: ManualEntryView(project: project ?? store.everyday) { dismiss() }
                }
            }
            .screen()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Avbryt") { reading?.cancel(); dismiss() }
                }
            }
        }
        .interactiveDismissDisabled()
        .fileImporter(isPresented: $filePicker, allowedContentTypes: [.pdf, .image], allowsMultipleSelection: true, onCompletion: files)
        .onChange(of: photos) { _, p in if !p.isEmpty { Task { await load(p) } } }
        .alert("Det gikk ikke", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") {} } message: { Text(error ?? "") }
        .onAppear {
            guard !started else { return }
            started = true
            project = request.project; salary = request.source == .payslip
            if !request.images.isEmpty { begin([request.images], paper: request.images.count == 1); return }
            switch request.source {
            case .camera: if VNDocumentCameraViewController.isSupported { step = .camera }
            case .manual: step = .manual
            default: break
            }
        }
        .onDisappear { reading?.cancel() }
    }

    // MARK: Valg

    private var choose: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !salary { Text("Hvor skal det ligge?").font(.headline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.activeProjects) { p in
                            Button { project = p.id } label: { Chip(text: p.label, symbol: p.symbol, on: (project ?? store.everyday) == p.id) }.buttonStyle(.plain)
                        }
                    }.padding(.horizontal, 20)
                }.padding(.horizontal, -20) }

                Button {
                    if VNDocumentCameraViewController.isSupported { step = .camera } else { error = "Kameraet er ikke tilgjengelig på denne enheten." }
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: "camera.fill").font(.system(size: 28, weight: .semibold))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(salary ? "Ta bilde av lønnsslippen" : "Ta bilde av kvittering").font(.title3.weight(.bold))
                            Text(salary ? "Flere sider? Ta dem etter hverandre." : "Lang kvittering? Ta flere bilder etter hverandre.").font(.subheadline).opacity(0.85)
                        }.multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }.padding(20).frame(maxWidth: .infinity, minHeight: 104, alignment: .leading).foregroundStyle(Color.onBrand)
                        .background(Color.brand, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }.buttonStyle(.plain).padding(.top, 4)

                VStack(spacing: 0) {
                    PhotosPicker(selection: $photos, maxSelectionCount: 20, matching: .images) {
                        option("photo.on.rectangle.angled", 2, "Velg bilder", salary ? "Skjermbilde eller bilde av lønnsslippen" : "Skjermbilder og bilder av kvitteringer eller fakturaer")
                    }
                    Divider().overlay(Color.line).padding(.leading, 56)
                    Button { filePicker = true } label: { option("doc.fill", 5, "Velg PDF eller fil", salary ? "Lønnsslippen som PDF" : "For eksempel en faktura fra e-posten") }
                    Divider().overlay(Color.line).padding(.leading, 56)
                    if salary { Button { step = .payslip(slip(ParsedPayslip(), [])) } label: { option("square.and.pencil", 3, "Skriv inn selv", "Bare tallene, uten bilde") } } else {
                        Button { step = .manual } label: { option("square.and.pencil", 3, "Jeg har ingen kvittering", "Skriv hva du kjøpte, eller bare summen") }
                        Divider().overlay(Color.line).padding(.leading, 56)
                        Button { withAnimation { salary = true } } label: { option("banknote.fill", 10, "Lønnsslipp", "Før lønnen som inntekt") }
                    }
                }.buttonStyle(.plain).padding(.horizontal, 14).surface()
                Label(salary ? "Lønnsslippen leses på telefonen og sendes ikke noe sted." : "Kvitteringen leses på telefonen og sendes ikke noe sted.", systemImage: "lock.fill").font(.footnote).foregroundStyle(Color.soft).padding(.top, 2)
            }.padding(20)
        }.navigationTitle(salary ? "Lønnsslipp" : "Legg til").navigationBarTitleDisplayMode(.inline)
    }

    private func option(_ s: String, _ c: Int, _ t: String, _ d: String) -> some View {
        ListRow(title: t, subtitle: d, chevron: true) { Badge(symbol: s, color: .tint(c)) }.padding(.vertical, 11)
    }

    private func split(_ pages: [UIImage], _ paper: Bool) -> some View {
        ScrollView {
            VStack(spacing: 18) {
                Text("Hører de \(pages.count) bildene sammen?").font(.title2.weight(.bold)).multilineTextAlignment(.center).padding(.top, 20)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(pages.indices, id: \.self) { i in
                            Image(uiImage: pages[i]).resizable().scaledToFit().frame(height: 210).clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityLabel("Bilde \(i + 1)")
                        }
                    }.padding(.horizontal, 20)
                }.padding(.horizontal, -20)
                Button(salary ? "Ja, det er én lønnsslipp" : "Ja, det er én kvittering") { begin([pages], paper: paper) }.buttonStyle(PrimaryButton())
                Button("Nei, det er \(pages.count) forskjellige") { begin(pages.map { [$0] }, paper: paper) }.buttonStyle(PrimaryButton(quiet: true))
            }.padding(20)
        }
    }

    // MARK: Lesing

    private func begin(_ sets: [[UIImage]], paper: Bool) {
        queue = sets; findPaper = paper
        next()
    }

    private func next() {
        guard let images = queue.first else {
            if salary { dismiss(); return }
            store.say(saved == 1 ? "Kvitteringen er lagret" : "\(saved) kvitteringer er lagret"); dismiss(); return
        }
        progress = (1, salary ? "Leser lønnsslippen" : "Leser kvitteringen")
        withAnimation { step = .reading }
        reading = Task {
            if salary { await readSlip(images); return }
            let out = await ReceiptReader.read(images, findPaper: findPaper) { n, t in Task { @MainActor in withAnimation { progress = (n, t) } } }
            guard !Task.isCancelled else { return }
            // Noen velger «kvittering» for en lønnsslipp. Da leses den som det den er.
            if PayslipParser.looksLikePayslip(out.parsed.text) { await readSlip(images); return }
            draft = store.draft(from: out, project: project)
            if draft!.doubts.isEmpty { Haptic.success() } else { Haptic.warning() }
            withAnimation { step = .review }
        }
    }

    private func slip(_ p: ParsedPayslip, _ images: [UIImage]) -> PayslipDraft { PayslipDraft(parsed: p, images: images, employer: store.data.payslips.first?.payslip?.employer) }

    private func readSlip(_ images: [UIImage]) async {
        let r = await ReceiptReader.readPayslip(images, findPaper: findPaper) { n, t in Task { @MainActor in withAnimation { progress = (n, t) } } }
        guard !Task.isCancelled else { return }
        withAnimation { step = .payslip(slip(r.parsed, r.pages)) }
    }

    private func nextSlip() {
        if !queue.isEmpty { queue.removeFirst() }
        if queue.isEmpty { dismiss() } else { next() }
    }

    private func finished(_ d: Draft?) {
        if let d { store.save(d); saved += 1; Haptic.success() }
        if !queue.isEmpty { queue.removeFirst() }
        if queue.isEmpty && saved == 0 { dismiss() } else { next() }
    }

    private func load(_ items: [PhotosPickerItem]) async {
        var out: [UIImage] = []
        for i in items { if let d = try? await i.loadTransferable(type: Data.self), let u = UIImage(data: d) { out.append(u) } }
        photos = []
        if out.isEmpty { error = "Bildet kunne ikke åpnes." } else if out.count == 1 { begin([out], paper: true) } else { step = .split(out, true) }
    }

    private func files(_ r: Result<[URL], Error>) {
        guard case .success(let urls) = r else { return }
        var sets: [[UIImage]] = []
        for u in urls {
            let ok = u.startAccessingSecurityScopedResource()
            defer { if ok { u.stopAccessingSecurityScopedResource() } }
            let p = u.pathExtension.lowercased() == "pdf" ? ReceiptReader.pages(ofPDF: u) : (try? Data(contentsOf: u)).flatMap { UIImage(data: $0) }.map { [$0] } ?? []
            if !p.isEmpty { sets.append(p) }
        }
        if sets.isEmpty { error = "Filen kunne ikke åpnes. Har den passord, må du lagre den uten passord først, eller ta et skjermbilde." } else { begin(sets, paper: false) }
    }
}

struct DocumentCamera: UIViewControllerRepresentable {
    var done: ([UIImage]) -> Void
    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let c = VNDocumentCameraViewController(); c.delegate = context.coordinator; return c
    }
    func updateUIViewController(_ c: VNDocumentCameraViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }
    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        var done: ([UIImage]) -> Void
        init(done: @escaping ([UIImage]) -> Void) { self.done = done }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            done((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }
        func documentCameraViewControllerDidCancel(_ c: VNDocumentCameraViewController) { done([]) }
        func documentCameraViewController(_ c: VNDocumentCameraViewController, didFailWithError error: Error) { done([]) }
    }
}

struct ReadingView: View {
    var image: UIImage?
    var step: Int
    var text: String
    var left: Int
    @State private var down = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
                    .overlay {
                        GeometryReader { g in
                            Rectangle().fill(LinearGradient(colors: [Color.brand.opacity(0), Color.brand.opacity(0.45)], startPoint: .top, endPoint: .bottom))
                                .overlay(alignment: .bottom) { Color.brand.frame(height: 2) }
                                .frame(height: 70).offset(y: down ? g.size.height - 70 : -70)
                                .animation(reduce ? nil : .easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: down)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 12)).frame(maxHeight: 400).padding(.horizontal, 44).accessibilityHidden(true)
            }
            VStack(spacing: 8) {
                Text(text).font(.headline).multilineTextAlignment(.center).contentTransition(.opacity)
                Text("Kontroll \(min(step, 5))").font(.subheadline).foregroundStyle(Color.soft)
                if left > 1 { Text("\(left - 1) venter etter denne").font(.subheadline).foregroundStyle(Color.soft) }
            }
            Spacer(minLength: 0)
        }.padding(20).frame(maxWidth: .infinity, maxHeight: .infinity).onAppear { down = true }
    }
}
