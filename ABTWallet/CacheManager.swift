import SwiftUI
import UIKit

// MARK: - Gestione cache

enum CacheManager {
    /// Dimensione di cache HTTP, cartella Caches e file temporanei dell'app.
    static func size() -> Int64 {
        var total = Int64(URLCache.shared.currentDiskUsage)
        total += folderSize(cachesURL)
        total += folderSize(FileManager.default.temporaryDirectory)
        return total
    }

    /// Svuota le cache e restituisce i byte liberati.
    @discardableResult
    static func clear() -> Int64 {
        let before = size()
        URLCache.shared.removeAllCachedResponses()

        for url in contents(of: cachesURL) {
            try? FileManager.default.removeItem(at: url)
        }
        for url in contents(of: FileManager.default.temporaryDirectory) {
            try? FileManager.default.removeItem(at: url)
        }

        // Cache in memoria delle funzioni Pro.
        ProBINDB.shared.reset()
        ProCities.shared.reset()
        ProMCCDB.shared.reset()

        return max(0, before - size())
    }

    static func formatted(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    private static var cachesURL: URL {
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }

    private static func contents(of url: URL) -> [URL] {
        return (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
    }

    private static func folderSize(_ url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let item as URL in enumerator {
            let values = try? item.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
            if values?.isRegularFile == true, let size = values?.fileSize {
                total += Int64(size)
            }
        }
        return total
    }
}

struct CacheSettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var bytes: Int64 = 0
    @State private var confirm = false
    @State private var message: String?
    @State private var working = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Cache dell'app")
                            .font(.pro(20, .bold))
                            .foregroundStyle(Palette.text)
                        Text("Immagini dei mercati, risposte di rete, file temporanei e ricerche tenute in memoria. I tuoi dati (portafoglio, pagamenti, documenti) non vengono toccati.")
                            .font(.pro(11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .abtCard()

                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("SPAZIO OCCUPATO")
                                    .font(.proMono(8, .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(Palette.textTertiary)
                                Text(CacheManager.formatted(bytes))
                                    .font(.proMono(26, .bold))
                                    .foregroundStyle(Palette.text)
                            }
                            Spacer()
                            Image(systemName: "internaldrive.fill")
                                .font(.system(size: 28, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        .padding(16)
                        .abtCard()

                        LabButton(title: working ? "Pulizia…" : "Svuota cache", icon: "trash.fill", tint: Palette.negative, enabled: !working) {
                            confirm = true
                        }

                        if let message {
                            Text(message)
                                .font(.pro(10.5))
                                .foregroundStyle(Palette.positive)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Cosa viene svuotato")
                            .font(.pro(12, .semibold))
                            .foregroundStyle(Palette.text)
                        ForEach(["Cache HTTP delle immagini e delle notizie", "File temporanei e PDF esportati", "Ricerche BIN, CAP e città in memoria", "Miniature e dati rigenerabili"], id: \.self) { item in
                            HStack(spacing: 7) {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Palette.positive)
                                Text(item)
                                    .font(.pro(10))
                                    .foregroundStyle(Palette.textSecondary)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .abtCard()
                }
                .padding(16)
            }
            .background(Palette.screenGradient.ignoresSafeArea())
            .navigationTitle("Cache")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Chiudi") { dismiss() }
                        .font(.pro(12, .semibold))
                        .foregroundStyle(Palette.accentBright)
                }
            }
            .onAppear { bytes = CacheManager.size() }
            .confirmationDialog("Svuotare la cache?", isPresented: $confirm, titleVisibility: .visible) {
                Button("Svuota cache", role: .destructive) { clear() }
                Button("Annulla", role: .cancel) {}
            } message: {
                Text("Verranno rimossi solo dati rigenerabili. Portafoglio e pagamenti restano intatti.")
            }
        }
    }

    private func clear() {
        working = true
        DispatchQueue.global(qos: .userInitiated).async {
            let freed = CacheManager.clear()
            let remaining = CacheManager.size()
            DispatchQueue.main.async {
                bytes = remaining
                working = false
                message = freed > 0 ? "Liberati \(CacheManager.formatted(freed))." : "La cache era già vuota."
                Haptics.success()
            }
        }
    }
}
