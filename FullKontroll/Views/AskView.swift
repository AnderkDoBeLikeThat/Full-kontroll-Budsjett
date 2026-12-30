import SwiftUI

struct AskView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var text = Demo.question ?? ""
    @State private var answer: Answer?
    @FocusState private var focused: Bool
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        TextField("Hvor mye brukte jeg på …", text: $text).submitLabel(.search).focused($focused).onSubmit(go)
                        if !text.isEmpty { Button { text = ""; answer = nil; focused = true } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.soft).frame(width: 36, height: 44) }.accessibilityLabel("Tøm") }
                        Button(action: go) { Image(systemName: "arrow.up").font(.headline).foregroundStyle(Color.onBrand).frame(width: 40, height: 40).background(Color.brand, in: Circle()) }.accessibilityLabel("Spør").disabled(text.isEmpty)
                    }.padding(.leading, 16).padding(.trailing, 7).padding(.vertical, 6).background(Color.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    if let a = answer { result(a) } else {
                        Text("Du kan for eksempel spørre").font(.subheadline.weight(.semibold)).foregroundStyle(Color.soft).padding(.top, 6)
                        ForEach(Ask.examples, id: \.self) { e in
                            Button { text = e; go() } label: { HStack { Text(e).multilineTextAlignment(.leading); Spacer(); Image(systemName: "arrow.up.left").foregroundStyle(Color.soft) }.card(14) }.buttonStyle(.plain)
                        }
                        Text("Svaret regnes ut fra dine egne kvitteringer, på telefonen.").font(.footnote).foregroundStyle(Color.soft)
                    }
                }.padding(20)
            }.hideKeyboardOnScroll().screen().navigationTitle("Spør").navigationBarTitleDisplayMode(.inline).routes()
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Lukk") { dismiss() } } }
        }.onAppear { if text.isEmpty { focused = true } else { go() } }
    }
    private func go() { let t = text.trimmingCharacters(in: .whitespaces); guard !t.isEmpty else { return }; focused = false; withAnimation(.snappy) { answer = Ask.answer(t, data: store.data) } }

    @ViewBuilder private func result(_ a: Answer) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(a.headline).figure(38).foregroundStyle(a.found ? Color.brand : Color.ink)
            Text(a.detail).fixedSize(horizontal: false, vertical: true)
            if !a.found { Text("Prøv å skrive varen, butikken eller prosjektet slik det heter i appen.").font(.subheadline).foregroundStyle(Color.soft) }
        }.card(18)
        if let p = a.product { NavigationLink(value: Route.product(p)) { Text("Åpne varen") }.buttonStyle(PrimaryButton(quiet: true)) }
        else if let g = a.group { NavigationLink(value: Route.group(g, a.period, nil)) { Text("Åpne \(g.lowercased())") }.buttonStyle(PrimaryButton(quiet: true)) }
        if a.rows.count > 1 {
            VStack(spacing: 0) { ForEach(Array(a.rows.enumerated()), id: \.offset) { i, r in HStack(alignment: .firstTextBaseline) { Text(r.title); Spacer(minLength: 12); Text(r.value).fontWeight(.semibold).monospacedDigit().multilineTextAlignment(.trailing) }.padding(.vertical, 10); if i < a.rows.count - 1 { Divider().overlay(Color.line) } } }.card(14)
        }
        let list = a.receipts.prefix(10).compactMap { id in store.data.receipts.first { $0.id == id } }
        if !list.isEmpty { Heading("Kvitteringer"); ReceiptRows(receipts: Array(list)) }
    }
}
