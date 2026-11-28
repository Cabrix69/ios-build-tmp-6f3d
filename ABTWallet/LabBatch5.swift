import SwiftUI
import UIKit

// MARK: - Batch 5 · Carte e design (10 funzioni)

struct LabBatch5Section: View {
    var body: some View {
        LabGroup(title: "5 · Carte e design") {
            LabLink(icon: "paintbrush.pointed.fill", title: "Card studio", subtitle: "Disegna la tua carta ideale") { LabCardStudioView() }
            LabDivider()
            LabLink(icon: "gauge.with.dots.needle.67percent", title: "Limiti della carta", subtitle: "Giorno, settimana, mese") { LabCardLimitsView() }
            LabDivider()
            LabLink(icon: "creditcard.and.123", title: "Carta virtuale", subtitle: "Numero valido Luhn, CVV e blocco") { LabVirtualCardView() }
            LabDivider()
            LabLink(icon: "snowflake", title: "Blocco programmato", subtitle: "Congela la carta in certe ore") { LabFreezeScheduleView() }
            LabDivider()
            LabLink(icon: "airplane.departure", title: "Modalità viaggio", subtitle: "Paesi abilitati e restrizioni") { LabTravelModeView() }
            LabDivider()
            LabLink(icon: "star.circle.fill", title: "Programma perk", subtitle: "Punti, livelli e premi") { LabPerksView() }
            LabDivider()
            LabLink(icon: "doc.plaintext.fill", title: "Estratto conto", subtitle: "Riepilogo mensile condivisibile") { LabStatementView() }
            LabDivider()
            LabLink(icon: "key.horizontal.fill", title: "PIN della carta", subtitle: "Genera e verifica con biometria") { LabCardPINView() }
            LabDivider()
            LabLink(icon: "arrow.triangle.2.circlepath.circle.fill", title: "Sostituzione carta", subtitle: "Procedura guidata in tre passi") { LabReplaceCardView() }
            LabDivider()
            LabLink(icon: "chart.bar.doc.horizontal.fill", title: "Insight di spesa", subtitle: "Esercenti, giorni e categorie") { LabSpendInsightsView() }
        }
    }
}

// MARK: 41 · Card studio

struct LabCardStudioView: View {
    @EnvironmentObject private var store: AppStore
    @State private var holder = Lab.text("studioHolder")
    @State private var colorIndex = Int(Lab.number("studioColor"))
    @State private var pattern = Int(Lab.number("studioPattern"))
    @State private var shine = Lab.flag("studioShine")

    private let colors: [UInt32] = [0x2E7BFF, 0x0B1324, 0xAF52DE, 0xFF2D55, 0x35D07F, 0xFFB020]
    private let patterns = ["Nessuno", "Onde", "Griglia", "Stelle"]

    private var baseColor: Color {
        return Color(hex: colors[max(0, min(colors.count - 1, colorIndex))])
    }

