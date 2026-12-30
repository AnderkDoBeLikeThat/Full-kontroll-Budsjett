import SwiftUI

struct Onboarding: View {
    @EnvironmentObject var store: Store
    @State private var income: Ore?
    @State private var step = 0

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if step == 0 { intro } else { start }
                }.padding(24).padding(.top, 24)
            }.hideKeyboardOnScroll()
            VStack(spacing: 6) {
                Button(step == 0 ? "Kom i gang" : "Start") { step == 0 ? withAnimation(.snappy) { step = 1 } : finish() }.buttonStyle(PrimaryButton())
                if step == 1 { Button("Hopp over") { income = nil; finish() }.font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand).frame(minHeight: 44) }
            }.padding(20)
        }.screen()
    }

    private var intro: some View {
        Group {
            Text("Full kontroll\nfra første kvittering").font(.system(.largeTitle, design: .rounded).weight(.bold)).fixedSize(horizontal: false, vertical: true)
            point("viewfinder", "Ta bilde, så er det ført", "Appen leser butikk, dato, sum og hver eneste vare. Er den i tvil, spør den deg.")
            point("square.stack.3d.up.fill", "Like varer samles", "Se hvor mye du har brukt på fugemasse eller rømme, uansett hvor du kjøpte det.")
            point("folder.fill", "Prosjekter for alt", "Oppussing, ferie eller hverdag. Hvert prosjekt har egne kvitteringer og egen oversikt.")
            point("lock.shield.fill", "Blir på telefonen", "Ingen innlogging. Kvitteringene leses her, og ingenting sendes til oss.")
        }
    }

    private var start: some View {
        Group {
            Text("Hva får du inn i måneden?").font(.system(.largeTitle, design: .rounded).weight(.bold)).fixedSize(horizontal: false, vertical: true)
            Text("Da kan appen vise hva du trygt kan bruke hver dag. Du kan endre det senere, eller hoppe over.").foregroundStyle(Color.soft)
            AmountField(title: "Inntekt per måned", ore: $income, big: true).card(22)
        }
    }

    private func point(_ s: String, _ t: String, _ d: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Badge(symbol: s, color: .brand, size: 44)
            VStack(alignment: .leading, spacing: 3) { Text(t).font(.headline); Text(d).font(.subheadline).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true) }
        }.accessibilityElement(children: .combine)
    }

    private func finish() {
        store.update { d in
            if let i = income, i > 0 {
                let start = Fmt.calendar.date(byAdding: .hour, value: 12, to: Period.month(containing: Date()).start)!
                d.recurring.append(Recurring(title: "Inntekt", amount: i, isIncome: true, categoryID: "lonn", start: start))
            }
            d.settings.onboarded = true
        }
        store.tick()
    }
}
