import SwiftUI

extension Color {
    private static func dynamic(_ l: UInt32, _ d: UInt32) -> Color {
        func c(_ v: UInt32) -> UIColor { UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1) }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? c(d) : c(l) })
    }
    static let paper = dynamic(0xF3F5F1, 0x0D1311)
    static let card = dynamic(0xFFFFFF, 0x182120)
    static let raised = dynamic(0xE8ECE6, 0x243030)
    static let ink = dynamic(0x14211C, 0xF0F4F1)
    static let soft = dynamic(0x5A6A62, 0x9FB0A8)
    static let line = dynamic(0xDDE3DB, 0x2A3735)
    static let brand = dynamic(0x0B6B4F, 0x3FC796)
    static let brandDeep = dynamic(0x0A4B39, 0x11573F)
    static let brandLight = dynamic(0x12805F, 0x17674C)
    static let good = dynamic(0x1B7F4B, 0x55D08B)
    static let warn = dynamic(0xA85B00, 0xF2B24B)
    static let bad = dynamic(0xB3322B, 0xFF7D72)
    static let shade = Color(UIColor { $0.userInterfaceStyle == .dark ? .clear : UIColor(red: 0.05, green: 0.2, blue: 0.14, alpha: 0.075) })
    static let onBrand = dynamic(0xFFFFFF, 0x06231A)

    static let palette: [Color] = [
        dynamic(0x1F8A5B, 0x4CC38A), dynamic(0xC2621B, 0xF09A5A), dynamic(0x2F6FB3, 0x6CAEF0), dynamic(0xB08900, 0xE8C24A),
        dynamic(0x4B5FC4, 0x8D9DF5), dynamic(0xC4453C, 0xF5857C), dynamic(0x7B4BB3, 0xB48BEA), dynamic(0xB23A74, 0xF07FB0),
        dynamic(0xC24E5E, 0xF58A98), dynamic(0x1C8C94, 0x55C8D0), dynamic(0x5C8A1F, 0x9CCB57), dynamic(0x5D6B74, 0x9FB0BA)
    ]
    static func tint(_ i: Int) -> Color { palette[((i % palette.count) + palette.count) % palette.count] }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
            .surface()
    }
}

extension View {
    func card(_ padding: CGFloat = 16) -> some View { modifier(CardStyle(padding: padding)) }
    /// Hvit flate med svak skygge, så kortene løfter seg fra bakgrunnen.
    func surface(_ radius: CGFloat = 18) -> some View {
        background { RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.card).shadow(color: .shade, radius: 9, y: 3) }
    }
    func screen() -> some View { background(Color.paper.ignoresSafeArea()).foregroundStyle(Color.ink) }
    /// Store tall: avrundede og like brede sifre.
    func figure(_ size: CGFloat, _ weight: Font.Weight = .bold) -> some View { modifier(Figure(size: size, weight: weight)) }
    func hideKeyboardOnScroll() -> some View { scrollDismissesKeyboard(.interactively) }
}

private struct Figure: ViewModifier {
    @ScaledMetric var size: CGFloat
    var weight: Font.Weight
    init(size: CGFloat, weight: Font.Weight) { _size = ScaledMetric(wrappedValue: size, relativeTo: .title); self.weight = weight }
    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: .rounded)).monospacedDigit().minimumScaleFactor(0.55).lineLimit(1)
    }
}

struct Badge: View {
    var symbol: String
    var color: Color
    var size: CGFloat = 40
    var solid = false
    var body: some View {
        Image(systemName: symbol).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(solid ? Color.white : color)
            .frame(width: size, height: size).background(solid ? AnyShapeStyle(color.gradient) : AnyShapeStyle(color.opacity(0.15)), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct EmojiBadge: View {
    var emoji: String
    var size: CGFloat = 40
    var body: some View {
        Text(emoji).font(.system(size: size * 0.52)).frame(width: size, height: size)
            .background(Color.raised, in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)).accessibilityHidden(true)
    }
}

struct Meter: View {
    var value: Double
    var color: Color
    var height: CGFloat = 8
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.raised)
                if value > 0 { Capsule().fill(value > 1 ? Color.bad : color).frame(width: max(height, g.size.width * min(1, value))) }
            }
        }.frame(height: height).accessibilityElement().accessibilityLabel("Brukt").accessibilityValue("\(Int((value * 100).rounded())) prosent")
    }
}

