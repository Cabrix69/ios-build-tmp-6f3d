import SwiftUI
import UIKit
import BackgroundTasks
import UserNotifications

/// Registra il refresh in background: controlla avvisi di prezzo e di movimento,
/// aggiorna le news e riprogramma i promemoria quando iOS concede tempo di esecuzione.
final class AppDelegate: NSObject, UIApplicationDelegate {
    static let refreshTaskID = "com.abt.wallet.refresh"
    static let processingTaskID = "com.abt.wallet.processing"

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = NotificationService.shared
        NotificationService.shared.registerCategories()
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshTaskID, using: nil) { task in
            guard let refresh = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Self.handle(refresh)
        }
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.processingTaskID, using: nil) { task in
            guard let processing = task as? BGProcessingTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Self.handleProcessing(processing)
        }
        // Il permesso notifiche si chiede solo quando l'utente attiva un avviso,
        // non a ogni avvio: niente dialoghi di sistema prima dell'onboarding.
        Self.refreshSchedules()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        Self.schedule()
        Self.refreshSchedules()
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

    /// Programma i promemoria locali che iOS consegna anche con l'app chiusa.
    static func refreshSchedules() {
        Task { @MainActor in
            NotificationService.shared.scheduleDailySummary(enabled: AppStore.shared.dailySummary)
            NotificationService.shared.scheduleWeeklySummary(enabled: AppStore.shared.dailySummary)
            NotificationService.shared.scheduleRecurringReminders(AppStore.shared.recurringPayments)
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

        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: processingTaskID)
        let processing = BGProcessingTaskRequest(identifier: processingTaskID)
        processing.requiresNetworkConnectivity = true
        processing.requiresExternalPower = false
        processing.earliestBeginDate = Date(timeIntervalSinceNow: 30 * 60)
        do {
            try BGTaskScheduler.shared.submit(processing)
        } catch {
            print("ABT: elaborazione in background non pianificata - \(error.localizedDescription)")
        }
    }

    private static func run(_ task: BGTask) {
        schedule()
        let work = Task { @MainActor in
            await AppStore.shared.performBackgroundRefresh()
            task.setTaskCompleted(success: true)
        }
        task.expirationHandler = {
            work.cancel()
        }
    }

    private static func handle(_ task: BGAppRefreshTask) {
        run(task)
    }

    private static func handleProcessing(_ task: BGProcessingTask) {
        run(task)
    }
}
