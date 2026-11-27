import SwiftUI

// MARK: - Opzione asset

struct AssetOption: Identifiable {
    let id: String
    let label: String
}

// MARK: - Hub trading e mercati

struct TradingToolsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var tool: Tool?

    private enum Tool: String, Identifiable {
        case limitOrders, multiConvert, roundUp, slippage, autoRules, watchlist, calendar, sentiment, weekly, advancedAlerts, premarket, holdingsNews

        var id: String { rawValue }

        var title: String {
            switch self {
            case .limitOrders: return "Ordini limite"
            case .multiConvert: return "Conversione multipla"
            case .roundUp: return "Salvadanaio"
            case .slippage: return "Limite di slippage"
            case .autoRules: return "Regole automatiche"
            case .watchlist: return "Watchlist condivisa"
            case .calendar: return "Calendario economico"
            case .sentiment: return "Sentiment delle news"
            case .weekly: return "Riepilogo settimanale"
            case .advancedAlerts: return "Avvisi avanzati"
            case .premarket: return "Riepilogo pre-market"
            case .holdingsNews: return "News dei tuoi asset"
            }
        }

        var icon: String {
            switch self {
            case .limitOrders: return "chart.line.flattrend.xyaxis"
            case .multiConvert: return "arrow.triangle.branch"
            case .roundUp: return "banknote"
            case .slippage: return "slider.horizontal.3"
            case .autoRules: return "gearshape.2.fill"
            case .watchlist: return "star.circle.fill"
            case .calendar: return "calendar"
            case .sentiment: return "face.smiling"
            case .weekly: return "doc.text.magnifyingglass"
            case .advancedAlerts: return "bell.badge.fill"
            case .premarket: return "sunrise.fill"
            case .holdingsNews: return "newspaper.fill"
            }
        }

        var subtitle: String {
            switch self {
            case .limitOrders: return "Esecuzione al prezzo scelto"
            case .multiConvert: return "Un tap, più destinazioni"
            case .roundUp: return "Arrotondamenti accantonati"
            case .slippage: return "Tolleranza di esecuzione"
            case .autoRules: return "Conversioni a soglia"
            case .watchlist: return "Condividi i preferiti"
            case .calendar: return "Appuntamenti macro"
            case .sentiment: return "Tono degli articoli"
            case .weekly: return "Sintesi degli ultimi 7 giorni"
            case .advancedAlerts: return "Volumi, cap e gas"
            case .premarket: return "Prima dell'apertura"
            case .holdingsNews: return "Solo ciò che possiedi"
            }
        }
    }

    var body: some View {
        SheetShell(title: "Trading e mercati", subtitle: "Ordini, regole e analisi") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SettingsCard(title: "Conversioni") {
                        row(.multiConvert)
                        divider
                        row(.limitOrders)
                        divider
                        row(.autoRules)
                        divider
                        row(.slippage)
                        divider
                        row(.roundUp)
                    }

                    SettingsCard(title: "Mercati") {
                        row(.watchlist)
                        divider
                        row(.calendar)
                        divider
                        row(.sentiment)
                        divider
                        row(.weekly)
                        divider
                        row(.premarket)
                    }

                    SettingsCard(title: "Avvisi e news") {
                        row(.advancedAlerts)
                        divider
                        row(.holdingsNews)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .sheet(item: $tool) { item in
            Group {
                switch item {
                case .limitOrders: LimitOrdersView()
                case .multiConvert: MultiConvertView()
                case .roundUp: RoundUpView()
                case .slippage: SlippageView()
                case .autoRules: AutoRulesView()
                case .watchlist: WatchlistShareView()
                case .calendar: EconomicCalendarView()
                case .sentiment: NewsSentimentView()
                case .weekly: WeeklySummaryView()
                case .advancedAlerts: AdvancedAlertsView()
                case .premarket: PreMarketView()
                case .holdingsNews: HoldingsNewsView()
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

// MARK: - Ordini limite

struct LimitOrdersView: View {
    @EnvironmentObject private var store: AppStore

    @State private var coinID = ""
    @State private var amountText = ""
    @State private var targetText = ""
    @State private var above = false
    @State private var destination = "fiat:usd"
    @State private var message: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var target: Double {
        return store.toUSD(Double(targetText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    private var options: [AssetOption] {
        var seen: [String] = []
        var list: [AssetOption] = []
        for position in store.positions where !seen.contains(position.coinID) {
            seen.append(position.coinID)
            list.append(AssetOption(id: "coin:" + position.coinID, label: position.symbol))
        }
        let code = Fmt.code.lowercased()
        if !list.contains(where: { $0.id == "fiat:" + code }) {
            list.append(AssetOption(id: "fiat:" + code, label: code.uppercased()))
        }
        return list
    }

    private func label(_ key: String) -> String {
        return options.first(where: { $0.id == key })?.label ?? store.conversionLabel(for: key)
    }

    var body: some View {
        SheetShell(title: "Ordini limite", subtitle: "Eseguiti quando il prezzo è raggiunto") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Menu {
                            ForEach(store.positions) { position in
                                Button(position.symbol) { coinID = position.coinID }
                            }
                        } label: {
                            pickerLabel(coinID.isEmpty ? "Scegli asset" : store.symbol(for: coinID))
                        }

                        HStack(spacing: 8) {
                            TextField("", text: $amountText, prompt: Text("quantità").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .foregroundStyle(Palette.text)
                            Divider().frame(height: 20).overlay(Palette.stroke)
                            TextField("", text: $targetText, prompt: Text("prezzo soglia").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .foregroundStyle(Palette.text)
                        }
                        .font(.system(size: 14, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Picker("Condizione", selection: $above) {
                            Text("Sotto").tag(false)
                            Text("Sopra").tag(true)
                        }
                        .pickerStyle(.segmented)

                        Menu {
                            ForEach(options) { option in
                                Button(option.label) { destination = option.id }
                            }
                        } label: {
                            pickerLabel("Verso " + label(destination))
                        }

                        if let message {
                            InlineBanner(kind: .info, message: message)
                        }

                        Button("Crea ordine") {
                            guard !coinID.isEmpty, amount > 0, target > 0 else { return }
                            store.addLimitOrder(
                                LimitOrder(
                                    fromKey: "coin:" + coinID,
                                    toKey: destination,
                                    amount: amount,
                                    targetPriceUSD: target,
                                    above: above
                                )
                            )
                            amountText = ""
                            targetText = ""
                            message = "Ordine creato: verrà eseguito quando il prezzo raggiunge la soglia."
                            Haptics.success()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                    }
                    .padding(14)
                    .abtCard()

                    Button("Valuta ordini ora") {
                        store.evaluateLimitOrders()
                        message = "Valutazione completata."
                        Haptics.tap()
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())

                    if store.limitOrders.isEmpty {
                        EmptyStateView(icon: "chart.line.flattrend.xyaxis", title: "Nessun ordine", message: "Gli ordini limite vengono controllati quando apri questa schermata e aggiorni i prezzi.")
                    } else {
                        ForEach(store.limitOrders) { order in
                            HStack(spacing: 10) {
                                Image(systemName: order.above ? "arrow.up.right" : "arrow.down.right")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(order.enabled ? Palette.accentBright : Palette.textTertiary)
                                    .frame(width: 26, height: 26)
                                    .background(Palette.cardAlt, in: Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(Fmt.amount(order.amount, decimals: 4)) \(label(order.fromKey)) → \(label(order.toKey))")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text((order.above ? "Sopra " : "Sotto ") + Fmt.price(order.targetPriceUSD) + (order.enabled ? "" : " · eseguito o sospeso"))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { order.enabled },
                                    set: { _ in store.toggleLimitOrder(order.id) }
                                ))
                                .labelsHidden()
                                .tint(Palette.accent)
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removeLimitOrder(order.id)
                                } label: {
                                    Label("Elimina", systemImage: "trash")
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

    private func pickerLabel(_ text: String) -> some View {
        HStack {
            Text(text)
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
}

// MARK: - Conversione multipla

struct MultiConvertView: View {
    @EnvironmentObject private var store: AppStore

    @State private var fromKey = ""
    @State private var amountText = ""
    @State private var targets: [String] = []
    @State private var results: [String] = []
    @State private var error: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var options: [AssetOption] {
        var seen: [String] = []
        var list: [AssetOption] = []
        for position in store.positions where !seen.contains(position.coinID) {
            seen.append(position.coinID)
            list.append(AssetOption(id: "coin:" + position.coinID, label: position.symbol))
        }
        let code = Fmt.code.lowercased()
        list.append(AssetOption(id: "fiat:" + code, label: code.uppercased()))
        return list
    }

    private func label(_ key: String) -> String {
        return options.first(where: { $0.id == key })?.label ?? store.conversionLabel(for: key)
    }

    var body: some View {
        SheetShell(title: "Conversione multipla", subtitle: "Dividi un importo su più asset") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Menu {
                        ForEach(options) { option in
                            Button(option.label) { fromKey = option.id }
                        }
                    } label: {
                        HStack {
                            Text(fromKey.isEmpty ? "Da quale asset" : "Da " + label(fromKey))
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
                        TextField("", text: $amountText, prompt: Text("importo").foregroundStyle(Palette.textTertiary))
                            .keyboardType(.decimalPad)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        if !fromKey.isEmpty {
                            Text("disp. " + Fmt.amount(store.availableBalance(for: fromKey), decimals: 4))
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Text("Destinazioni")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.textSecondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                        ForEach(options.filter { $0.id != fromKey }) { option in
                            Button {
                                if let index = targets.firstIndex(of: option.id) {
                                    targets.remove(at: index)
                                } else if targets.count < 3 {
                                    targets.append(option.id)
                                }
                                Haptics.tap()
                            } label: {
                                Text(option.label)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(targets.contains(option.id) ? .white : Palette.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(
                                        targets.contains(option.id) ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt),
                                        in: Capsule()
                                    )
                            }
                            .buttonStyle(ABTPressableStyle())
                        }
                    }

                    if let error {
                        InlineBanner(kind: .error, message: error)
                    }

                    Button("Converti in parti uguali") {
                        convert()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(fromKey.isEmpty || amount <= 0 || targets.isEmpty)

                    if !results.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Risultato")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            ForEach(results, id: \.self) { line in
                                Text(line)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .padding(14)
                        .abtCard()
                    }

                    Text("L'importo viene diviso in parti uguali tra le destinazioni scelte. Se una conversione non è possibile, le altre proseguono.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }

    private func convert() {
        error = nil
        results = []
        let parts = Double(targets.count)
        guard parts > 0 else { return }
        let slice = amount / parts
        var lines: [String] = []
        for target in targets {
            do {
                let line = try store.convertCurrency(from: fromKey, to: target, amount: slice)
                lines.append(line)
            } catch {
                lines.append("Errore verso \(label(target)): \(error.localizedDescription)")
            }
        }
        results = lines
        amountText = ""
        Haptics.success()
    }
}

// MARK: - Salvadanaio arrotondamenti

struct RoundUpView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        SheetShell(title: "Salvadanaio", subtitle: "Arrotondamenti dei pagamenti") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Toggle(isOn: Binding(
                        get: { store.roundUpEnabled },
                        set: { store.setRoundUpEnabled($0) }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Arrotonda ogni pagamento")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("La differenza finisce nel salvadanaio")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                    .tint(Palette.accent)
                    .padding(14)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 4) {
                        Text("NEL SALVADANAIO")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(Palette.textTertiary)
                        Text(Fmt.fiat(store.roundUpJarUSD))
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(Palette.text)
                            .monospacedDigit()
                        Text("Arrotondamento al multiplo di 5 nella valuta scelta")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .abtCard()

                    Button("Versa in liquidità") {
                        store.emptyRoundUpJar()
                        Haptics.success()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(store.roundUpJarUSD <= 0)

                    Text("Esempio: un pagamento di 12,40 € arrotonda a 15 € e mette da parte 2,60 €. Il salvadanaio è interno all'app e non muove denaro reale.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Slippage

struct SlippageView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        SheetShell(title: "Slippage", subtitle: "Tolleranza di esecuzione") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Tolleranza massima")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text(String(format: "%.2f%%", store.slippagePercent))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        Slider(
                            value: Binding(
                                get: { store.slippagePercent },
                                set: { store.setSlippage($0) }
                            ),
                            in: 0...3,
                            step: 0.1
                        )
                        .tint(Palette.accent)
                    }
                    .padding(14)
                    .abtCard()

                    MetricCell(title: "Importo minimo garantito su 100", value: Fmt.currency(100 * (1 - store.slippagePercent / 100), code: Fmt.code, decimals: 2))

                    Text("La tolleranza viene mostrata prima di confermare una conversione: oltre questa differenza l'operazione va ripetuta con un prezzo aggiornato.")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(14)
                        .abtCard()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Regole automatiche

struct AutoRulesView: View {
    @EnvironmentObject private var store: AppStore

    @State private var coinID = ""
    @State private var triggerText = ""
    @State private var amountText = ""
    @State private var destination = "fiat:usd"
    @State private var message: String?

    private var trigger: Double {
        return store.toUSD(Double(triggerText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    private var amountUSD: Double {
        return store.toUSD(Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0)
    }

    var body: some View {
        SheetShell(title: "Regole automatiche", subtitle: "Converti quando il prezzo supera la soglia") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Menu {
                            ForEach(store.positions) { position in
                                Button(position.symbol) { coinID = position.coinID }
                            }
                        } label: {
                            HStack {
                                Text(coinID.isEmpty ? "Scegli asset" : store.symbol(for: coinID))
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
                            TextField("", text: $triggerText, prompt: Text("prezzo soglia").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .foregroundStyle(Palette.text)
                            Divider().frame(height: 20).overlay(Palette.stroke)
                            TextField("", text: $amountText, prompt: Text("controvalore da convertire").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .foregroundStyle(Palette.text)
                        }
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Menu {
                            ForEach(store.coins.prefix(12)) { coin in
                                Button(coin.symbolUpper) { destination = "coin:" + coin.id }
                            }
                            Button(Fmt.code.uppercased()) { destination = "fiat:" + Fmt.code.lowercased() }
                        } label: {
                            Text("Verso " + store.conversionLabel(for: destination))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 11)
                                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        if let message {
                            InlineBanner(kind: .info, message: message)
                        }

                        Button("Crea regola") {
                            guard !coinID.isEmpty, trigger > 0, amountUSD > 0 else { return }
                            store.addConversionRule(
                                ConversionRule(
                                    coinID: coinID,
                                    symbol: store.symbol(for: coinID),
                                    triggerUSD: trigger,
                                    amountUSD: amountUSD,
                                    toKey: destination
                                )
                            )
                            triggerText = ""
                            amountText = ""
                            message = "Regola attiva: si esegue quando il prezzo raggiunge la soglia."
                            Haptics.success()
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                    }
                    .padding(14)
                    .abtCard()

                    Button("Valuta regole ora") {
                        store.evaluateConversionRules()
                        message = "Regole valutate."
                        Haptics.tap()
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())

                    if store.conversionRules.isEmpty {
                        EmptyStateView(icon: "gearshape.2", title: "Nessuna regola", message: "Le regole convertono automaticamente quando il prezzo supera la soglia indicata.")
                    } else {
                        ForEach(store.conversionRules) { rule in
                            HStack(spacing: 10) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(rule.enabled ? Palette.accentBright : Palette.textTertiary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(rule.symbol + " sopra " + Fmt.price(rule.triggerUSD))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text("Converti " + Fmt.fiat(rule.amountUSD) + " in " + store.conversionLabel(for: rule.toKey))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { rule.enabled },
                                    set: { _ in store.toggleConversionRule(rule.id) }
                                ))
                                .labelsHidden()
                                .tint(Palette.accent)
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                            .contextMenu {
                                Button(role: .destructive) {
                                    store.removeConversionRule(rule.id)
                                } label: {
                                    Label("Elimina", systemImage: "trash")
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

// MARK: - Watchlist condivisa

struct WatchlistShareView: View {
    @EnvironmentObject private var store: AppStore

    private var text: String {
        var lines = ["Watchlist ABT Wallet"]
        for coin in store.favoriteCoins {
            lines.append("\(coin.symbolUpper) · \(Fmt.price(coin.currentPrice)) · \(Fmt.percent(coin.priceChange24h ?? 0))")
        }
        if store.favoriteCoins.isEmpty {
            lines.append("Nessun asset nei preferiti")
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        SheetShell(title: "Watchlist", subtitle: "Condividi i preferiti") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if store.favoriteCoins.isEmpty {
                        EmptyStateView(icon: "star", title: "Nessun preferito", message: "Aggiungi asset ai preferiti dalla Home per condividerli.")
                    } else {
                        ForEach(store.favoriteCoins) { coin in
                            HStack(spacing: 10) {
                                CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 28)
                                Text(coin.symbolUpper)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Spacer()
                                Text(Fmt.price(coin.currentPrice))
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.textSecondary)
                                ChangePill(percent: coin.priceChange24h ?? 0, compact: true)
                            }
                            .padding(12)
                            .abtCard(radius: 14)
                        }

                        ShareLink(item: text) {
                            Label("Condividi watchlist", systemImage: "square.and.arrow.up")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Palette.accent, in: Capsule())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Calendario economico

struct EconomicCalendarView: View {
    private var events: [EconomicEvent] { EconomicCalendar.upcoming() }

    var body: some View {
        SheetShell(title: "Calendario economico", subtitle: "Appuntamenti macro del mese") {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(events) { event in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(spacing: 2) {
                                Text(Fmt.dateGroup(event.date))
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Palette.text)
                                Text(Fmt.time(event.date))
                                    .font(.system(size: 9))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .frame(width: 74, alignment: .leading)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(event.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Text(event.detail)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 4)
                            Text(event.impactLabel)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(event.impactColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(event.impactColor.opacity(0.14), in: Capsule())
                        }
                        .padding(12)
                        .abtCard(radius: 14)
                    }

                    Text("Calendario indicativo dei principali appuntamenti macro. Le date possono variare: verifica sempre le fonti ufficiali.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Sentiment news

struct NewsSentimentView: View {
    @EnvironmentObject private var store: AppStore

    private var scored: [(item: NewsItem, score: Int)] {
        return store.newsItems.prefix(30).map { item in
            (item, NewsSentiment.score(item.title + " " + item.summary))
        }
    }

    private var average: Double {
        guard !scored.isEmpty else { return 0 }
        return Double(scored.reduce(0) { $0 + $1.score }) / Double(scored.count)
    }

    var body: some View {
        SheetShell(title: "Sentiment", subtitle: "Tono delle ultime notizie") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        MetricCell(title: "Indice medio", value: String(format: "%+.1f", average))
                        MetricCell(title: "Articoli", value: "\(scored.count)")
                    }

                    if scored.isEmpty {
                        EmptyStateView(icon: "newspaper", title: "Nessuna news", message: "Aggiorna le news dalla tab dedicata.")
                    } else {
                        ForEach(scored, id: \.item.id) { row in
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(NewsSentiment.color(row.score))
                                    .frame(width: 7, height: 7)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.item.title)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                        .lineLimit(2)
                                    Text(row.item.source + " · " + row.item.relativeTime)
                                        .font(.system(size: 9))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer(minLength: 4)
                                Text(NewsSentiment.label(row.score))
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(NewsSentiment.color(row.score))
                            }
                            .padding(10)
                            .abtCard(radius: 12)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Riepilogo settimanale

struct WeeklySummaryView: View {
    @EnvironmentObject private var store: AppStore

    private var weekPayments: Double {
        let start = Date().addingTimeInterval(-7 * 86_400)
        return store.payments.filter { $0.date >= start }.reduce(0) { $0 + $1.amount }
    }

    private var weekConversions: Int {
        let start = Date().addingTimeInterval(-7 * 86_400)
        return store.conversions.filter { $0.date >= start }.count
    }

    private var change: Double? {
        guard let oldest = store.history.first, oldest.valueUSD > 0 else { return nil }
        return (store.portfolioValue - oldest.valueUSD) / oldest.valueUSD * 100
    }

    private var best: Position? {
        return store.sortedPositions.first
    }

    private var text: String {
        var lines = ["Riepilogo settimanale ABT Wallet"]
        lines.append("Valore portafoglio: " + Fmt.fiat(store.portfolioValue))
        if let change { lines.append("Variazione: " + Fmt.percent(change)) }
        lines.append("Pagamenti: " + Fmt.currency(weekPayments, code: Fmt.code, decimals: 2))
        lines.append("Conversioni: \(weekConversions)")
        if let best { lines.append("Asset principale: \(best.symbol) · \(Fmt.fiat(store.value(of: best)))") }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        SheetShell(title: "Settimana", subtitle: "Sintesi degli ultimi 7 giorni") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        MetricCell(title: "Portafoglio", value: Fmt.fiat(store.portfolioValue))
                        MetricCell(title: "Variazione", value: change == nil ? "—" : Fmt.percent(change ?? 0))
                    }
                    HStack(spacing: 8) {
                        MetricCell(title: "Pagamenti 7g", value: Fmt.currency(weekPayments, code: Fmt.code, decimals: 2))
                        MetricCell(title: "Conversioni", value: "\(weekConversions)")
                    }

                    if let best {
                        HStack(spacing: 10) {
                            CoinBadge(symbol: best.symbol, imageURL: best.image, size: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Asset principale")
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                                Text(best.symbol + " · " + Fmt.fiat(store.value(of: best)))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .abtCard()
                    }

                    if let fear = store.fearGreed {
                        HStack {
                            Text("Sentiment di mercato")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text("\(fear.value) · " + fear.italianLabel)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(fear.color)
                        }
                        .padding(14)
                        .abtCard()
                    }

                    ShareLink(item: text) {
                        Label("Condividi riepilogo", systemImage: "square.and.arrow.up")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Palette.accent, in: Capsule())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - Avvisi avanzati

struct AdvancedAlertsView: View {
    @EnvironmentObject private var store: AppStore

    @State private var kind = "volume"
    @State private var coinID = ""
    @State private var thresholdText = ""

    private var threshold: Double {
        return Double(thresholdText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private func triggered(_ alert: AdvancedAlert) -> Bool {
        switch alert.kind {
        case "volume":
            guard let coin = store.coins.first(where: { $0.id == alert.coinID }), let volume = coin.totalVolume else { return false }
            return alert.above ? volume >= alert.threshold : volume <= alert.threshold
        case "cap":
            guard let coin = store.coins.first(where: { $0.id == alert.coinID }), let cap = coin.marketCap else { return false }
            return alert.above ? cap >= alert.threshold : cap <= alert.threshold
        default:
            guard let gas = store.gasEstimates.first else { return false }
            return alert.above ? gas.gwei >= alert.threshold : gas.gwei <= alert.threshold
        }
    }

    var body: some View {
        SheetShell(title: "Avvisi avanzati", subtitle: "Volumi, capitalizzazione e gas") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Tipo", selection: $kind) {
                        Text("Volumi").tag("volume")
                        Text("Market cap").tag("cap")
                        Text("Gas").tag("gas")
                    }
                    .pickerStyle(.segmented)

                    if kind != "gas" {
                        Menu {
                            ForEach(store.coins.prefix(40)) { coin in
                                Button(coin.symbolUpper) { coinID = coin.id }
                            }
                        } label: {
                            HStack {
                                Text(coinID.isEmpty ? "Scegli asset" : store.symbol(for: coinID))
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
                    }

                    HStack(spacing: 8) {
                        Text(kind == "gas" ? "gwei" : Fmt.symbol(for: Fmt.code))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.textSecondary)
                        TextField("", text: $thresholdText, prompt: Text("soglia").foregroundStyle(Palette.textTertiary))
                            .keyboardType(.decimalPad)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                    .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button("Aggiungi avviso") {
                        guard threshold > 0 else { return }
                        if kind != "gas" && coinID.isEmpty { return }
                        let value = kind == "gas" ? threshold : store.toUSD(threshold)
                        store.addAdvancedAlert(
                            AdvancedAlert(
                                kind: kind,
                                coinID: coinID,
                                symbol: kind == "gas" ? "GAS" : store.symbol(for: coinID),
                                threshold: value
                            )
                        )
                        thresholdText = ""
                        Haptics.success()
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    if store.advancedAlerts.isEmpty {
                        EmptyStateView(icon: "bell.badge", title: "Nessun avviso", message: "Aggiungi una soglia per volumi, capitalizzazione o costo del gas.")
                    } else {
                        ForEach(store.advancedAlerts) { alert in
                            HStack(spacing: 10) {
                                Image(systemName: alert.icon)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(triggered(alert) ? Palette.negative : Palette.accentBright)
                                    .frame(width: 26, height: 26)
                                    .background(Palette.cardAlt, in: Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(alert.kindLabel + " · " + alert.symbol)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text((alert.above ? "Sopra " : "Sotto ") + Fmt.compact(alert.threshold))
                                        .font(.system(size: 10))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Text(triggered(alert) ? "Raggiunto" : "In attesa")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(triggered(alert) ? Palette.negative : Palette.textTertiary)
                                Button {
                                    store.removeAdvancedAlert(alert.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(Palette.textTertiary)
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

// MARK: - Pre-market

struct PreMarketView: View {
    @EnvironmentObject private var store: AppStore

    private var movers: [Coin] {
        return store.coins.sorted { abs($0.priceChange24h ?? 0) > abs($1.priceChange24h ?? 0) }.prefix(5).map { $0 }
    }

    private var averageGas: Double {
        guard !store.gasEstimates.isEmpty else { return 0 }
        return store.gasEstimates.reduce(0) { $0 + $1.gwei } / Double(store.gasEstimates.count)
    }

    var body: some View {
        SheetShell(title: "Pre-market", subtitle: "Contesto prima di operare") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        MetricCell(title: "Gas medio", value: String(format: "%.1f gwei", averageGas))
                        if let global = store.globalMarket {
                            MetricCell(title: "Cap. globale", value: Fmt.compact(global.marketCapUSD))
                        }
                        if let fear = store.fearGreed {
                            MetricCell(title: "Sentiment", value: "\(fear.value)")
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Movimenti più ampi (24h)")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        ForEach(movers) { coin in
                            HStack(spacing: 8) {
                                CoinBadge(symbol: coin.symbol, imageURL: coin.image, size: 22)
                                Text(coin.symbolUpper)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                Spacer()
                                Text(Fmt.price(coin.currentPrice))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Palette.textSecondary)
                                ChangePill(percent: coin.priceChange24h ?? 0, compact: true)
                            }
                        }
                    }
                    .padding(14)
                    .abtCard()

                    Text("Le crypto sono scambiabili 24 ore su 24: questo riepilogo aggrega i dati live per aiutarti a preparare la giornata. Non è un consiglio finanziario.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}

// MARK: - News dei tuoi asset

struct HoldingsNewsView: View {
    @EnvironmentObject private var store: AppStore

    private var keywords: [String] {
        var list: [String] = []
        for position in store.positions {
            list.append(position.symbol.lowercased())
            list.append(position.name.lowercased())
        }
        return Array(Set(list.filter { $0.count > 2 }))
    }

    private var items: [NewsItem] {
        guard !keywords.isEmpty else { return store.newsItems }
        return store.newsItems.filter { item in
            let text = (item.title + " " + item.summary).lowercased()
            return keywords.contains { text.contains($0) }
        }
    }

    var body: some View {
        SheetShell(title: "News dei tuoi asset", subtitle: "Solo le notizie collegate") {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: Binding(
                        get: { store.holdingsNewsOnly },
                        set: { value in
                            store.holdingsNewsOnly = value
                            store.persist()
                        }
                    )) {
                        Text("Filtro attivo sui possedimenti")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Palette.text)
                    }
                    .tint(Palette.accent)

                    if items.isEmpty {
                        EmptyStateView(icon: "newspaper", title: "Nessuna notizia", message: "Nessun articolo recente cita gli asset che possiedi.")
                    } else {
                        ForEach(items.prefix(30)) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                                    .lineLimit(3)
                                Text(item.source + " · " + item.relativeTime)
                                    .font(.system(size: 10))
                                    .foregroundStyle(Palette.textTertiary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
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
