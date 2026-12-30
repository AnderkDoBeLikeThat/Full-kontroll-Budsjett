import Foundation
import UserNotifications

/// Lokale varsler for regninger, faste trekk, åpent kjøp og garantier.
enum Reminders {
    static func ask() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(_ d: AppData) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard d.settings.reminders else { return }
        var items: [(Date, String, String)] = []
        let c = Fmt.calendar, now = Date()
        func add(_ date: Date?, daysBefore: Int, _ title: String, _ body: String) {
            guard let date, let day = c.date(byAdding: .day, value: -daysBefore, to: date),
                  let at = c.date(bySettingHour: 9, minute: 0, second: 0, of: day), at > now else { return }
            items.append((at, title, body))
        }
        for r in d.unpaidInvoices() {
            add(r.invoice?.due, daysBefore: 2, "Regning forfaller snart", "\(r.store): \(Fmt.kr(r.total)) forfaller \(Fmt.dayMonth(r.invoice?.due ?? r.date)).")
            add(r.invoice?.due, daysBefore: 0, "Regning forfaller i dag", "\(r.store): \(Fmt.kr(r.total)).")
        }
        for r in d.recurring where r.active && r.remind && !r.isIncome {
            add(r.next(c), daysBefore: 1, "Fast trekk i morgen", "\(r.title): \(Fmt.kr(r.amount)).")
        }
        for r in d.receipts {
            add(r.returnBy, daysBefore: 3, "Siste sjanse til å bytte", "Åpent kjøp hos \(r.store) går ut \(Fmt.dayMonth(r.returnBy ?? now)).")
            add(r.warrantyUntil, daysBefore: 30, "Garantien går snart ut", "Kjøpet hos \(r.store) fra \(Fmt.date(r.date)) er dekket til \(Fmt.date(r.warrantyUntil ?? now)).")
        }
        // iOS tillater høyst 64 ventende varsler.
        for (i, x) in items.sorted(by: { $0.0 < $1.0 }).prefix(60).enumerated() {
            let n = UNMutableNotificationContent(); n.title = x.1; n.body = x.2; n.sound = .default
            let when = c.dateComponents([.year, .month, .day, .hour, .minute], from: x.0)
            center.add(UNNotificationRequest(identifier: "fk-\(i)", content: n, trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}
