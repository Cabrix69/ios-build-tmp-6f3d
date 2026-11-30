import SwiftUI
import UIKit

struct CoinDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let coin: Coin?
    let coinID: String

    @State private var detail: Coin?
    @State private var prices: [Double] = []
    @State private var range: ChartRange = .day
    @State private var isLoading = false
    @State private var chartError: String?
    @State private var showAdd = false
    @State private var showAlerts = false
    @State private var showSell = false

    private var current: Coin? {
        return detail ?? coin ?? store.coins.first(where: { $0.id == coinID })
    }

    private var positions: [Position] {
        return store.positions.filter { $0.coinID == coinID }
    }

    private var owned: Double {
        return positions.reduce(0) { $0 + $1.amount }
    }

    private var ownedValue: Double {
        return owned * (store.livePrice(for: coinID) ?? current?.currentPrice ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    priceBlock
                    chartBlock
                    rangePicker
                    if let error = chartError {
                        Text(error)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                            .padding(.top, 8)
                    }
                    if !positions.isEmpty {
                        holdingsCard
                    }
                    statsGrid
                    Button("Aggiungi al portafoglio") { showAdd = true }
                        .buttonStyle(ABTPrimaryButtonStyle())
                        .padding(.top, 18)

                    if owned > 0 {
                        Button("Vendi \(current?.symbolUpper ?? "") ") { showSell = true }
                            .buttonStyle(ABTSecondaryButtonStyle())
                            .padding(.top, 10)
                    }
                    Text("Prezzi spot aggiornati ogni secondo. Grafici e dati di mercato ogni minuto (CoinGecko).")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .padding(.top, 14)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .abtScreen()
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await load()
        }
        .onChange(of: range) { _, _ in
            Task { await loadChart() }
        }
        .sheet(isPresented: $showAdd) {
            if let coin = current {
                AddPositionView(coin: coin).environmentObject(store)
            }
        }
        .sheet(isPresented: $showAlerts) {
            AlertsView(preset: current).environmentObject(store)
        }
        .sheet(isPresented: $showSell) {
            SellView(coinID: coinID, symbol: current?.symbolUpper ?? "—").environmentObject(store)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
                    .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())

            if let coin = current {
                CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 32)
                VStack(alignment: .leading, spacing: 0) {
                    Text(coin.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .lineLimit(1)
                    Text(coin.symbolUpper)
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    Capsule().fill(Palette.cardAlt).frame(width: 90, height: 12)
                    Capsule().fill(Palette.cardAlt).frame(width: 50, height: 9)
                }
            }
            Spacer()
            Button {
                store.toggleFavorite(coinID)
                Haptics.tap()
            } label: {
                Image(systemName: store.isFavorite(coinID) ? "star.fill" : "star")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(store.isFavorite(coinID) ? Palette.accentBright : Palette.text)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
                    .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())
            Button {
                showAlerts = true
            } label: {
                Image(systemName: "bell")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .frame(width: 34, height: 34)
                    .background(Palette.card, in: Circle())
                    .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
            }
            .buttonStyle(ABTPressableStyle())
            if let coin = current {
                Text("#\(coin.marketCapRank ?? 0)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Palette.cardAlt, in: Capsule())
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }

    private var priceBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let coin = current {
                Text(Fmt.price(coin.currentPrice))
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .monospacedDigit()
                HStack(spacing: 8) {
                    ChangePill(percent: coin.priceChange24h ?? 0)
                    Text("24h")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer()
                    Text(Fmt.refreshLabel(store.lastMarketUpdate))
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            } else {
                Capsule().fill(Palette.cardAlt).frame(width: 160, height: 34)
            }
        }
        .padding(.top, 6)
    }

    private var chartBlock: some View {
        ZStack {
            if prices.count > 1 {
                PriceChart(
                    values: prices,
                    accent: (current?.priceChange24h ?? 0) >= 0 ? Palette.positive : Palette.negative,
                    scrubLabel: { value in Fmt.price(value) }
                )
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Palette.card.opacity(0.6))
                    .overlay {
                        if chartError == nil {
                            ProgressView().tint(Palette.accentBright)
                        } else {
                            Text("Grafico non disponibile")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
            }
        }
        .frame(height: 210)
        .padding(.top, 16)
    }

    private var rangePicker: some View {
        HStack(spacing: 6) {
            ForEach(ChartRange.allCases) { item in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { range = item }
                    Haptics.tap()
                } label: {
                    Text(item.rawValue)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(item == range ? Palette.bg : Palette.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(item == range ? Palette.accentBright : Color.clear, in: Capsule())
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(4)
        .background(Palette.card, in: Capsule())
        .overlay(Capsule().stroke(Palette.stroke, lineWidth: 1))
        .padding(.top, 14)
    }

    private var holdingsCard: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Nel tuo portafoglio")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textSecondary)
                Text(store.hideBalances ? "••••" : Fmt.amount(owned) + " " + (current?.symbolUpper ?? ""))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.text)
            }
            Spacer()
            Text(store.hideBalances ? "••••" : Fmt.fiat(ownedValue))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
        .padding(14)
        .abtCard(radius: 16)
        .padding(.top, 14)
    }

    private var statsGrid: some View {
        let coin = current
        let high = prices.max() ?? coin?.high24h ?? 0
        let low = prices.min() ?? coin?.low24h ?? 0
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                MetricCell(title: "Capitalizzazione", value: Fmt.compact(coin?.marketCap ?? 0))
                MetricCell(title: "Volume 24h", value: Fmt.compact(coin?.totalVolume ?? 0))
            }
            HStack(spacing: 10) {
                MetricCell(title: "Massimo periodo", value: Fmt.price(high))
                MetricCell(title: "Minimo periodo", value: Fmt.price(low))
            }
        }
        .padding(.top, 14)
    }

    private func load() async {
        isLoading = true
        if detail == nil {
            detail = await store.loadCoin(id: coinID) ?? coin
        }
        await loadChart()
        isLoading = false
    }

    private func loadChart() async {
        do {
            let values = try await MarketService.shared.chart(coinID: coinID, range: range, currency: "usd")
            prices = values
            chartError = values.count < 2 ? "Serie prezzi non disponibile." : nil
        } catch {
            if !error.isCancellation {
                chartError = error.localizedDescription
            }
        }
    }
}

