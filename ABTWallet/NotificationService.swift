import Foundation
import UserNotifications

final class NotificationService: NSObject {
    static let shared = NotificationService()
    static let pendingNewsKey = "abt.pending.news"
    static let pendingPayKey = "abt.pending.pay"
    static let payCategory = "abt.pay"
    static let payAction = "abt.pay.now"

    /// Azione "Paga ora" sulle notifiche dei pagamenti ricorrenti.
    func registerCategories() {
        let pay = UNNotificationAction(
            identifier: Self.payAction,
            title: "Paga ora",
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.payCategory,
            actions: [pay],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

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

    // MARK: Notifiche di pagamento

    static let paymentNotificationsKey = "abt.payment.notifications"

    /// Attive di default: la chiave esiste solo dopo una scelta esplicita nel laboratorio.
    static var paymentNotificationsEnabled: Bool {
        get {
            guard UserDefaults.standard.object(forKey: paymentNotificationsKey) != nil else { return true }
            return UserDefaults.standard.bool(forKey: paymentNotificationsKey)
        }
        set { UserDefaults.standard.set(newValue, forKey: paymentNotificationsKey) }
    }

    /// Vera notifica locale iOS: banner, suono e voce nel Centro Notifiche.
    func notifyPayment(amount: Double,
                       currency: String,
                       symbol: String,
                       last4: String,
                       merchant: String? = nil,
                       category: String? = nil) {
        guard Self.paymentNotificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Pagamento completato"
        content.subtitle = "\(symbol) •••• \(last4)"
        var body = Fmt.currency(amount, code: currency, decimals: 2)
        if let merchant, !merchant.isEmpty {
            body = "\(merchant) · \(body)"
        }
        body += " · \(PaymentCategory.from(category).label)"
        content.body = body
        content.sound = .default
        content.threadIdentifier = "abt.payments"
        content.userInfo = ["kind": "payment"]
        authorizeIfNeeded {
            let request = UNNotificationRequest(
                identifier: "abt.payment.\(UUID().uuidString)",
                content: content,
                trigger: nil
            )
            UNUserNotificationCenter.current().add(request)
        }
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

    // MARK: Promemoria programmati (arrivano anche ad app chiusa)

    private let weeklyID = "abt.weekly.summary"
    private let recurringPrefix = "abt.recurring."

    func scheduleWeeklySummary(enabled: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [weeklyID])
        guard enabled else { return }
        requestPermission()
        let content = UNMutableNotificationContent()
        content.title = "Riepilogo settimanale"
        content.body = "Andamento, pagamenti e conversioni degli ultimi 7 giorni."
        content.sound = .default
        content.threadIdentifier = "abt.summary"
        var components = DateComponents()
        components.weekday = 2
        components.hour = 9
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        center.add(UNNotificationRequest(identifier: weeklyID, content: content, trigger: trigger))
    }

    func scheduleRecurringReminders(_ items: [RecurringPayment]) {
        let center = UNUserNotificationCenter.current()
        let ids = items.map { recurringPrefix + $0.id.uuidString }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        let active = items.filter { $0.enabled }
        guard !active.isEmpty else { return }
        requestPermission()
        for item in active {
            let content = UNMutableNotificationContent()
            content.title = "Pagamento ricorrente"
            content.body = "\(item.merchant): \(Fmt.currency(item.amount, code: item.currency, decimals: 2)) previsto oggi."
            content.sound = .default
            content.threadIdentifier = "abt.recurring"
            content.categoryIdentifier = Self.payCategory
            var components = DateComponents()
            components.day = min(max(item.dayOfMonth, 1), 28)
            components.hour = 9
            components.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            center.add(UNNotificationRequest(identifier: recurringPrefix + item.id.uuidString, content: content, trigger: trigger))
        }
    }

    /// Richiede di nuovo l'autorizzazione se l'utente non ha ancora risposto.
    func authorizeIfNeeded(_ completion: (() -> Void)? = nil) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
                    completion?()
                }
            } else {
                completion?()
            }
        }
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
        if response.actionIdentifier == NotificationService.payAction
            || response.notification.request.content.categoryIdentifier == NotificationService.payCategory {
            UserDefaults.standard.set(true, forKey: NotificationService.pendingPayKey)
            NotificationCenter.default.post(name: .abtOpenPay, object: nil)
        }
        completionHandler()
    }
}

extension Notification.Name {
    static let abtOpenNews = Notification.Name("abt.openNews")
    static let abtOpenPay = Notification.Name("abt.openPay")
}
