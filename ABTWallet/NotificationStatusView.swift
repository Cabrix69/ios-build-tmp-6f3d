import SwiftUI
import UIKit
import UserNotifications

/// Stato reale delle notifiche: autorizzazione iOS, promemoria programmati
/// e riprogrammazione del controllo in background.
struct NotificationStatusView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var authorized = false
    @State private var statusLabel = "Verifica…"
    @State private var pendingCount = 0
    @State private var scheduled: [String] = []

    private var activeAlerts: Int {
        return store.priceAlerts.filter { $0.enabled }.count + store.moveAlerts.filter { $0.enabled }.count
    }

    var body: some View {
        SheetShell(title: "Notifiche", subtitle: "Stato e programmazione") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: authorized ? "bell.badge.fill" : "bell.slash.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(authorized ? Palette.positive : Palette.negative)
                            .frame(width: 40, height: 40)
                            .background(Palette.cardAlt, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(authorized ? "Notifiche autorizzate" : "Notifiche non autorizzate")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(statusLabel)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .abtCard()

                    HStack(spacing: 8) {
                        MetricCell(title: "Avvisi attivi", value: "\(activeAlerts)")
                        MetricCell(title: "Promemoria", value: "\(pendingCount)")
                    }

                    SettingsCard(title: "Programmati nel sistema") {
                        if scheduled.isEmpty {
                            Text("Nessun promemoria locale in coda.")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.textSecondary)
                                .padding(.vertical, 12)
                        } else {
                            ForEach(scheduled.prefix(6), id: \.self) { line in
                                Text(line)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 7)
                            }
                        }
                    }

                    Button("Richiedi autorizzazione") {
                        NotificationService.shared.authorizeIfNeeded {
                            refresh()
                        }
                        Haptics.tap()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Button("Apri Impostazioni di iOS") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())

                    Button("Riprogramma controllo in background") {
                        AppDelegate.schedule()
                        AppDelegate.refreshSchedules()
                        refresh()
                        Haptics.success()
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Perché a volte arrivano solo con l'app aperta")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Gli avvisi di prezzo richiedono di leggere il mercato: con l'app chiusa iOS concede il controllo in background solo a intervalli variabili e può sospenderlo se l'app viene chiusa a mano dal multitasking. Senza un server push (che richiede un account Apple Developer a pagamento e un'IPA firmata) non è possibile garantire la consegna immediata. I promemoria di pagamenti ricorrenti e i riepiloghi, invece, sono notifiche locali programmate e arrivano sempre, anche ad app chiusa.")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .abtCard()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .task { refresh() }
    }

    private func refresh() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                switch settings.authorizationStatus {
                case .authorized:
                    authorized = true
                    statusLabel = "Autorizzate · avvisi, suoni e badge"
                case .provisional:
                    authorized = true
                    statusLabel = "Autorizzate in modo provvisorio"
                case .ephemeral:
                    authorized = true
                    statusLabel = "Autorizzate per l'app"
                case .denied:
                    authorized = false
                    statusLabel = "Negate: attivale da Impostazioni di iOS"
                default:
                    authorized = false
                    statusLabel = "Non ancora richieste"
                }
            }
        }
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let labels = requests.map { request -> String in
                switch request.identifier {
                case "abt.daily.summary": return "Riepilogo giornaliero · 21:00"
                case "abt.weekly.summary": return "Riepilogo settimanale · lunedì 09:00"
                default:
                    if request.identifier.hasPrefix("abt.recurring.") {
                        return "Pagamento ricorrente · " + request.content.body
                    }
                    return request.content.title
                }
            }
            DispatchQueue.main.async {
                scheduled = labels
                pendingCount = requests.count
            }
        }
    }
}