// MARK: - Add position

struct AddPositionView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var coin: Coin?
    var editing: Position?

    @State private var selected: Coin?
    @State private var query = ""
    @State private var catalogResults: [CoinListItem] = []
    @State private var amountText = ""
    @State private var costText = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var error: String?
    @State private var searchTask: Task<Void, Never>?

    init(coin: Coin? = nil, editing: Position? = nil) {
        self.coin = coin
        self.editing = editing
        let starting: Coin? = coin ?? editing.map {
            Coin.placeholder(
                id: $0.coinID,
                symbol: $0.symbol.lowercased(),
                name: $0.name,
                price: $0.lastPrice
            )
        }
        _selected = State(initialValue: starting)
        if let editing = editing {
            _amountText = State(initialValue: Self.coinString(editing.amount))
            _costText = State(initialValue: String(format: "%.2f", editing.costBasis * CurrencyService.shared.rate(for: Fmt.code)))
            _date = State(initialValue: editing.date)
            _note = State(initialValue: editing.note)
        }
    }

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var cost: Double {
        return Double(costText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var marketPrice: Double {
        guard let coin = selected else { return 0 }
        return store.livePrice(for: coin.id) ?? coin.currentPrice
    }

    private var displayPrice: Double {
        return marketPrice * store.displayRate
    }

    private var totalCost: Double {
        return cost > 0 ? cost : amount * displayPrice
    }

    private var totalCostUSD: Double {
        return store.toUSD(totalCost)
    }

    private var amountBinding: Binding<String> {
        Binding(
            get: { amountText },
            set: { value in
                amountText = value
                let cleaned = value.replacingOccurrences(of: ",", with: ".")
                if value.isEmpty {
                    costText = ""
                    return
                }
                guard let parsed = Double(cleaned) else { return }
                if parsed > 0, displayPrice > 0 {
                    costText = String(format: "%.2f", parsed * displayPrice)
                }
            }
        )
    }

    private var costBinding: Binding<String> {
        Binding(
            get: { costText },
            set: { value in
                costText = value
                let cleaned = value.replacingOccurrences(of: ",", with: ".")
                if value.isEmpty {
                    amountText = ""
                    return
                }
                guard let parsed = Double(cleaned) else { return }
                if parsed > 0, displayPrice > 0 {
                    amountText = Self.coinString(parsed / displayPrice)
                }
            }
        )
    }

    private var insufficient: Bool {
        return editing == nil && totalCostUSD > 0.005 && totalCostUSD > store.cashBalance + 0.01
    }

    /// Posizione già presente con lo stesso simbolo: l'acquisto si somma, non duplica.
    private func mergedPosition(for coin: Coin) -> Position? {
        let symbol = coin.symbolUpper.uppercased()
        return store.positions.first {
            $0.symbol.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() == symbol
        }
    }

    private static func coinString(_ value: Double) -> String {
        if value >= 1000 { return String(format: "%.2f", value) }
        if value >= 1 { return String(format: "%.4f", value) }
        return String(format: "%.8f", value)
    }

    private var filteredCoins: [Coin] {
        let trimmed = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !trimmed.isEmpty else { return store.coins }
        return store.coins.filter {
            $0.symbol.lowercased().contains(trimmed) || $0.name.lowercased().contains(trimmed)
        }
    }

    var body: some View {
        SheetShell(
            title: selected == nil ? "Scegli una crypto" : (editing == nil ? "Nuova posizione" : "Modifica posizione"),
            subtitle: selected == nil ? "Cerca tra le prime 100 o nell'elenco completo" : nil
        ) {
            ScrollView {
                if selected == nil {
                    pickerContent
                } else {
                    formContent
                }
            }
        }
        .onChange(of: query) { _, value in
            guard selected == nil else { return }
            searchTask?.cancel()
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else {
                catalogResults = []
                return
            }
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 350_000_000)
                guard !Task.isCancelled else { return }
                let found = await store.searchCatalog(trimmed)
                guard !Task.isCancelled else { return }
                catalogResults = found
            }
        }
    }

    private var pickerContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            SearchField(text: $query, placeholder: "Nome o simbolo")
                .padding(.horizontal, 20)

            ForEach(filteredCoins) { coin in
                Button {
                    selected = coin
                    Haptics.tap()
                } label: {
                    HStack(spacing: 12) {
                        CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(coin.symbolUpper)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Text(coin.name)
                                .font(.system(size: 11))
                                .foregroundStyle(Palette.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Text(Fmt.price(coin.currentPrice))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(ABTPressableStyle())
            }

            if !catalogResults.isEmpty {
                Text("Tutti i token")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                ForEach(catalogResults) { item in
                    Button {
                        Task {
                            if let coin = await store.loadCoin(id: item.id) {
                                selected = coin
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            CoinBadge(symbol: item.symbol, imageURL: "", size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.symbol.uppercased())
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(item.name)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
        .padding(.bottom, 24)
    }

    private var formContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let coin = selected {
                HStack(spacing: 12) {
                    CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(coin.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Prezzo attuale " + Fmt.price(marketPrice))
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    if self.coin == nil && editing == nil {
                        Button("Cambia") { selected = nil }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                    }
                }
                .padding(14)
                .abtCard(radius: 16)

                inputField(title: "Quantità posseduta", text: amountBinding, keyboard: .decimalPad, placeholder: "es. 0.25")
                inputField(title: "Costo totale (\(Fmt.code.uppercased()))", text: costBinding, keyboard: .decimalPad, placeholder: "quanto hai speso in totale")

                VStack(alignment: .leading, spacing: 7) {
                    Text("Data di acquisto")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)
                    DatePicker("", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .tint(Palette.accentBright)
                }

                inputField(title: "Note (opzionale)", text: $note, keyboard: .default, placeholder: "es. acquisto su exchange")

                VStack(spacing: 8) {
                    summaryRow("Prezzo attuale", Fmt.price(marketPrice))
                    if amount > 0 {
                        summaryRow("Controvalore", Fmt.fiat(amount * marketPrice))
                    }
                    if amount > 0 && cost > 0 {
                        summaryRow("Prezzo medio", Fmt.price(totalCostUSD / amount))
                    }
                    summaryRow("Liquidità disponibile", Fmt.fiat(store.cashBalance))
                    if totalCostUSD > 0 {
                        summaryRow("Dopo l'acquisto", Fmt.fiat(max(0, store.cashBalance - totalCostUSD)))
                    }
                    if editing == nil, amount > 0, let existing = mergedPosition(for: coin) {
                        summaryRow("Nuova quantità", Fmt.amount(existing.amount + amount) + " " + coin.symbolUpper)
                        summaryRow("Costo medio", Fmt.price((existing.costBasis + totalCostUSD) / (existing.amount + amount)))
                    }
                }
                .padding(12)
                .abtCard(radius: 14)

                if insufficient {
                    InlineBanner(
                        kind: .error,
                        message: "Fondi insufficienti: servono \(Fmt.fiat(totalCostUSD)), disponibili \(Fmt.fiat(store.cashBalance)). Aggiungi liquidità dal pannello “Liquidità”."
                    )
                }

                if let error = error {
                    InlineBanner(kind: .error, message: error)
                }

                Button(editing == nil ? "Salva posizione" : "Salva modifiche") { save(coin) }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(amount <= 0 || insufficient)
                    .opacity(amount > 0 && !insufficient ? 1 : 0.45)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 26)
    }

    private func inputField(title: String, text: Binding<String>, keyboard: UIKeyboardType, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            TextField("", text: text, prompt: Text(placeholder).foregroundStyle(Palette.textTertiary))
                .keyboardType(keyboard)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Palette.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
        }
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
        }
    }

    private func save(_ coin: Coin) {
        guard amount > 0 else {
            error = "Inserisci una quantità maggiore di zero."
            return
        }
        if var position = editing {
            guard totalCostUSD > 0 else {
                error = "Inserisci il costo totale dell'acquisto."
                return
            }
            position.amount = amount
            position.costBasis = totalCostUSD
            position.date = date
            position.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            position.lastPrice = marketPrice
            store.updatePosition(position)
            Haptics.success()
            dismiss()
            return
        }
        let total = totalCostUSD
        guard total > 0 else {
            error = "Inserisci il costo totale dell'acquisto."
            return
        }
        guard store.cashBalance + 0.01 >= total else {
            error = "Fondi insufficienti: servono \(Fmt.fiat(total)), disponibili \(Fmt.fiat(store.cashBalance))."
            Haptics.warning()
            return
        }
        store.registerPurchase(
            coin: coin,
            amount: amount,
            costBasis: total,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        Haptics.success()
        dismiss()
    }
}