    var body: some View {
        LabScreen(title: "Card studio", subtitle: "Anteprima dal vivo e salvataggio del design per la carta virtuale.") {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [baseColor.darkened(0.2), baseColor.lightened(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(height: 190)
                patternLayer
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        ABTLogoMark(size: 30)
                        Text("ABT")
                            .font(.system(size: 13, weight: .black))
                            .tracking(2)
                            .foregroundStyle(.white)
                        Spacer()
                        Image(systemName: "wave.3.right")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    Spacer()
                    Text("•••• •••• •••• " + (store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4))
                        .font(.system(size: 15, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TITOLARE")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                            Text(holder.isEmpty ? (store.profile.username.isEmpty ? "ABT OWNER" : store.profile.username.uppercased()) : holder.uppercased())
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Text("VALID 12/29")
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }
                .padding(16)
                if shine {
                    LinearGradient(colors: [.white.opacity(0), .white.opacity(0.22), .white.opacity(0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .rotationEffect(.degrees(18))
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 190)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))

            LabBox(title: "Design", icon: "paintbrush.pointed.fill") {
                LabField(title: "Nome sul fronte", text: $holder, placeholder: "Il tuo nome")
                Text("Colore")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 10) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { pair in
                        Button {
                            colorIndex = pair.offset
                            Lab.setNumber(Double(pair.offset), "studioColor")
                        } label: {
                            Circle()
                                .fill(Color(hex: pair.element))
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(Color.white.opacity(colorIndex == pair.offset ? 0.95 : 0.1), lineWidth: 2))
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    Spacer()
                }
                Picker("Motivo", selection: $pattern) {
                    ForEach(Array(patterns.enumerated()), id: \.offset) { pair in
                        Text(pair.element).tag(pair.offset)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: pattern) { _, value in
                    Lab.setNumber(Double(value), "studioPattern")
                }
                Toggle(isOn: Binding(
                    get: { shine },
                    set: { value in
                        shine = value
                        Lab.setFlag(value, "studioShine")
                    }
                )) {
                    Text("Riflesso metallico")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabButton(title: "Salva design", icon: "checkmark.seal.fill") {
                    Lab.setText(holder, "studioHolder")
                    Lab.setNumber(Double(colorIndex), "studioColor")
                    Lab.setNumber(Double(pattern), "studioPattern")
                    Lab.setFlag(shine, "studioShine")
                    Haptics.success()
                }
            }
        }
    }

    @ViewBuilder
    private var patternLayer: some View {
        if pattern == 1 {
            GeometryReader { proxy in
                Path { path in
                    var y: CGFloat = 20
                    while y < proxy.size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addCurve(to: CGPoint(x: proxy.size.width, y: y + 12), control1: CGPoint(x: proxy.size.width * 0.3, y: y + 26), control2: CGPoint(x: proxy.size.width * 0.7, y: y - 14))
                        y += 34
                    }
                }
                .stroke(Color.white.opacity(0.12), lineWidth: 1.2)
            }
        } else if pattern == 2 {
            GeometryReader { proxy in
                Path { path in
                    var x: CGFloat = 0
                    while x < proxy.size.width {
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                        x += 26
                    }
                    var y: CGFloat = 0
                    while y < proxy.size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                        y += 26
                    }
                }
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
            }
        } else if pattern == 3 {
            GeometryReader { proxy in
                ForEach(0..<14, id: \.self) { index in
                    Circle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: CGFloat(2 + (index % 3) * 2))
                        .position(
                            x: proxy.size.width * CGFloat((index * 37) % 100) / 100,
                            y: proxy.size.height * CGFloat((index * 53) % 100) / 100
                        )
                }
            }
        }
    }
}

// MARK: 42 · Limiti carta

struct LabCardLimitsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var daily: Double = Lab.number("limitDaily") == 0 ? 250 : Lab.number("limitDaily")
    @State private var weekly: Double = Lab.number("limitWeekly") == 0 ? 1000 : Lab.number("limitWeekly")
    @State private var monthly: Double = Lab.number("limitMonthly") == 0 ? 3000 : Lab.number("limitMonthly")

    private func spent(days: Int) -> Double {
        let limit = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        return store.payments.filter { $0.date >= limit && $0.refunded != true }.reduce(0) {
            $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency))
        }
    }

    var body: some View {
        LabScreen(title: "Limiti della carta", subtitle: "Tetti di spesa che l'app controlla sullo storico reale.") {
            LabBox(title: "Limiti", icon: "gauge.with.dots.needle.67percent") {
                LabNumberField(title: "Limite giornaliero", value: $daily)
                LabNumberField(title: "Limite settimanale", value: $weekly)
                LabNumberField(title: "Limite mensile", value: $monthly)
                LabButton(title: "Salva limiti", icon: "checkmark") {
                    Lab.setNumber(daily, "limitDaily")
                    Lab.setNumber(weekly, "limitWeekly")
                    Lab.setNumber(monthly, "limitMonthly")
                    Haptics.success()
                }
            }

            LabBox(title: "Consumo", icon: "chart.bar.fill") {
                limitRow(title: "Oggi", spentValue: spent(days: 0), limit: daily)
                LabDivider()
                limitRow(title: "Ultimi 7 giorni", spentValue: spent(days: 7), limit: weekly)
                LabDivider()
                limitRow(title: "Ultimi 30 giorni", spentValue: spent(days: 30), limit: monthly)
            }

            if spent(days: 0) > daily {
                InlineBanner(kind: .error, message: "Hai superato il limite giornaliero.")
            } else if spent(days: 30) > monthly {
                InlineBanner(kind: .error, message: "Hai superato il limite mensile.")
            } else {
                InlineBanner(kind: .success, message: "Spese entro i limiti impostati.")
            }
        }
    }

    private func limitRow(title: String, spentValue: Double, limit: Double) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text(Fmt.currency(spentValue, code: "USD", decimals: 2) + " / " + Fmt.currency(limit, code: "USD", decimals: 2))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(spentValue > limit ? Palette.negative : Palette.textSecondary)
            }
            LabBar(ratio: limit > 0 ? spentValue / limit : 0, tint: spentValue > limit ? Palette.negative : Palette.accent, height: 5)
        }
        .padding(.vertical, 6)
    }
}

