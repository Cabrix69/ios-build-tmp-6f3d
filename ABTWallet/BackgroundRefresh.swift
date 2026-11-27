import SwiftUI
import UIKit
import BackgroundTasks
import UserNotifications

/// Registra il refresh in background: controlla avvisi di prezzo e nuove news
/// quando iOS concede tempo di esecuzione (BGAppRefreshTask).
final class AppDelegate: NSObject, UIApplicationDelegate {
    static let refreshTaskID = "com.abt.wallet.refresh"

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationService.shared
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTaskID, using: nil) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Self.handle(refresh)
        }
        if AppStore.shared.dailySummary
            || !AppStore.shared.priceAlerts.isEmpty
            || AppStore.shared.newsNotificationsEnabled {
            NotificationService.shared.requestPermission()
        }
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        Self.schedule()
    }

    func application(_ application: UIApplication,
                     performActionFor shortcutItem: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        switch shortcutItem.type {
        case "com.abt.wallet.convert":
            NotificationCenter.default.post(name: .abtQuickAction, object: "convert")
            completionHandler(true)
        case "com.abt.wallet.cards":
            NotificationCenter.default.post(name: .abtQuickAction, object: "cards")
            completionHandler(true)
        case "com.abt.wallet.tools":
            NotificationCenter.default.post(name: .abtQuickAction, object: "tools")
            completionHandler(true)
        default:
            completionHandler(false)
        }
    }

    static func schedule() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: refreshTaskID)
        let request = BGAppRefreshTaskRequest(identifier: refreshTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            print("ABT: refresh in background non pianificato - \(error.localizedDescription)")
        }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        schedule()
        let work = Task { @MainActor in
            await AppStore.shared.performBackgroundRefresh()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            work.cancel()
        }
    }
}
