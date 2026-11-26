import Foundation
import UserNotifications

final class NotificationService: NSObject {
    static let shared = NotificationService()
    static let pendingNewsKey = "abt.pending.news"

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

    func notifyAlert(alert: PriceAlert, currentUSD: Double) {
        let content = UNMutableNotificationContent()
        content.title = "\(alert.symbol) \(alert.above ? "sopra" : "sotto") \(Fmt.price(alert.targetUSD))"
        content.body = "Prezzo attuale: \(Fmt.price(currentUSD))"
        content.sound = .default
        content.threadIdentifier = "abt.alerts"
        content.userInfo = ["kind": "alert", "coinID": alert.coinID]
        let request = UNNotificationRequest(identifier: "abt.alert.\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func notifyMove(alert: MoveAlert, change: Double) {
        let content = UNMutableNotificationContent()
        content.title = "\(alert.symbol) \(change >= 0 ? "+" : "") \(String(format: "%.1f", change))% in 24h"
        content.body = "Movimento oltre la soglia del \(String(format: "%.1f", alert.percent))%."
        content.sound = .default
        content.threadIdentifier = "abt.alerts"
        content.userInfo = ["kind": "alert", "coinID": alert.coinID]
        let request = UNNotificationRequest(identifier: "abt.move.\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    func notifyNews(_ item: NewsItem) {
        let content = UNMutableNotificationContent()
        content.title = "News · \(item.source)"
        content.body = item.title
        content.sound = .default
        content.threadIdentifier = "abt.news"
        content.userInfo = ["kind": "news", "url": item.url]
        let request = UNNotificationRequest(identifier: "abt.news.\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               willPresent notification: UNNotification,
                               withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .list])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               didReceive response: UNNotificationResponse,
                               withCompletionHandler completionHandler: @escaping () -> Void) {
        let info = response.notification.request.content.userInfo
        if info["kind"] as? String == "news" {
            UserDefaults.standard.set(true, forKey: NotificationService.pendingNewsKey)
            NotificationCenter.default.post(name: .abtOpenNews, object: nil)
        }
        completionHandler()
    }
}

extension Notification.Name {
    static let abtOpenNews = Notification.Name("abt.openNews")
}