// MARK: 43 · Carta virtuale

struct LabVirtualCardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var number = Lab.text("virtualNumber")
    @State private var expiry = Lab.text("virtualExpiry")
    @State private var cvv = Lab.text("virtualCVV")
    @State private var frozen = Lab.flag("virtualFrozen")
    @State private var showCVV = false

    var body: some View {
        LabScreen(title: "Carta virtuale", subtitle: "Un numero di carta valido secondo Luhn, generato sul dispositivo.") {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x0E1526), Color(hex: 0x1B2A4A)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(height: 180)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("ABT VIRTUAL")
                            .font(.system(size: 11, weight: .black))
                            .tracking(2)
                            .foregroundStyle(.white)
                        Spacer()
                        Image(systemName: frozen ? "snowflake" : "creditcard")
                            .font(.system(size: 15))
                            .foregroundStyle(frozen ? Color(hex: 0x7FD9FF) : .white.opacity(0.8))
                    }
                    Spacer()
                    Text(number.isEmpty ? "•••• •••• •••• ••••" : grouped(number))
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white)
                    HStack {
                        Text(expiry.isEmpty ? "MM/AA" : expiry)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.8))
                        Spacer()
                        Text(showCVV ? (cvv.isEmpty ? "---" : cvv) : "CVV •••")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .padding(16)
            }
            .frame(height: 180)

            LabBox(title: "Gestione", icon: "creditcard.and.123") {
                LabButton(title: number.isEmpty ? "Genera carta" : "Genera un nuovo numero", icon: "sparkles") {
                    number = LabGen.cardNumber(prefix: "4242")
                    let month = Int.random(in: 1...12)
                    let year = Int.random(in: 28...33)
                    expiry = String(format: "%02d/%02d", month, year)
                    cvv = String(format: "%03d", Int.random(in: 100...999))
                    Lab.setText(number, "virtualNumber")
                    Lab.setText(expiry, "virtualExpiry")
                    Lab.setText(cvv, "virtualCVV")
                    Haptics.success()
                }
                if !number.isEmpty {
                    HStack(spacing: 8) {
                        LabSmallButton(title: "Copia numero", icon: "doc.on.doc") {
                            LabClipboard.copyTemporarily(number, seconds: 45)
                        }
                        LabSmallButton(title: showCVV ? "Nascondi CVV" : "Mostra CVV", icon: "eye", tint: Palette.textSecondary) {
                            showCVV.toggle()
                        }
                        LabSmallButton(title: frozen ? "Riattiva" : "Congela", icon: "snowflake", tint: frozen ? Palette.positive : Color(hex: 0x7FD9FF)) {
                            frozen.toggle()
                            Lab.setFlag(frozen, "virtualFrozen")
                        }
                        Spacer()
                    }
                }
                LabRow(title: "Validità Luhn", trailing: number.isEmpty ? "—" : (LabGen.validLuhn(number) ? "Valido" : "Non valido"), tint: number.isEmpty ? Palette.textSecondary : (LabGen.validLuhn(number) ? Palette.positive : Palette.negative))
            }

            LabBox(title: "Sicurezza", icon: "lock.shield.fill") {
                LabNote(text: "Il numero è generato casualmente e non è collegato a nessun circuito reale: serve per provare l'interfaccia e i controlli. Non inserirlo in siti esterni.")
            }
        }
    }

    private func grouped(_ value: String) -> String {
        var parts: [String] = []
        var index = value.startIndex
        while index < value.endIndex {
            let end = value.index(index, offsetBy: 4, limitedBy: value.endIndex) ?? value.endIndex
            parts.append(String(value[index..<end]))
            index = end
        }
        return parts.joined(separator: " ")
    }
}