struct Heading: View {
    var text: String
    var action: (() -> Void)?
    var actionTitle = "Se alt"
    init(_ t: String, actionTitle: String = "Se alt", action: (() -> Void)? = nil) { text = t; self.action = action; self.actionTitle = actionTitle }
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
            Spacer()
            if let action { Button(actionTitle, action: action).font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 32) }
        }.padding(.top, 10)
    }
}

struct PrimaryButton: ButtonStyle {
    var quiet = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 30).padding(.vertical, 11).padding(.horizontal, 14)
            .foregroundStyle(quiet ? Color.brand : Color.onBrand)
            .background(quiet ? AnyShapeStyle(Color.brand.opacity(0.13)) : AnyShapeStyle(Color.brand), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
    }
}

struct Chip: View {
    var text: String
    var symbol: String?
    var on = false
    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol).font(.footnote.weight(.semibold)) }
            Text(text).font(.subheadline.weight(.medium)).lineLimit(1)
        }
        .padding(.horizontal, 13).padding(.vertical, 6).frame(minHeight: 36).fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(on ? Color.onBrand : Color.ink)
        .background(on ? Color.brand : Color.card, in: Capsule())
        .overlay { if !on { Capsule().strokeBorder(Color.line) } }
        .contentShape(Capsule())
    }
}

/// Rad med ikon, tittel, undertekst og beløp. Brukes i alle lister.
struct ListRow<Icon: View>: View {
    var title: String
    var subtitle: String?
    var value: String?
    var valueNote: String?
    var valueColor: Color = .ink
    var chevron = false
    @ViewBuilder var icon: Icon
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            icon
            let texts = VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.medium)).lineLimit(typeSize.isAccessibilitySize ? 4 : 2)
                if let subtitle, !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(Color.soft).lineLimit(typeSize.isAccessibilitySize ? 5 : 2) }
            }
            let amounts = VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                if let value { Text(value).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(valueColor).lineLimit(1) }
                if let valueNote { Text(valueNote).font(.footnote).foregroundStyle(Color.soft).lineLimit(1) }
            }
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) { texts; amounts }
                Spacer(minLength: 0)
            } else {
                texts
                Spacer(minLength: 8)
                amounts.layoutPriority(1)
            }
            if chevron { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.soft.opacity(0.7)).accessibilityHidden(true) }
        }
        .frame(minHeight: 46).contentShape(Rectangle()).accessibilityElement(children: .combine)
    }
}

/// Kort med rader og tynne streker mellom.
struct RowCard<Data: RandomAccessCollection, Row: View>: View where Data.Element: Identifiable {
    var items: Data
    @ViewBuilder var row: (Data.Element) -> Row
    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(items) { i in
                row(i).padding(.vertical, 8)
                if i.id != items.last?.id { Divider().overlay(Color.line).padding(.leading, 52) }
            }
        }.padding(.horizontal, 14).padding(.vertical, 5)
            .surface()
    }
}

struct Empty: View {
    var symbol: String
    var title: String
    var text: String
    var button: String?
    var action: () -> Void = {}
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 38, weight: .medium)).foregroundStyle(Color.brand).padding(.bottom, 2).accessibilityHidden(true)
            Text(title).font(.title3.weight(.bold)).multilineTextAlignment(.center)
            Text(text).font(.subheadline).foregroundStyle(Color.soft).multilineTextAlignment(.center)
            if let button { Button(button, action: action).buttonStyle(PrimaryButton()).padding(.top, 6).frame(maxWidth: 280) }
        }.padding(.vertical, 34).padding(.horizontal, 22).frame(maxWidth: .infinity)
    }
}

