import SwiftUI
import WebKit

/// Utsnitt av kvitteringen med varen markert, så du ser hva det faktisk gjelder.
struct ReceiptPeek: View {
    @EnvironmentObject var store: Store
    var product: UUID
    var height: CGFloat = 260
    var body: some View {
        if let (r, l) = store.data.lastPurchase(of: product) {
            VStack(alignment: .leading, spacing: 0) {
                if r.pages.indices.contains(l.page), let image = Storage.image(r.pages[l.page]) {
                    ZoomImage(image: image, focus: l.box).frame(height: height).background(Color.raised).clipped().accessibilityLabel("Kvitteringen med varen markert")
                    Divider().overlay(Color.line)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(l.name).font(.headline)
                    Text("\(r.store), \(Fmt.date(r.date))").font(.subheadline).foregroundStyle(Color.soft)
                    if l.hasPrice {
                        Text(l.quantity == 1 ? Fmt.kr(l.total) : "\(Fmt.qty(l.quantity, l.unit)) à \(Fmt.kr(l.unitPrice)), til sammen \(Fmt.kr(l.total))").font(.subheadline.weight(.semibold)).monospacedDigit()
                    }
                }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
            }.surface().clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }
}

/// Én ukjent vare om gangen: se kvitteringen, finn varen hos butikken eller velg selv.
struct UnknownItem: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State var product: Product
    @State private var skipped: Set<UUID> = []
    @State private var finding: Product?
    @State private var editing: Product?
    @State private var receipt: ReceiptID?
    private struct ReceiptID: Identifiable { var id: UUID }

    var body: some View {
        let list = store.data.unsorted
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ReceiptPeek(product: product.id).id(product.id)
                    let shop = store.data.lastPurchase(of: product.id)?.receipt.store ?? ""
                    Button { finding = product } label: { Label(shop.isEmpty ? "Finn varen på nettet" : "Finn varen hos \(shop)", systemImage: "magnifyingglass") }.buttonStyle(PrimaryButton())
                    Button { editing = product } label: { Label("Jeg vet hva det er", systemImage: "pencil") }.buttonStyle(PrimaryButton(quiet: true))
                    if let r = store.data.lastPurchase(of: product.id)?.receipt { Button { receipt = ReceiptID(id: r.id) } label: { Label("Se hele kvitteringen", systemImage: "doc.text.image") }.buttonStyle(PrimaryButton(quiet: true)) }
                    if list.contains(where: { $0.id != product.id && !skipped.contains($0.id) }) { Button("Hopp over") { skipped.insert(product.id); next() }.frame(maxWidth: .infinity, minHeight: 44) }
                }.padding(20)
            }
            .screen().navigationTitle("Hva er dette?").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Lukk") { dismiss() } } }
            .sheet(item: $finding, onDismiss: check) { FindProduct(product: $0).environmentObject(store) }
            .sheet(item: $editing, onDismiss: check) { ProductEditor(product: $0).environmentObject(store) }
            .sheet(item: $receipt) { r in NavigationStack { ReceiptDetail(id: r.id).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Lukk") { receipt = nil } } } }.environmentObject(store) }
        }
    }
    private func check() { if !store.data.unsorted.contains(where: { $0.id == product.id }) { next() } }
    private func next() {
        if let n = store.data.unsorted.first(where: { $0.id != product.id && !skipped.contains($0.id) }) { withAnimation { product = n } } else { dismiss() }
    }
}

