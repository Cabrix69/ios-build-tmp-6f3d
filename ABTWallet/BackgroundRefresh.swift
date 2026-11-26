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