// MARK: 44 · Blocco programmato

struct LabFreezeScheduleView: View {
    @State private var enabled = Lab.flag("freezeSchedule")
    @State private var startHour = Int(Lab.has("freezeStart") ? Lab.number("freezeStart") : 23)
    @State private var endHour = Int(Lab.has("freezeEnd") ? Lab.number("freezeEnd") : 7)

    private var isFrozenNow: Bool {
        let hour = Calendar.current.component(.hour, from: Date())
        if !enabled { return false }
        if startHour <= endHour { return hour >= startHour && hour < endHour }
        return hour >= startHour || hour < endHour
    }

    var body: some View {
        LabScreen(title: "Blocco programmato", subtitle: "Congela la carta nelle ore in cui non vuoi poter pagare.") {
            LabBox(title: "Programma", icon: "snowflake") {
                Toggle(isOn: Binding(
                    get: { enabled },
                    set: { value in
                        enabled = value
                        Lab.setFlag(value, "freezeSchedule")
                    }
                )) {
                    Text("Attivo")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                HStack {
                    Text("Dalle")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $startHour, in: 0...23) {
                        Text(String(format: "%02d:00", startHour))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                    .onChange(of: startHour) { _, value in
                        Lab.setNumber(Double(value), "freezeStart")
                    }
                }
                HStack {
                    Text("Alle")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    Stepper(value: $endHour, in: 0...23) {
                        Text(String(format: "%02d:00", endHour))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Palette.text)
                    }
                    .fixedSize()
                    .onChange(of: endHour) { _, value in
                        Lab.setNumber(Double(value), "freezeEnd")
                    }
                }
            }

            LabBox(title: "Adesso", icon: "clock.fill") {
                HStack(spacing: 10) {
                    Image(systemName: isFrozenNow ? "snowflake" : "checkmark.circle.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(isFrozenNow ? Color(hex: 0x7FD9FF) : Palette.positive)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isFrozenNow ? "Carta congelata" : "Carta attiva")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Palette.text)
                        Text("Ora sono le " + Fmt.time(Date()))
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    Spacer()
                }
            }

            LabBox(title: "Come si comporta", icon: "info.circle.fill") {
                LabNote(text: "Durante la finestra di blocco i pagamenti vengono rifiutati nell'interfaccia. La carta salvata e lo storico restano intatti.")
            }
        }
    }
}

// MARK: 45 · Modalità viaggio

struct LabTravelModeView: View {
    @State private var enabled = Lab.flag("travelMode")
    @State private var countries: [String] = Lab.list("travelCountries")
    @State private var spending: Double = Lab.number("travelBudget")

    private let options = ["Italia", "Francia", "Spagna", "Germania", "Regno Unito", "Stati Uniti", "Giappone", "Emirati Arabi"]

