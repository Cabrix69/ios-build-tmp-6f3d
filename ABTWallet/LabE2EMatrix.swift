#if DEBUG
import SwiftUI
import Foundation

// MARK: - Matrice E2E di tutte le funzioni nuove

struct LabMatrixEntry: Codable {
    let id: String
    let title: String
    let destination: String
    let opened: Bool
    let missing: Bool
    let visited: Bool
    let keys: [String: Bool]
    let fields: Int
    let emptyApplied: Bool
    let invalidApplied: Bool
}

struct LabMatrixReport: Codable {
    let phase: String
    let expected: Int
    let generated: Date
    let entries: [LabMatrixEntry]
}

/// Monta una funzione alla volta dal catalogo, lascia renderizzare lo stato
/// vuoto, poi applica input non validi tramite i campi condivisi. Al termine
/// scrive un report JSON che il self-test confronta tra due processi distinti.
struct LabMatrixView: View {
    let phase: String
    @State private var current: LabCatalogFunction?
    @State private var progress = 0
    @State private var done = false
    @State private var summary = "MATRIX RUNNING"

    private var functions: [LabCatalogFunction] { LabCatalog.e2eFunctions }

    var body: some View {
        ZStack(alignment: .top) {
            Palette.screenGradient.ignoresSafeArea()

            if let current {
                NavigationStack {
                    LabFunctionHost(function: current)
                }
                .id(current.id)
            } else if done {
                LabScreen(title: "Matrice completata", subtitle: summary) {
                    LabNote(text: "Report scritto in Documents/lab-matrix-\(phase).json")
                }
            }

            Text("MATRICE \(phase.uppercased()) · \(progress)/\(functions.count)")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Palette.card.opacity(0.85), in: Capsule())
                .padding(.top, 4)
        }
        .task { await run() }
    }

    @MainActor
    private func run() async {
        guard !done else { return }
        if phase == "seed" { LabCodec.removeAll() }
        var entries: [LabMatrixEntry] = []

        for function in functions {
            LabMatrixAudit.begin()
            LabMatrixDriver.shared.beginScreen()
            current = function

            // Prima lo stato vuoto, poi input volutamente non validi.
            try? await Task.sleep(nanoseconds: 550_000_000)
            LabMatrixDriver.shared.applyEmpty()
            try? await Task.sleep(nanoseconds: 350_000_000)
            LabMatrixDriver.shared.applyInvalid()
            try? await Task.sleep(nanoseconds: 450_000_000)

            let visited = LabVisit.count(function.id) > 0
            entries.append(LabMatrixEntry(
                id: function.id,
                title: function.title,
                destination: function.destination,
                opened: visited && !LabMatrixAudit.missing,
                missing: LabMatrixAudit.missing,
                visited: visited,
                keys: LabMatrixAudit.keys,
                fields: LabMatrixAudit.fields,
                emptyApplied: LabMatrixAudit.fields > 0 ? LabMatrixAudit.emptyApplied : true,
                invalidApplied: LabMatrixAudit.fields > 0 ? LabMatrixAudit.invalidApplied : true
            ))
            progress += 1
        }

        LabMatrixDriver.shared.end()
        current = nil
        write(entries)
        let missing = entries.filter { $0.missing }.count
        let opened = entries.filter { $0.opened }.count
        summary = "\(opened)/\(entries.count) aperte · \(missing) mancanti"
        done = true
    }

    private func write(_ entries: [LabMatrixEntry]) {
        let report = LabMatrixReport(phase: phase, expected: functions.count, generated: Date(), entries: entries)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(report),
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return
        }
        try? data.write(to: documents.appendingPathComponent("lab-matrix-\(phase).json"), options: .atomic)
        let line = "MATRIX \(phase.uppercased()) DONE entries=\(entries.count) expected=\(functions.count) missing=\(entries.filter { $0.missing }.count)"
        try? line.write(to: documents.appendingPathComponent("lab-matrix-\(phase).txt"), atomically: true, encoding: .utf8)
        print(line)
    }
}
#endif