/// Nettsiden til butikken, med forslag til hvilken vare det er. Bare navnet på varen sendes, og bare når du åpner dette.
struct FindProduct: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    var product: Product
    @StateObject private var web = ShopWeb()
    @State private var text = ""
    @State private var wide = false
    @AppStorage("søkemotor") private var engine: Lookup.Engine = .google
    @State private var blocked = false
    @FocusState private var typing: Bool

    private var bought: (receipt: Receipt, line: ReceiptLine)? { store.data.lastPurchase(of: product.id) }
    private var shop: String { bought?.receipt.store ?? "" }
    private var type: StoreType { bought?.receipt.storeType ?? .annet }
    private var original: String { bought?.line.name ?? product.name }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    if let b = bought, let i = crop(b.receipt, b.line) {
                        Image(uiImage: i).resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 64).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 10)).accessibilityLabel("På kvitteringen: \(original)")
                    }
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Color.soft).accessibilityHidden(true)
                        TextField("Søk etter varen", text: $text).focused($typing).submitLabel(.search).onSubmit(go).autocorrectionDisabled()
                        if web.loading { ProgressView() }
                        Menu {
                            Picker("Søk med", selection: $engine) { ForEach(Lookup.Engine.allCases) { Text($0.rawValue).tag($0) } }
                        } label: { Text(used.rawValue).font(.footnote.weight(.semibold)).frame(minHeight: 40) }.accessibilityLabel("Søk med \(used.rawValue)")
                    }.padding(.horizontal, 12).frame(minHeight: 44).background(Color.raised, in: RoundedRectangle(cornerRadius: 12))
                }.padding(.horizontal, 14).padding(.vertical, 10)
                Divider().overlay(Color.line)
                ZStack {
                    WebBox(web: web)
                    if web.failed { Empty(symbol: "wifi.slash", title: "Fikk ikke åpnet siden", text: "Sjekk at telefonen er på nett.", button: "Prøv igjen", action: go).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.paper) }
                }
                Divider().overlay(Color.line)
                bottom.padding(14).background(Color.paper)
            }
            .background(Color.paper).navigationTitle(shop.isEmpty || wide ? "Finn varen" : "Finn varen hos \(shop)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Lukk") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { Button { web.view.goBack() } label: { Label("Tilbake", systemImage: "chevron.left") }.disabled(!web.canGoBack) }
            }
        }
        .interactiveDismissDisabled()
        .onAppear { if text.isEmpty { text = query; go() } }
        .onDisappear { web.stop() }
        .onChange(of: engine) { blocked = false; go() }
        .onChange(of: web.page.url) { _, u in if Lookup.isBlocked(u), !blocked { blocked = true; go() } }
    }
    private var used: Lookup.Engine { blocked ? .duck : engine }

    /// Navnet, med varegruppen når den hjelper.
    private var query: String {
        let n = Lookup.words(original)
        guard !Catalog.looseGroups.contains(product.group), let g = product.group.split(separator: " ").first.map({ $0.lowercased() }), !n.lowercased().contains(g.prefix(5)), n.split(separator: " ").count < 3 else { return n }
        return n + " " + g
    }

    @ViewBuilder private var bottom: some View {
        if let name = Lookup.product(web.page) {
            let p = Lookup.price(web.page.price), paid = bought.flatMap { $0.line.hasPrice ? $0.line.unitPrice : nil }
            VStack(alignment: .leading, spacing: 10) {
                Text(name).font(.headline).lineLimit(2)
                if let p { Text(p == paid ? "\(Fmt.kr(p)), samme pris som på kvitteringen" : "\(Fmt.kr(p)) nå" + (paid.map { ", du betalte \(Fmt.kr($0))" } ?? "")).font(.subheadline).foregroundStyle(p == paid ? Color.good : Color.soft) }
                Button("Dette er varen") { choose(name) }.buttonStyle(PrimaryButton())
            }.frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let hits = Lookup.hits(web.page, name: original, store: wide ? "" : shop, type: wide ? .annet : type)
            VStack(alignment: .leading, spacing: 8) {
                if hits.isEmpty {
                    Text(web.loading ? "Leter etter varen …" : "Trykk på varen i listen, eller endre søket.").font(.subheadline).foregroundStyle(Color.soft)
                } else {
                    Text("Ligner mest på kvitteringen").font(.subheadline.weight(.semibold)).foregroundStyle(Color.soft)
                    ForEach(hits) { h in
                        Button { web.open(URL(string: h.url)) } label: {
                            HStack { Text(h.title).font(.body.weight(.medium)).foregroundStyle(Color.ink).lineLimit(2).multilineTextAlignment(.leading); Spacer(minLength: 8); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.soft) }
                                .padding(.horizontal, 12).frame(minHeight: 46).background(Color.card, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain)
                    }
                }
                HStack {
                    Text("Bare navnet på varen sendes til \(used.rawValue).").font(.footnote).foregroundStyle(Color.soft)
                    Spacer(minLength: 8)
                    if !Lookup.domains(shop, type: type).isEmpty { Button(wide ? "Bare \(shop)" : "Søk i alle butikker") { wide.toggle(); go() }.font(.footnote.weight(.semibold)).frame(minHeight: 36) }
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func go() { typing = false; web.open(Lookup.search(text, store: wide ? "" : shop, type: type, wide: wide, engine: used)) }
    private func choose(_ name: String) {
        let link = web.page.url.hasPrefix("https://") ? web.page.url : nil, crumbs = web.page.crumbs
        store.update { $0.identify(product.id, name: name, link: link, crumbs: crumbs) }
        Haptic.success(); store.say("Appen kjenner igjen varen neste gang"); dismiss()
    }
    private func crop(_ r: Receipt, _ l: ReceiptLine) -> UIImage? {
        guard let b = l.box, r.pages.indices.contains(l.page) else { return nil }
        return Storage.image(r.pages[l.page])?.crop(b, padding: 0.35)
    }
}

/// Vanlig nettside inne i appen. Leser bare navn, pris og lenker på siden du ser på.
@MainActor
final class ShopWeb: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published private(set) var page = Lookup.Page()
    @Published private(set) var loading = false
    @Published private(set) var failed = false
    @Published private(set) var canGoBack = false
    private var reader: Task<Void, Never>?

    lazy var view: WKWebView = {
        let v = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        v.navigationDelegate = self; v.uiDelegate = self; v.allowsBackForwardNavigationGestures = true
        return v
    }()

    func open(_ url: URL?) {
        guard let url else { return }
        failed = false; loading = true; page = Lookup.Page()
        view.load(URLRequest(url: url, timeoutInterval: 25))
        // Mange nettbutikker fyller inn innholdet etter at siden er lastet, så siden leses jevnlig.
        reader?.cancel()
        reader = Task { [weak self] in while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(900)); await self?.read() } }
    }
    func stop() { reader?.cancel(); view.stopLoading() }

    private func read() async {
        guard let s = try? await view.evaluateJavaScript(Self.script) as? String, let raw = s.data(using: .utf8), let p = try? JSONDecoder().decode(Lookup.Page.self, from: raw) else { return }
        if p != page { page = p }
        if loading != view.isLoading { loading = view.isLoading }
        if canGoBack != view.canGoBack { canGoBack = view.canGoBack }
    }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { loading = false; failed = false; Task { await read() } }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { stopped(e) }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { stopped(e) }
    private func stopped(_ e: Error) { loading = false; let c = (e as NSError).code; if c != NSURLErrorCancelled && c != 102 { failed = true } }
    /// Bare vanlige nettsider. Lenker som prøver å åpne andre apper, stoppes.
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction) async -> WKNavigationActionPolicy {
        ["https", "http", "about"].contains(a.request.url?.scheme?.lowercased() ?? "") ? .allow : .cancel
    }
    /// Lenker som vil ha ny fane, åpnes her.
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if a.targetFrame == nil { w.load(a.request) }
        return nil
    }

    private static let script = #"""
    (function () {
      var o = { url: location.href, crumbs: [], links: [] };
      function text(v) { return typeof v === 'string' ? v.trim().slice(0, 200) : (typeof v === 'number' ? String(v) : null); }
      function price(f) { if (Array.isArray(f)) f = f[0]; if (!f) return null; return text(f.price) || text(f.lowPrice) || price(f.priceSpecification || f.offers); }
      function walk(x, d) {
        if (!x || d > 5) return;
        if (Array.isArray(x)) { x.slice(0, 60).forEach(function (y) { walk(y, d + 1); }); return; }
        if (typeof x !== 'object') return;
        var t = [].concat(x['@type'] || []);
        if (!o.name && (t.indexOf('Product') >= 0 || t.indexOf('ProductGroup') >= 0) && text(x.name)) { o.name = text(x.name); o.price = price(x.offers) || price((x.hasVariant || [])[0] && x.hasVariant[0].offers); }
        if (t.indexOf('BreadcrumbList') >= 0) { (x.itemListElement || []).forEach(function (e) { var n = text(e.name) || (e.item && text(e.item.name)); if (n) o.crumbs.push(n); }); return; }
        if (t.indexOf('ItemList') >= 0) return;
        if (x['@graph']) walk(x['@graph'], d + 1);
        if (x.mainEntity) walk(x.mainEntity, d + 1);
      }
      document.querySelectorAll('script[type="application/ld+json"]').forEach(function (s) { try { walk(JSON.parse(s.textContent), 0); } catch (e) {} });
      function meta(n) { var m = document.querySelector('meta[property="' + n + '"],meta[name="' + n + '"]'); return m ? text(m.content) : null; }
      var h = document.querySelector('h1');
      o.heading = (h && text(h.innerText)) || meta('og:title') || text(document.title);
      if (!o.name && /product/.test(meta('og:type') || '')) o.name = meta('og:title');
      if (!o.price) { var p = document.querySelector('[itemprop=price]'); o.price = meta('product:price:amount') || meta('og:price:amount') || (p && (text(p.getAttribute('content')) || text(p.innerText))); }
      o.crumbs = o.crumbs.slice(0, 10);
      var a = document.links;
      for (var i = 0; i < a.length && o.links.length < 150; i++) {
        var h3 = a[i].querySelector('h3'), t = ((h3 || a[i]).innerText || '').trim(), u = a[i].href;
        if (t.length < 5 || t.length > 200 || !/^http/.test(u)) continue;
        var m = /google\.|duckduckgo/.test(a[i].hostname) && u.match(/[?&](?:uddg|url|q)=(http[^&]+)/); if (m) { try { u = decodeURIComponent(m[1]); } catch (e) {} }
        o.links.push({ text: t.slice(0, 160), url: u });
      }
      return JSON.stringify(o);
    })()
    """#
}

private struct WebBox: UIViewRepresentable {
    var web: ShopWeb
    func makeUIView(context: Context) -> WKWebView { web.view }
    func updateUIView(_ v: WKWebView, context: Context) {}
}