    var body: some View {
        LabScreen(title: "Modalità viaggio", subtitle: "Autorizza i paesi in cui userai la carta e tieni un budget di viaggio.") {
            LabBox(title: "Interruttore", icon: "airplane.departure") {
                Toggle(isOn: Binding(
                    get: { enabled },
                    set: { value in
                        enabled = value
                        Lab.setFlag(value, "travelMode")
                    }
                )) {
                    Text("Modalità viaggio attiva")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                }
                .tint(Palette.accent)
                LabNumberField(title: "Budget di viaggio", value: $spending)
                LabButton(title: "Salva budget", icon: "checkmark") {
                    Lab.setNumber(spending, "travelBudget")
                    Haptics.success()
                }
            }

            LabBox(title: "Paesi abilitati · \(countries.count)", icon: "globe") {
                ForEach(options, id: \.self) { country in
                    HStack {
                        Text(country)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                        Button {
                            if let index = countries.firstIndex(of: country) {
                                countries.remove(at: index)
                            } else {
                                countries.append(country)
                            }
                            Lab.setList(countries, "travelCountries")
                        } label: {
                            Image(systemName: countries.contains(country) ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 16))
                                .foregroundStyle(countries.contains(country) ? Palette.positive : Palette.textTertiary)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    .padding(.vertical, 7)
                    if country != options.last { LabDivider() }
                }
            }

            LabBox(title: "Riepilogo", icon: "doc.text.fill") {
                LabRow(title: "Budget", trailing: Fmt.currency(spending, code: "USD", decimals: 0))
                LabDivider()
                LabRow(title: "Paesi", trailing: countries.isEmpty ? "Nessuno" : "\(countries.count)")
                LabDivider()
                LabRow(title: "Stato", trailing: enabled ? "Attivo" : "Spento", tint: enabled ? Palette.positive : Palette.textSecondary)
            }
        }
    }
}

// MARK: 46 · Programma perk

struct LabPerksView: View {
    @EnvironmentObject private var store: AppStore
    @State private var redeemed: [String] = Lab.list("perksRedeemed")

    private var points: Int {
        let spend = store.payments.filter { $0.refunded != true }.reduce(0) {
            $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency))
        }
        return Int(spend) + redeemed.count
    }

    private var tier: String {
        if points >= 2000 { return "Platino" }
        if points >= 1000 { return "Oro" }
        if points >= 300 { return "Argento" }
        return "Base"
    }

    private let perks: [(String, Int, String)] = [
        ("Tema esclusivo", 100, "paintpalette.fill"),
        ("Cashback +1%", 250, "arrow.uturn.backward.circle.fill"),
        ("Carta virtuale extra", 400, "creditcard.fill"),
        ("Badge Platino", 800, "crown.fill"),
        ("Supporto prioritario", 1200, "headphones")
    ]

    var body: some View {
        LabScreen(title: "Programma perk", subtitle: "Ogni spesa genera punti: riscatta i premi che preferisci.") {
            LabBox(title: "Il tuo livello", icon: "star.circle.fill") {
                LabStatRow {
                    LabStat(label: "Punti", value: "\(points)", tint: Palette.accentBright)
                    LabStat(label: "Livello", value: tier)
                    LabStat(label: "Riscatti", value: "\(redeemed.count)")
                }
                LabBar(ratio: min(1, Double(points) / 2000), tint: Color(hex: 0xFFB020), height: 7)
                Text(points < 2000 ? "\(2000 - points) punti al livello Platino" : "Livello massimo raggiunto")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)
            }

            LabBox(title: "Premi", icon: "gift.fill") {
                ForEach(Array(perks.enumerated()), id: \.offset) { pair in
                    HStack(spacing: 10) {
                        Image(systemName: pair.element.2)
                            .font(.system(size: 14))
                            .foregroundStyle(Color(hex: 0xFFB020))
                            .frame(width: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("\(pair.element.1) punti")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        if redeemed.contains(pair.element.0) {
                            LabTag(text: "OTTENUTO", color: Palette.positive)
                        } else {
                            LabSmallButton(title: "Riscatta", icon: "gift", tint: points >= pair.element.1 ? Palette.accent : Palette.textTertiary) {
                                guard points >= pair.element.1 else { return }
                                redeemed.append(pair.element.0)
                                Lab.setList(redeemed, "perksRedeemed")
                                Haptics.success()
                            }
                        }
                    }
                    .padding(.vertical, 7)
                    if pair.offset < perks.count - 1 { LabDivider() }
                }
            }

            InlineBanner(kind: .info, message: "I punti sono calcolati sullo storico locale dei pagamenti.")
        }
    }
}