/// Takket papirkant, som på en revet kvittering.
struct TornEdge: Shape {
    var tooth: CGFloat = 9
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - tooth))
        let n = max(1, Int((r.width / (tooth * 1.7)).rounded())), w = r.width / CGFloat(n)
        for i in 0..<n {
            let x = r.maxX - CGFloat(i) * w
            p.addLine(to: CGPoint(x: x - w / 2, y: r.maxY)); p.addLine(to: CGPoint(x: x - w, y: r.maxY - tooth))
        }
        p.closeSubpath(); return p
    }
}

/// Felt for kronebeløp.
struct AmountField: View {
    var title: String
    @Binding var ore: Ore?
    var big = false
    @State private var text = ""
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 6) {
            Group {
                if big { TextField("0", text: $text).figure(40) } else { TextField("0,00", text: $text).font(.body.weight(.semibold)).monospacedDigit() }
            }
            .keyboardType(.decimalPad).multilineTextAlignment(big ? .center : .trailing).focused($focused).accessibilityLabel(title)
            Text("kr").font(big ? .title2.weight(.semibold) : .body).foregroundStyle(Color.soft)
        }
        .onAppear { text = ore.map { shown($0) } ?? "" }
        .onChange(of: text) { _, t in if focused { ore = Fmt.parse(t) } }
        .onChange(of: ore) { _, o in if !focused { text = o.map { shown($0) } ?? "" } }
        .onChange(of: focused) { _, f in if !f { text = ore.map { shown($0) } ?? "" } }
    }
    private func shown(_ o: Ore) -> String { o % 100 == 0 ? "\(o / 100)" : Fmt.plain(o) }
}

struct FieldRow<Content: View>: View {
    var label: String
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 12) {
            Text(label).foregroundStyle(Color.soft).fixedSize()
            Spacer(minLength: 8)
            content
        }.frame(minHeight: 46)
    }
}

/// Bryter innholdet over flere linjer.
struct Flow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let r = arrange(proposal.width ?? 320, subviews); return CGSize(width: proposal.width ?? r.width, height: r.height)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, p) in arrange(b.width, subviews).points.enumerated() {
            subviews[i].place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: ProposedViewSize(width: min(b.width, subviews[i].sizeThatFits(.unspecified).width), height: nil))
        }
    }
    private func arrange(_ width: CGFloat, _ s: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var pts: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, h: CGFloat = 0, w: CGFloat = 0
        for v in s {
            let z = v.sizeThatFits(.unspecified)
            if x > 0 && x + z.width > width { x = 0; y += h + spacing; h = 0 }
            pts.append(CGPoint(x: x, y: y)); x += z.width + spacing; h = max(h, z.height); w = max(w, x - spacing)
        }
        return (pts, w, y + h)
    }
}

struct ShareItem: Identifiable { let id = UUID(); var url: URL }
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: [url], applicationActivities: nil) }
    func updateUIViewController(_ c: UIActivityViewController, context: Context) {}
}

struct SymbolColorPicker: View {
    @Binding var symbol: String
    @Binding var color: Int
    var symbols = Project.symbols
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 46), spacing: 8)], spacing: 8) {
                ForEach(symbols, id: \.self) { s in
                    Button { symbol = s } label: {
                        Image(systemName: s).font(.system(size: 18, weight: .semibold)).frame(width: 46, height: 46)
                            .foregroundStyle(s == symbol ? Color.white : Color.ink)
                            .background(s == symbol ? Color.tint(color) : Color.raised, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }.accessibilityLabel("Ikon").accessibilityAddTraits(s == symbol ? .isSelected : [])
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 38), spacing: 8)], spacing: 8) {
                ForEach(Color.palette.indices, id: \.self) { i in
                    Button { color = i } label: {
                        Circle().fill(Color.tint(i)).frame(width: 34, height: 34).padding(3).overlay { if i == color { Circle().strokeBorder(Color.ink, lineWidth: 2.5) } }
                    }.accessibilityLabel("Farge \(i + 1)").accessibilityAddTraits(i == color ? .isSelected : [])
                }
            }
        }.buttonStyle(.plain)
    }
}
