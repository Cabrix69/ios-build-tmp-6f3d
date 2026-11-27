import SwiftUI
import PhotosUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Hub strumenti

struct PortfolioToolsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var tool: Tool?

    private enum Tool: String, Identifiable {
        case averageCost, tags, archive, receipts, projections, risk, benchmark, tax, goals, staking, exchange, reconcile

        var id: String { rawValue }

        var title: String {
            switch self {
            case .averageCost: return "Prezzo medio ponderato"
            case .tags: return "Tag delle posizioni"
            case .archive: return "Posizioni chiuse"
            case .receipts: return "Foto ricevute"
            case .projections: return "Proiezioni 1 e 5 anni"
            case .risk: return "Rischio e rendimento"
            case .benchmark: return "Benchmark BTC ed ETH"
            case .tax: return "Riepilogo fiscale"
            case .goals: return "Obiettivi multipli"
            case .staking: return "Staking e rendimenti"
            case .exchange: return "Import da exchange"
            case .reconcile: return "Riconciliazione"
            }
        }

        var icon: String {
            switch self {
            case .averageCost: return "function"
            case .tags: return "tag.fill"
            case .archive: return "archivebox"
            case .receipts: return "photo.on.rectangle"
            case .projections: return "chart.line.uptrend.xyaxis"
            case .risk: return "waveform.path.ecg"
            case .benchmark: return "chart.bar.fill"
            case .tax: return "percent"
            case .goals: return "target"
            case .staking: return "leaf.fill"
            case .exchange: return "square.and.arrow.down"
            case .reconcile: return "checklist"
            }
        }

        var subtitle: String {
            switch self {
            case .averageCost: return "Costo medio per asset"
            case .tags: return "Etichette personali"
            case .archive: return "Storico delle chiusure"
            case .receipts: return "Scontrini sui movimenti"
            case .projections: return "Crescita composta"
            case .risk: return "Drawdown, TWR e MWR"
            case .benchmark: return "Confronto con il mercato"
            case .tax: return "Plusvalenze per anno"
            case .goals: return "Traguardi con scadenze"
            case .staking: return "APY e ricompense"
            case .exchange: return "CSV con intestazioni libere"
            case .reconcile: return "Controlli automatici"
            }
        }
    }

    var body: some View {
        SheetShell(title: "Strumenti", subtitle: "Analisi e gestione del portafoglio") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(kind: .info, message: "Analisi calcolate sui dati del portafoglio. Nessun dato lascia il dispositivo.")

                    SettingsCard(title: "Posizioni") {
                        row(.averageCost)
                        divider
                        row(.tags)
                        divider
                        row(.archive)
                        divider
                        row(.receipts)
                    }

                    SettingsCard(title: "Analisi") {
                        row(.risk)
                        divider
                        row(.benchmark)
                        divider
                        row(.projections)
                        divider
                        row(.tax)
                    }

                    SettingsCard(title: "Pianificazione") {
                        row(.goals)
                        divider
                        row(.staking)
                    }

                    SettingsCard(title: "Dati") {
                        row(.exchange)
                        divider
                        row(.reconcile)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(item: $tool) { item in
            Group {
                switch item {
                case .averageCost: AverageCostView()
                case .tags: PositionTagsView()
                case .archive: ClosedPositionsView()
                case .receipts: ReceiptsView()
                case .projections: ProjectionsView()
                case .risk: RiskView()
                case .benchmark: BenchmarkView()
                case .tax: TaxSummaryView()
                case .goals: GoalsView()
                case .staking: StakingView()
                case .exchange: ExchangeImportView()
                case .reconcile: ReconciliationView()
                }
            }
            .environmentObject(store)
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    private func row(_ item: Tool) -> some View {
        SettingsRow(icon: item.icon, title: item.title, trailing: nil) {
            tool = item
        }
        .overlay(alignment: .bottomLeading) {
            Text(item.subtitle)
                .font(.system(size: 9))
                .foregroundStyle(Palette.textTertiary)
                .offset(x: 36, y: -7)
                .allowsHitTesting(false)
        }
    }
}

// MARK: - Prezzo medio

struct AverageCostRow: Identifiable {
    let id: String
    let symbol: String
    let units: Double
    let cost: Double
    let average: Double
    let price: Double
    let value: Double
}

struct AverageCostView: View {
    @EnvironmentObject private var store: AppStore

    private var rows: [AverageCostRow] {
        var ids: [String] = []
        for item in store.positions where !ids.contains(item.coinID) {
            ids.append(item.coinID)
        }
        return ids.map { id in
            let lots = store.positions.filter { $0.coinID == id }
            let units = lots.reduce(0) { $0 + $1.amount }
            let cost = lots.reduce(0) { $0 + $1.costBasis }
            let price = store.livePrice(for: id) ?? lots.first?.lastPrice ?? 0
            return AverageCostRow(
                id: id,
                symbol: lots.first?.symbol ?? id.uppercased(),
                units: units,
                cost: cost,
                average: units > 0 ? cost / units : 0,
                price: price,
                value: units * price
            )
        }
        .sorted { $0.value > $1.value }
    }

    var body: some View {
        SheetShell(title: "Prezzo medio", subtitle: "Costo medio ponderato per asset") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if rows.isEmpty {
                        EmptyStateView(icon: "function", title: "Nessuna posizione", message: "Aggiungi un acquisto per vedere il prezzo medio ponderato.")
                    } else {
                        ForEach(rows) { row in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(row.symbol)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                    Text(Fmt.amount(row.units, decimals: row.units < 1 ? 8 : 4) + " " + row.symbol)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Palette.textSecondary)
                                }
                                HStack(spacing: 8) {
                                    MetricCell(title: "Prezzo medio", value: Fmt.price(row.average))
                                    MetricCell(title: "Prezzo attuale", value: Fmt.price(row.price))
                                    MetricCell(title: "Costo totale", value: Fmt.fiat(row.cost))
                                }
                                if row.average > 0 {
                                    let delta = (row.price - row.average) / row.average * 100
                                    Text("Differenza dal costo medio: " + Fmt.percent(delta))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(delta >= 0 ? Palette.positive : Palette.negative)
                                }
                            }
                            .padding(14)
                            .abtCard(radius: 16)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Tag delle posizioni

struct PositionTagsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var coinID = ""
    @State private var draft = ""

    private var coins: [Position] {
        var seen: [String] = []
        var list: [Position] = []
        for item in store.positions where !seen.contains(item.coinID) {
            seen.append(item.coinID)
            list.append(item)
        }
        return list
    }

    var body: some View {
        SheetShell(title: "Tag posizioni", subtitle: "Etichette personali per i tuoi asset") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Menu {
                            ForEach(coins) { item in
                                Button(item.symbol) { coinID = item.coinID }
                            }
                        } label: {
                            HStack {
                                Text(coinID.isEmpty ? "Scegli un asset" : (coins.first(where: { $0.coinID == coinID })?.symbol ?? coinID))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        HStack(spacing: 8) {
                            TextField("", text: $draft, prompt: Text("es. lungo periodo").foregroundStyle(Palette.textTertiary))
                                .font(.system(size: 14))
                                .foregroundStyle(Palette.text)
                                .autocorrectionDisabled()
                            Button("Aggiungi") {
                                guard !coinID.isEmpty else { return }
                                store.addTag(draft, coinID: coinID)
                                draft = ""
                                Haptics.tap()
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.accentBright)
                            .disabled(coinID.isEmpty || draft.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .padding(14)
                    .abtCard()

                    if coins.isEmpty {
                        EmptyStateView(icon: "tag", title: "Nessun asset", message: "I tag si applicano alle posizioni del portafoglio.")
                    } else {
                        ForEach(coins) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    CoinBadge(symbol: item.symbol, imageURL: item.image, size: 26)
                                    Text(item.symbol)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                }
                                let tags = store.tags(for: item.coinID)
                                if tags.isEmpty {
                                    Text("Nessun tag")
                                        .font(.system(size: 11))
                                        .foregroundStyle(Palette.textTertiary)
                                } else {
                                    HStack(spacing: 6) {
                                        ForEach(tags, id: \.self) { tag in
                                            HStack(spacing: 4) {
                                                Text(tag)
                                                    .font(.system(size: 10, weight: .semibold))
                                                Button {
                                                    store.removeTag(tag, coinID: item.coinID)
                                                } label: {
                                                    Image(systemName: "xmark")
                                                        .font(.system(size: 8, weight: .bold))
                                                }
                                                .buttonStyle(ABTPressableStyle())
                                            }
                                            .foregroundStyle(Palette.accentBright)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Palette.accentDim.opacity(0.6), in: Capsule())
                                        }
                                    }
                                }
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Posizioni chiuse

struct ClosedPositionsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var closing: Position?
    @State private var proceedsText = ""

    private var proceeds: Double {
        return Double(proceedsText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    var body: some View {
        SheetShell(title: "Posizioni chiuse", subtitle: "Archivio delle uscite") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.positions.isEmpty {
                        EmptyStateView(icon: "archivebox", title: "Nessuna posizione aperta", message: "Chiudi una posizione per conservarne lo storico.")
                    } else {
                        SettingsCard(title: "Posizioni aperte") {
                            ForEach(Array(store.positions.enumerated()), id: \.element.id) { index, item in
                                HStack(spacing: 10) {
                                    CoinBadge(symbol: item.symbol, imageURL: item.image, size: 26)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.symbol)
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text(Fmt.amount(item.amount, decimals: item.amount < 1 ? 8 : 4) + " · costo " + Fmt.fiat(item.costBasis))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    Spacer()
                                    Button("Chiudi") {
                                        closing = item
                                        proceedsText = String(format: "%.2f", store.value(of: item) * Fmt.rate)
                                    }
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.accentBright)
                                }
                                .padding(.vertical, 10)
                                if index < store.positions.count - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                    }

                    if !store.archivedPositions.isEmpty {
                        SettingsCard(title: "Archivio") {
                            ForEach(Array(store.archivedPositions.enumerated()), id: \.element.id) { index, item in
                                HStack(spacing: 10) {
                                    CoinBadge(symbol: item.symbol, imageURL: item.image, size: 26)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.symbol + " · " + Fmt.amount(item.amount, decimals: item.amount < 1 ? 8 : 4))
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Palette.text)
                                        Text("Chiusa il " + Fmt.dateGroup(item.closedAt) + " · incasso " + Fmt.fiat(item.proceedsUSD))
                                            .font(.system(size: 10))
                                            .foregroundStyle(Palette.textTertiary)
                                    }
                                    Spacer()
                                    Text((item.gainUSD >= 0 ? "+" : "") + Fmt.fiat(item.gainUSD))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(item.gainUSD >= 0 ? Palette.positive : Palette.negative)
                                }
                                .padding(.vertical, 10)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        store.removeArchived(item.id)
                                    } label: {
                                        Label("Rimuovi", systemImage: "trash")
                                    }
                                }
                                if index < store.archivedPositions.count - 1 {
                                    Rectangle().fill(Palette.stroke).frame(height: 1)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(item: $closing) { position in
            SheetShell(title: "Chiudi " + position.symbol, subtitle: "Importo incassato") {
                VStack(alignment: .leading, spacing: 14) {
                    TextField("", text: $proceedsText, prompt: Text("0,00").foregroundStyle(Palette.textTertiary))
                        .keyboardType(.decimalPad)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Palette.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))

                    Text("La posizione viene rimossa dal portafoglio e l'incasso aggiunto alla liquidità.")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)

                    Button("Archivia posizione") {
                        store.archivePosition(position, proceeds: store.toUSD(proceeds))
                        Haptics.success()
                        closing = nil
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
            }
            .environmentObject(store)
        }
    }
}

// MARK: - Foto ricevute

struct ReceiptsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showPicker = false
    @State private var pickerTarget: UUID?
    @State private var pickerItem: PhotosPickerItem?
    @State private var preview: UIImage?

    var body: some View {
        SheetShell(title: "Foto ricevute", subtitle: "Allega uno scontrino a un movimento") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.cashEntries.isEmpty {
                        EmptyStateView(icon: "photo.on.rectangle", title: "Nessun movimento", message: "Aggiungi una voce di liquidità per allegare una ricevuta.")
                    } else {
                        ForEach(store.cashEntries.prefix(40)) { entry in
                            HStack(spacing: 10) {
                                if let image = store.receiptImage(for: entry.id) {
                                    Button {
                                        preview = image
                                    } label: {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 40, height: 40)
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    }
                                    .buttonStyle(ABTPressableStyle())
                                } else {
                                    Image(systemName: "doc.text")
                                        .font(.system(size: 15))
                                        .foregroundStyle(Palette.textTertiary)
                                        .frame(width: 40, height: 40)
                                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.note.isEmpty ? "Movimento" : entry.note)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                        .lineLimit(1)
                                    Text(Fmt.dateGroup(entry.date) + " · " + Fmt.fiat(entry.amount))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                if store.receiptImage(for: entry.id) != nil {
                                    Button {
                                        store.removeReceipt(for: entry.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(Palette.negative)
                                    }
                                    .buttonStyle(ABTPressableStyle())
                                } else {
                                    Button("Allega") {
                                        pickerTarget = entry.id
                                        showPicker = true
                                    }
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(Palette.accentBright)
                                }
                            }
                            .padding(10)
                            .abtCard(radius: 14)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .photosPicker(isPresented: $showPicker, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item, let target = pickerTarget else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    store.saveReceipt(image, for: target)
                    Haptics.success()
                }
                pickerItem = nil
            }
        }
        .sheet(isPresented: Binding(
            get: { preview != nil },
            set: { value in if !value { preview = nil } }
        )) {
            if let image = preview {
                ZStack {
                    Color.black.ignoresSafeArea()
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .padding()
                }
            }
        }
    }
}

// MARK: - Proiezioni

struct ProjectionsView: View {
    @EnvironmentObject private var store: AppStore

    private var rate: Double { store.projectionRatePercent / 100 }

    private func projection(_ years: Int) -> Double {
        return store.portfolioValue * pow(1 + rate, Double(years))
    }

    var body: some View {
        SheetShell(title: "Proiezioni", subtitle: "Crescita composta del portafoglio") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Rendimento annuo ipotizzato")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text(String(format: "%.1f%%", store.projectionRatePercent))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        Slider(
                            value: Binding(
                                get: { store.projectionRatePercent },
                                set: { store.setProjectionRate($0) }
                            ),
                            in: -10...40,
                            step: 1
                        )
                        .tint(Palette.accent)
                    }
                    .padding(14)
                    .abtCard()

                    HStack(spacing: 8) {
                        MetricCell(title: "Oggi", value: Fmt.fiat(store.portfolioValue))
                        MetricCell(title: "Tra 1 anno", value: Fmt.fiat(projection(1)))
                        MetricCell(title: "Tra 5 anni", value: Fmt.fiat(projection(5)))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dettaglio")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        ForEach([1, 2, 3, 5, 10], id: \.self) { year in
                            HStack {
                                Text("Tra \(year) ann\(year == 1 ? "o" : "i")")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.textSecondary)
                                Spacer()
                                Text(Fmt.fiat(projection(year)))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .monospacedDigit()
                            }
                        }
                    }
                    .padding(14)
                    .abtCard()

                    InlineBanner(kind: .info, message: "La proiezione è una simulazione matematica basata sul rendimento scelto: non è una previsione di mercato.")
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Rischio e rendimento

struct RiskView: View {
    @EnvironmentObject private var store: AppStore

    private var peak: Double {
        return store.history.map { $0.valueUSD }.max() ?? store.portfolioValue
    }

    private var currentDrawdown: Double {
        guard peak > 0 else { return 0 }
        return (store.portfolioValue - peak) / peak * 100
    }

    var body: some View {
        SheetShell(title: "Rischio e rendimento", subtitle: "TWR, MWR e drawdown") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.maxDrawdownPercent <= -store.drawdownAlertPercent && !store.history.isEmpty {
                        InlineBanner(
                            kind: .error,
                            message: "Drawdown massimo oltre la soglia del \(Int(store.drawdownAlertPercent))%: rivedi l'esposizione."
                        )
                    }

                    HStack(spacing: 8) {
                        MetricCell(title: "TWR", value: Fmt.percent(store.timeWeightedReturnPercent))
                        MetricCell(title: "MWR stimato", value: Fmt.percent(store.moneyWeightedReturnPercent))
                    }
                    HStack(spacing: 8) {
                        MetricCell(title: "Drawdown max", value: Fmt.percent(store.maxDrawdownPercent))
                        MetricCell(title: "Dal picco", value: Fmt.percent(currentDrawdown))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Soglia di avviso drawdown")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text("\(Int(store.drawdownAlertPercent))%")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        Slider(
                            value: Binding(
                                get: { store.drawdownAlertPercent },
                                set: { store.setDrawdownAlert($0) }
                            ),
                            in: 5...60,
                            step: 1
                        )
                        .tint(Palette.accent)
                    }
                    .padding(14)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Come si leggono")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("TWR misura la performance depurata dai versamenti, sulle fotografie giornaliere del portafoglio. MWR è una stima basata sul capitale netto investito. Con pochi giorni di storico i valori sono indicativi.")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .abtCard()

                    Text("Fotografie salvate: \(store.history.count)")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Benchmark

struct BenchmarkView: View {
    @EnvironmentObject private var store: AppStore

    private var weekChange: Double? {
        guard let oldest = store.history.first, oldest.valueUSD > 0 else { return nil }
        return (store.portfolioValue - oldest.valueUSD) / oldest.valueUSD * 100
    }

    private func change7d(_ coinID: String) -> Double? {
        return store.coins.first(where: { $0.id == coinID })?.priceChange7d
    }

    var body: some View {
        SheetShell(title: "Benchmark", subtitle: "Portafoglio contro BTC ed ETH") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let week = weekChange {
                        Text("Variazione del portafoglio dall'inizio dello storico: " + Fmt.percent(week))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(week >= 0 ? Palette.positive : Palette.negative)
                    } else {
                        InlineBanner(kind: .info, message: "Servono alcune fotografie del portafoglio per calcolare la variazione.")
                    }

                    ForEach(["bitcoin", "ethereum"], id: \.self) { id in
                        HStack(spacing: 10) {
                            CoinBadge(symbol: id == "bitcoin" ? "BTC" : "ETH", imageURL: "", size: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(id == "bitcoin" ? "Bitcoin" : "Ethereum")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text("Variazione 7 giorni")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            if let value = change7d(id) {
                                Text(Fmt.percent(value))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(value >= 0 ? Palette.positive : Palette.negative)
                            } else {
                                Text("—")
                                    .foregroundStyle(Palette.textTertiary)
                            }
                        }
                        .padding(12)
                        .abtCard(radius: 14)
                    }

                    if let week = weekChange, let btc = change7d("bitcoin") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Differenza su BTC: " + Fmt.percent(week - btc))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(week - btc >= 0 ? Palette.positive : Palette.negative)
                            Text("Il confronto usa la variazione a 7 giorni del mercato e lo storico del portafoglio: se lo storico è più corto, il dato è indicativo.")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .padding(14)
                        .abtCard()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Riepilogo fiscale

struct TaxSummaryView: View {
    @EnvironmentObject private var store: AppStore

    private var years: [Int] {
        let list = store.realizedGains.map { Calendar.current.component(.year, from: $0.date) }
        return Array(Set(list)).sorted(by: >)
    }

    private func gains(_ year: Int) -> [RealizedGain] {
        return store.realizedGains.filter { Calendar.current.component(.year, from: $0.date) == year }
    }

    var body: some View {
        SheetShell(title: "Riepilogo fiscale", subtitle: "Plusvalenze realizzate per anno") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if years.isEmpty {
                        EmptyStateView(icon: "percent", title: "Nessuna vendita", message: "Il riepilogo appare dopo la prima vendita registrata.")
                    } else {
                        ForEach(years, id: \.self) { year in
                            let rows = gains(year)
                            let total = rows.reduce(0) { $0 + $1.gainUSD }
                            let tax = max(0, total) * 0.26
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(String(year))
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                    Text(Fmt.fiat(total))
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(total >= 0 ? Palette.positive : Palette.negative)
                                }
                                Text("Vendite: \(rows.count) · imposta stimata 26%: " + Fmt.fiat(tax))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textSecondary)
                                ForEach(rows) { row in
                                    HStack {
                                        Text(row.symbol + " · " + Fmt.dateGroup(row.date))
                                            .font(.system(size: 11))
                                            .foregroundStyle(Palette.textSecondary)
                                        Spacer()
                                        Text(Fmt.fiat(row.gainUSD))
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(row.gainUSD >= 0 ? Palette.positive : Palette.negative)
                                    }
                                }
                            }
                            .padding(14)
                            .abtCard()
                        }

                        InlineBanner(kind: .info, message: "Stima indicativa con aliquota del 26%. Non sostituisce il calcolo di un professionista.")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Obiettivi multipli

struct GoalsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var title = ""
    @State private var targetText = ""
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(60 * 60 * 24 * 90)

    private var target: Double {
        return store.toUSD(Double(targetText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    var body: some View {
        SheetShell(title: "Obiettivi", subtitle: "Più traguardi con scadenze") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("", text: $title, prompt: Text("Nome obiettivo").foregroundStyle(Palette.textTertiary))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.text)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        HStack(spacing: 8) {
                            Text(Fmt.symbol(for: Fmt.code))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                            TextField("", text: $targetText, prompt: Text("importo target").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.text)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Toggle("Scadenza", isOn: $hasDeadline)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Palette.text)
                            .tint(Palette.accent)
                        if hasDeadline {
                            DatePicker("Data", selection: $deadline, displayedComponents: .date)
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.text)
                        }

                        Button("Aggiungi obiettivo") {
                            guard !title.trimmingCharacters(in: .whitespaces).isEmpty, target > 0 else { return }
                            store.addSavingsGoal(
                                SavingsGoal(
                                    title: title.trimmingCharacters(in: .whitespaces),
                                    targetUSD: target,
                                    deadline: hasDeadline ? deadline : nil
                                )
                            )
                            title = ""
                            targetText = ""
                            hasDeadline = false
                            Haptics.success()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                    }
                    .padding(14)
                    .abtCard()

                    if store.savingsGoals.isEmpty {
                        EmptyStateView(icon: "target", title: "Nessun obiettivo", message: "Crea obiettivi separati per viaggi, riserva o acquisti programmati.")
                    } else {
                        ForEach(store.savingsGoals) { goal in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(goal.title)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Spacer()
                                    Text("\(Int(goal.progress * 100))%")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(Palette.accentBright)
                                }
                                ProgressView(value: goal.progress)
                                    .tint(Palette.accent)
                                HStack {
                                    Text(Fmt.fiat(goal.savedUSD) + " di " + Fmt.fiat(goal.targetUSD))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                    Spacer()
                                    if let days = goal.daysLeft {
                                        Text(days >= 0 ? "\(days) giorni" : "scaduto")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(days >= 0 ? Palette.textSecondary : Palette.negative)
                                    }
                                }
                                HStack(spacing: 8) {
                                    Button("+50") {
                                        store.addToGoal(goal.id, amount: store.toUSD(50))
                                        Haptics.tap()
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Palette.accentBright)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Palette.accentDim.opacity(0.6), in: Capsule())
                                    Button("+100") {
                                        store.addToGoal(goal.id, amount: store.toUSD(100))
                                        Haptics.tap()
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Palette.accentBright)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Palette.accentDim.opacity(0.6), in: Capsule())
                                    Spacer()
                                    Button(role: .destructive) {
                                        store.removeSavingsGoal(goal.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(Palette.negative)
                                    }
                                }
                            }
                            .padding(14)
                            .abtCard(radius: 16)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Staking

struct StakingView: View {
    @EnvironmentObject private var store: AppStore

    @State private var coinID = ""
    @State private var amountText = ""
    @State private var apyText = "5"

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var apy: Double {
        return Double(apyText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var totalRewards: Double {
        return store.stakingPositions.reduce(0) { total, item in
            let price = store.marketPrice(for: item.coinID) ?? 0
            return total + item.rewardsUSD(price: price)
        }
    }

    var body: some View {
        SheetShell(title: "Staking", subtitle: "APY e ricompense stimate") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Menu {
                            ForEach(store.positions) { item in
                                Button(item.symbol) { coinID = item.coinID }
                            }
                        } label: {
                            HStack {
                                Text(coinID.isEmpty ? "Scegli un asset" : (store.symbol(for: coinID)))
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        HStack(spacing: 8) {
                            TextField("", text: $amountText, prompt: Text("quantità").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Divider().frame(height: 20).overlay(Palette.stroke)
                            TextField("", text: $apyText, prompt: Text("APY %").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Button("Aggiungi posizione in staking") {
                            guard !coinID.isEmpty, amount > 0, apy > 0 else { return }
                            let position = store.positions.first(where: { $0.coinID == coinID })
                            store.addStaking(
                                StakingPosition(
                                    coinID: coinID,
                                    symbol: position?.symbol ?? store.symbol(for: coinID),
                                    name: position?.name ?? coinID,
                                    image: position?.image ?? "",
                                    amount: amount,
                                    apy: apy
                                )
                            )
                            amountText = ""
                            Haptics.success()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                    }
                    .padding(14)
                    .abtCard()

                    if store.stakingPositions.isEmpty {
                        EmptyStateView(icon: "leaf", title: "Nessuno staking", message: "Registra quantità, APY e data di inizio per stimare le ricompense.")
                    } else {
                        HStack(spacing: 8) {
                            MetricCell(title: "Ricompense stimate", value: Fmt.fiat(totalRewards))
                            MetricCell(title: "Posizioni", value: "\(store.stakingPositions.count)")
                        }
                        ForEach(store.stakingPositions) { item in
                            HStack(spacing: 10) {
                                CoinBadge(symbol: item.symbol, imageURL: item.image, size: 28)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.symbol + " · " + String(format: "%.1f%% APY", item.apy))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(Fmt.amount(item.amount, decimals: 4) + " · " + "\(item.days) giorni")
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Text(Fmt.fiat(item.rewardsUSD(price: store.marketPrice(for: item.coinID) ?? 0)))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.positive)
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removeStaking(item.id)
                                } label: {
                                    Label("Rimuovi", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Import da exchange

struct ExchangeImportView: View {
    @EnvironmentObject private var store: AppStore

    @State private var showImporter = false
    @State private var message: String?
    @State private var isError = false

    var body: some View {
        SheetShell(title: "Import exchange", subtitle: "CSV con intestazioni libere") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    InlineBanner(
                        kind: .info,
                        message: "Funziona con gli export di exchange e portafogli: cerca colonne come asset/symbol, amount/quantity e price/cost. Le righe già presenti vengono saltate."
                    )

                    Button("Scegli file CSV") {
                        showImporter = true
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    if let message {
                        InlineBanner(kind: isError ? .error : .success, message: message)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Formato riconosciuto")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("asset,amount,price\nBTC,0.05,64000\nETH,1.2,3100")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .padding(14)
                    .abtCard()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.commaSeparatedText, .plainText, .text]) { result in
            switch result {
            case .success(let url):
                importFile(url)
            case .failure(let error):
                message = error.localizedDescription
                isError = true
            }
        }
    }

    private func importFile(_ url: URL) {
        let secured = url.startAccessingSecurityScopedResource()
        defer { if secured { url.stopAccessingSecurityScopedResource() } }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            message = "File non leggibile."
            isError = true
            return
        }
        let lines = text.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard lines.count > 1 else {
            message = "Il file non contiene righe da importare."
            isError = true
            return
        }
        let header = parseLine(lines[0]).map { $0.lowercased().trimmingCharacters(in: .whitespaces) }

        func column(_ keys: [String]) -> Int? {
            for key in keys {
                if let index = header.firstIndex(where: { $0.contains(key) }) { return index }
            }
            return nil
        }

        guard let symbolIndex = column(["asset", "symbol", "coin", "token"]),
              let amountIndex = column(["amount", "quantity", "qty"]) else {
            message = "Intestazioni non riconosciute: servono una colonna asset e una quantità."
            isError = true
            return
        }
        let priceIndex = column(["price", "cost", "value"])

        var imported = 0
        var skipped = 0
        for line in lines.dropFirst() {
            let fields = parseLine(line)
            guard fields.count > max(symbolIndex, amountIndex) else {
                skipped += 1
                continue
            }
            let symbol = fields[symbolIndex].trimmingCharacters(in: .whitespaces).uppercased()
            let amount = Double(fields[amountIndex].replacingOccurrences(of: ",", with: ".")) ?? 0
            var price = 0.0
            if let priceIndex, fields.count > priceIndex {
                price = Double(fields[priceIndex].replacingOccurrences(of: ",", with: ".")) ?? 0
            }
            guard amount > 0, let coin = store.coins.first(where: { $0.symbolUpper == symbol }) else {
                skipped += 1
                continue
            }
            let cost = price > 0 ? amount * price : amount * coin.currentPrice
            let duplicate = store.positions.contains {
                $0.coinID == coin.id && abs($0.amount - amount) < 1e-9 && abs($0.costBasis - cost) < 0.01
            }
            guard !duplicate else {
                skipped += 1
                continue
            }
            store.addPosition(coin: coin, amount: amount, costBasis: cost, date: Date(), note: "Import exchange")
            imported += 1
        }
        message = "Importate \(imported) posizioni. Righe saltate: \(skipped)."
        isError = imported == 0
        if imported > 0 { Haptics.success() }
    }

    private func parseLine(_ line: String) -> [String] {
        var fields: [String] = []
        var current = ""
        var inQuotes = false
        for character in line {
            if character == "\"" {
                inQuotes.toggle()
                continue
            }
            if (character == "," || character == ";") && !inQuotes {
                fields.append(current)
                current = ""
                continue
            }
            current.append(character)
        }
        fields.append(current)
        return fields
    }
}

// MARK: - Riconciliazione

struct ReconcileItem: Identifiable {
    let id: String
    let title: String
    let detail: String
}

struct ReconciliationView: View {
    @EnvironmentObject private var store: AppStore

    private var items: [ReconcileItem] {
        var list: [ReconcileItem] = []
        for position in store.positions where position.lastPrice <= 0 {
            list.append(ReconcileItem(id: "price-" + position.id.uuidString, title: position.symbol + " senza prezzo", detail: "Aggiorna il prezzo della posizione o collegala al mercato."))
        }
        for payment in store.payments where payment.category == nil {
            list.append(ReconcileItem(id: "cat-" + payment.id.uuidString, title: "Pagamento senza categoria", detail: Fmt.dateGroup(payment.date) + " · " + Fmt.currency(payment.amount, code: payment.currency, decimals: 2)))
        }
        for entry in store.cashEntries where entry.note.trimmingCharacters(in: .whitespaces).isEmpty {
            list.append(ReconcileItem(id: "note-" + entry.id.uuidString, title: "Movimento senza descrizione", detail: Fmt.dateGroup(entry.date) + " · " + Fmt.fiat(entry.amount)))
        }
        let duplicates = Dictionary(grouping: store.payments) { payment in
            return payment.currency + "-" + String(format: "%.2f", payment.amount) + "-" + Fmt.dateGroup(payment.date)
        }
        for (key, group) in duplicates where group.count > 1 {
            list.append(ReconcileItem(id: "dup-" + key, title: "Possibile doppione", detail: "\(group.count) pagamenti uguali lo stesso giorno"))
        }
        return list
    }

    private var open: [ReconcileItem] {
        return items.filter { !store.isReconciled($0.id) }
    }

    var body: some View {
        SheetShell(title: "Riconciliazione", subtitle: "Controlli automatici sui dati") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        MetricCell(title: "Da verificare", value: "\(open.count)")
                        MetricCell(title: "Verificati", value: "\(store.reconciledIDs.count)")
                    }

                    if open.isEmpty {
                        InlineBanner(kind: .success, message: "Nessuna anomalia rilevata: i movimenti risultano coerenti.")
                    }

                    ForEach(open) { item in
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color(hex: 0xF5C542))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(item.detail)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            Spacer()
                            Button("Verificato") {
                                store.toggleReconciled(item.id)
                                Haptics.tap()
                            }
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                        .padding(12)
                        .abtCard(radius: 14)
                    }

                    if !store.reconciledIDs.isEmpty {
                        Button("Riapri tutti i controlli") {
                            store.reconciledIDs = []
                            store.persist()
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}