// MARK: 47 · Estratto conto

struct LabStatementView: View {
    @EnvironmentObject private var store: AppStore

    private var monthPayments: [PaymentRecord] {
        let calendar = Calendar.current
        return store.payments.filter { calendar.isDate($0.date, equalTo: Date(), toGranularity: .month) }
    }

    private var total: Double {
        return monthPayments.filter { $0.refunded != true }.reduce(0) {
            $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency))
        }
    }

    private var statement: String {
        var lines = ["ABT WALLET · ESTRATTO CONTO", LabDate.monthLabel(), ""]
        lines.append("Titolare: " + (store.profile.username.isEmpty ? "Utente ABT" : store.profile.username))
        lines.append("Carta: •••• " + (store.activeCardLast4.isEmpty ? "----" : store.activeCardLast4))
        lines.append("")
        for payment in monthPayments {
            lines.append(LabDate.short(payment.date) + "  " + (payment.merchant ?? payment.symbol) + "  " + payment.formatted)
        }
        lines.append("")
        lines.append("Totale speso: " + Fmt.currency(total, code: "USD", decimals: 2))
        lines.append("Movimenti: \(monthPayments.count)")
        lines.append("Fine estratto · " + LabDate.stamp())
        return lines.joined(separator: "\n")
    }

    var body: some View {
        LabScreen(title: "Estratto conto", subtitle: "Riepilogo del mese in corso, pronto da condividere.") {
            LabBox(title: LabDate.monthLabel(), icon: "doc.plaintext.fill") {
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(total, code: "USD", decimals: 2), tint: Palette.negative)
                    LabStat(label: "Movimenti", value: "\(monthPayments.count)")
                    LabStat(label: "Media", value: Fmt.currency(monthPayments.isEmpty ? 0 : total / Double(monthPayments.count), code: "USD", decimals: 2))
                }
            }

            LabBox(title: "Movimenti", icon: "list.bullet.rectangle") {
                if monthPayments.isEmpty { LabEmpty(text: "Nessun movimento questo mese.") }
                ForEach(monthPayments) { payment in
                    LabRow(
                        title: payment.merchant ?? payment.symbol,
                        subtitle: LabDate.long(payment.date) + " · " + PaymentCategory.from(payment.category).label,
                        trailing: payment.formatted,
                        tint: payment.refunded == true ? Palette.textTertiary : Palette.text
                    )
                }
            }

            Text(statement)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .abtCard()

            HStack(spacing: 8) {
                LabSmallButton(title: "Copia", icon: "doc.on.doc") {
                    LabClipboard.copy(statement)
                }
                LabShareRow(text: statement, label: "Condividi")
                Spacer()
            }
        }
    }
}

// MARK: 48 · PIN carta

struct LabCardPINView: View {
    @State private var pin = Keychain.hasPassword(for: "card-pin") ? "••••" : ""
    @State private var generated = Lab.text("cardPinHint")
    @State private var input = ""
    @State private var unlocked = false
    @State private var message: String?

