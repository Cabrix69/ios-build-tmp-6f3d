import Foundation
import UserNotifications

final class NotificationService {
    static let shared = NotificationService()

    private var requested = false

    func requestPermission() {
        guard !requested else { return }
        requested = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    private let summaryID = "abt.daily.summary"

    func scheduleDailySummary(enabled: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [summaryID])
        guard enabled else { return }
        requestPermission()
        let content = UNMutableNotificationContent()
        content.title = "Riepilogo ABT Wallet"
        content.body = "Apri l'app per vedere l'andamento del portafoglio."
        content.sound = .default
        var components = DateComponents()
        components.hour = 21
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: summaryID, content: content, trigger: trigger))
    }

    func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