    var body: some View {
        LabScreen(title: "PIN della carta", subtitle: "Un PIN separato, conservato nel Portachiavi del dispositivo.") {
            LabBox(title: "PIN salvato", icon: "key.horizontal.fill") {
                HStack {
                    Text(pin.isEmpty ? "Nessun PIN" : pin)
                        .font(.system(size: 24, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Palette.text)
                        .tracking(6)
                    Spacer()
                    LabTag(text: pin.isEmpty ? "ASSENTE" : "ATTIVO", color: pin.isEmpty ? Palette.textTertiary : Palette.positive)
                }
                if !generated.isEmpty {
                    Text("Ultimo PIN generato: " + generated)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                }
                LabButton(title: pin.isEmpty ? "Genera PIN" : "Rigenera PIN", icon: "sparkles") {
                    var value = ""
                    for _ in 0..<4 { value.append(String(Int.random(in: 0...9))) }
                    Keychain.savePassword(value, for: "card-pin")
                    pin = "••••"
                    generated = value
                    Lab.setText(value, "cardPinHint")
                    message = "Nuovo PIN salvato nel Portachiavi."
                    Haptics.success()
                }
            }

            LabBox(title: "Verifica", icon: "lock.open.fill") {
                LabField(title: "Inserisci il PIN", text: $input, placeholder: "4 cifre", keyboard: .numberPad, secure: true)
                LabButton(title: "Verifica con biometria", icon: Biometrics.icon, enabled: input.count >= 4) {
                    LabAuth.confirm("Conferma per verificare il PIN della carta") { success in
                        guard success else {
                            message = "Verifica biometrica annullata."
                            return
                        }
                        if Keychain.verify(input, for: "card-pin") {
                            unlocked = true
                            message = "PIN corretto."
                            Haptics.success()
                        } else {
                            unlocked = false
                            message = "PIN errato."
                            Haptics.warning()
                        }
                        input = ""
                    }
                }
                if unlocked {
                    InlineBanner(kind: .success, message: "Carta sbloccata per questa sessione.")
                }
            }

            if let message {
                InlineBanner(kind: message.hasPrefix("Nuovo") || message == "PIN corretto." ? .success : .info, message: message)
            }
            LabNote(text: "Per sicurezza il PIN non viene mai mostrato dopo il salvataggio: viene scritto solo nel Portachiavi.")
        }
    }
}

// MARK: 49 · Sostituzione carta

struct LabReplaceCardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var step = 0
    @State private var reason = "Danneggiata"
    @State private var done = Lab.flag("cardReplaced")

    private let steps = ["Richiesta", "Conferma", "Spedizione"]

    var body: some View {
        LabScreen(title: "Sostituzione carta", subtitle: "Procedura guidata: la carta attuale viene rimossa e ne prepari una nuova.") {
            LabBox(title: "Avanzamento", icon: "arrow.triangle.2.circlepath.circle.fill") {
                HStack(spacing: 6) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { pair in
                        VStack(spacing: 4) {
                            Circle()
                                .fill(pair.offset <= step ? Palette.accent : Palette.cardAlt)
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Text("\(pair.offset + 1)")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(pair.offset <= step ? .white : Palette.textSecondary)
                                )
                            Text(pair.element)
                                .font(.system(size: 9))
                                .foregroundStyle(pair.offset <= step ? Palette.text : Palette.textTertiary)
                        }
                        .frame(maxWidth: .infinity)
                        if pair.offset < steps.count - 1 {
                            Rectangle()
                                .fill(pair.offset < step ? Palette.accent : Palette.cardAlt)
                                .frame(height: 2)
                                .padding(.bottom, 14)
                        }
                    }
                }
            }

            LabBox(title: "Dettagli", icon: "creditcard.fill") {
                Picker("Motivo", selection: $reason) {
                    Text("Danneggiata").tag("Danneggiata")
                    Text("Smarrita").tag("Smarrita")
                    Text("In scadenza").tag("In scadenza")
                    Text("Altra").tag("Altra")
                }
                .pickerStyle(.menu)
                .tint(Palette.accentBright)
                .frame(maxWidth: .infinity, alignment: .leading)
                LabRow(title: "Carta attuale", trailing: store.activeCardLast4.isEmpty ? "Nessuna" : "•••• " + store.activeCardLast4)
                LabDivider()
                LabRow(title: "Intestatario", trailing: store.activeCardHolder.isEmpty ? "—" : store.activeCardHolder)
            }

            LabBox(title: "Azioni", icon: "bolt.fill") {
                if done {
                    InlineBanner(kind: .success, message: "Sostituzione completata: inserisci la nuova carta da Impostazioni.")
                    LabButton(title: "Ricomincia", icon: "arrow.clockwise", tint: Palette.cardAlt) {
                        step = 0
                        done = false
                        Lab.setFlag(false, "cardReplaced")
                    }
                } else if step == 0 {
                    LabButton(title: "Richiedi sostituzione", icon: "paperplane.fill") { step = 1 }
                } else if step == 1 {
                    LabButton(title: "Confermo, rimuovi la carta", icon: "checkmark", tint: Palette.negative) {
                        store.removeSavedCard()
                        step = 2
                    }
                    LabButton(title: "Annulla", icon: "xmark", tint: Palette.cardAlt) { step = 0 }
                } else {
                    LabButton(title: "Completa", icon: "checkmark.circle.fill", tint: Palette.positive) {
                        done = true
                        Lab.setFlag(true, "cardReplaced")
                        Haptics.success()
                    }
                }
            }
            LabNote(text: "La sostituzione è simulata in locale: nessuna carta fisica viene ordinata, ma i dati della carta vengono rimossi dall'app.")
        }
    }
}

// MARK: 50 · Insight di spesa

struct LabSpendInsightsView: View {
    @EnvironmentObject private var store: AppStore

    private var payments: [PaymentRecord] {
        return store.payments.filter { $0.refunded != true }
    }

    private var total: Double {
        return payments.reduce(0) { $0 + ($1.debitUSD ?? store.usdValue(of: $1.amount, in: $1.currency)) }
    }

    private var byWeekday: [(String, Double)] {
        let labels = ["Dom", "Lun", "Mar", "Mer", "Gio", "Ven", "Sab"]
        var map: [Int: Double] = [:]
        for payment in payments {
            let weekday = Calendar.current.component(.weekday, from: payment.date)
            map[weekday, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        return (1...7).map { (labels[$0 - 1], map[$0] ?? 0) }
    }

    private var byMerchant: [(String, Double)] {
        var map: [String: Double] = [:]
        for payment in payments {
            let key = (payment.merchant ?? payment.symbol).trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { continue }
            map[key, default: 0] += payment.debitUSD ?? store.usdValue(of: payment.amount, in: payment.currency)
        }
        return Array(map.sorted { $0.value > $1.value }.prefix(8))
    }

    private var maxWeekday: Double {
        return max(byWeekday.map { $0.1 }.max() ?? 1, 1)
    }

    private var topMerchant: (String, Double)? {
        return byMerchant.first
    }

    var body: some View {
        LabScreen(title: "Insight di spesa", subtitle: "Abitudini ricavate dai pagamenti salvati sul dispositivo.") {
            LabBox(title: "Sintesi", icon: "chart.bar.doc.horizontal.fill") {
                LabStatRow {
                    LabStat(label: "Speso", value: Fmt.currency(total, code: "USD", decimals: 2))
                    LabStat(label: "Pagamenti", value: "\(payments.count)")
                    LabStat(label: "Media", value: Fmt.currency(payments.isEmpty ? 0 : total / Double(payments.count), code: "USD", decimals: 2))
                }
                if let top = topMerchant {
                    LabRow(title: "Esercente principale", subtitle: top.0, trailing: Fmt.currency(top.1, code: "USD", decimals: 2), tint: Palette.accentBright)
                }
            }

            LabBox(title: "Per giorno della settimana", icon: "calendar") {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(byWeekday.enumerated()), id: \.offset) { pair in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(pair.element.1 / maxWeekday > 0.66 ? Palette.accent : Palette.accent.opacity(0.45))
                                .frame(height: max(4, 70 * pair.element.1 / maxWeekday))
                            Text(pair.element.0)
                                .font(.system(size: 8))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 92, alignment: .bottom)
            }

            LabBox(title: "Top esercenti", icon: "storefront.fill") {
                if byMerchant.isEmpty { LabEmpty(text: "Nessun esercente registrato.") }
                ForEach(Array(byMerchant.enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(pair.element.0)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.text)
                                .lineLimit(1)
                            Spacer()
                            Text(Fmt.currency(pair.element.1, code: "USD", decimals: 2))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.textSecondary)
                        }
                        LabBar(ratio: total > 0 ? pair.element.1 / total : 0, height: 4)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}
