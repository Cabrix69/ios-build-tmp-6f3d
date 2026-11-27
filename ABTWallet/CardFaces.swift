import SwiftUI

// MARK: - Sfondo grafico della carta

/// Disegna lo sfondo della carta in codice: gradiente del design più una trama
/// (mesh, onde, spazzolato, olografico, carbonio, griglia, marmo, metallo).
struct CardBackdrop: View {
    let gradient: LinearGradient
    let backdrop: CardDesign.Backdrop
    let ink: Color
    var cornerRadius: CGFloat = 26

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(gradient)
                texture(size)
                    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            }
        }
    }

    @ViewBuilder
    private func texture(_ size: CGSize) -> some View {
        switch backdrop {
        case .mesh:
            ZStack {
                RadialGradient(colors: [Color.white.opacity(0.24), .clear],
                               center: UnitPoint(x: 0.12, y: 0.02),
                               startRadius: 1, endRadius: size.width * 0.72)
                RadialGradient(colors: [ink.opacity(0.20), .clear],
                               center: UnitPoint(x: 0.98, y: 1.05),
                               startRadius: 1, endRadius: size.width * 0.85)
                RadialGradient(colors: [ink.opacity(0.12), .clear],
                               center: UnitPoint(x: 0.80, y: 0.12),
                               startRadius: 1, endRadius: size.width * 0.45)
            }
        case .wave:
            ZStack {
                ForEach(0..<5, id: \.self) { index in
                    Path { path in
                        let y = size.height * (0.20 + Double(index) * 0.15)
                        path.move(to: CGPoint(x: -24, y: y))
                        path.addCurve(
                            to: CGPoint(x: size.width + 24, y: y - size.height * 0.10),
                            control1: CGPoint(x: size.width * 0.34, y: y - size.height * 0.22),
                            control2: CGPoint(x: size.width * 0.66, y: y + size.height * 0.22)
                        )
                    }
                    .stroke(ink.opacity(0.11), lineWidth: 1.3)
                }
            }
        case .brushed:
            ZStack {
                Path { path in
                    var y: CGFloat = 0
                    while y < size.height {
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                        y += 3
                    }
                }
                .stroke(ink.opacity(0.06), lineWidth: 0.6)
                LinearGradient(colors: [Color.white.opacity(0.18), .clear, Color.black.opacity(0.14)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        case .holographic:
            ZStack {
                AngularGradient(
                    gradient: Gradient(colors: [
                        Color(hex: 0xFF6B6B), Color(hex: 0xFFD166), Color(hex: 0x7BE495),
                        Color(hex: 0x6BCBFF), Color(hex: 0xC58BFF), Color(hex: 0xFF6B6B)
                    ]),
                    center: .center
                )
                .opacity(0.30)
                .blendMode(.overlay)
                .blur(radius: 1)
                LinearGradient(colors: [.clear, Color.white.opacity(0.22), .clear],
                               startPoint: .topTrailing, endPoint: .bottomLeading)
            }
        case .carbon:
            Path { path in
                var x: CGFloat = -size.height
                while x < size.width + size.height {
                    path.move(to: CGPoint(x: x, y: size.height))
                    path.addLine(to: CGPoint(x: x + size.height, y: 0))
                    x += 7
                }
            }
            .stroke(ink.opacity(0.08), lineWidth: 3)
        case .grid:
            Path { path in
                var x: CGFloat = 0
                while x < size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += 22
                }
                var y: CGFloat = 0
                while y < size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += 22
                }
            }
            .stroke(ink.opacity(0.07), lineWidth: 0.7)
        case .marble:
            ZStack {
                Ellipse()
                    .fill(Color.white.opacity(0.20))
                    .frame(width: size.width * 0.85, height: size.height * 0.55)
                    .rotationEffect(.degrees(-22))
                    .offset(x: -size.width * 0.22, y: -size.height * 0.18)
                    .blur(radius: 24)
                Ellipse()
                    .fill(ink.opacity(0.18))
                    .frame(width: size.width * 0.70, height: size.height * 0.60)
                    .rotationEffect(.degrees(16))
                    .offset(x: size.width * 0.28, y: size.height * 0.26)
                    .blur(radius: 28)
                Ellipse()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: size.width * 0.45, height: size.height * 0.28)
                    .offset(x: size.width * 0.10, y: -size.height * 0.12)
                    .blur(radius: 16)
            }
        case .metal:
            ZStack {
                HStack(spacing: 0) {
                    ForEach(0..<9, id: \.self) { index in
                        Rectangle()
                            .fill(Color.white.opacity(index % 2 == 0 ? 0.07 : 0.0))
                    }
                }
                LinearGradient(colors: [Color.white.opacity(0.30), .clear, Color.black.opacity(0.16)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }
}

// MARK: - Elementi comuni

private func cardLook(_ card: AssetCard) -> (gradient: LinearGradient, ink: Color, backdrop: CardDesign.Backdrop, radius: CGFloat) {
    if let design = card.design {
        return (design.gradient, design.ink, design.backdrop, 26)
    }
    let theme = AssetCardTheme(base: BrandColor.fallback(for: card.symbol), seed: card.symbol)
    return (theme.gradient, theme.ink, .mesh, 26)
}

private struct CardChip: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0xEBDCA8), Color(hex: 0xB79A55)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            VStack(spacing: 3) {
                Rectangle().fill(Color.black.opacity(0.18)).frame(height: 1)
                Rectangle().fill(Color.black.opacity(0.18)).frame(height: 1)
            }
            .padding(.horizontal, 3)
            Rectangle().fill(Color.black.opacity(0.14)).frame(width: 1).padding(.vertical, 5)
        }
        .frame(width: 32, height: 24)
    }
}

private struct ContactlessMark: View {
    let ink: Color

    var body: some View {
        HStack(spacing: 1.5) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(ink.opacity(0.55 + Double(index) * 0.15))
                    .frame(width: 2, height: CGFloat(6 + index * 4))
            }
        }
        .rotationEffect(.degrees(90))
    }
}

/// Bottone per mettere la carta nei preferiti.
struct CardFavoriteButton: View {
    let isOn: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isOn ? "star.fill" : "star")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isOn ? Color(hex: 0xFFD60A) : Color.white.opacity(0.92))
                .padding(7)
                .background(Color.black.opacity(0.32), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
        }
        .buttonStyle(ABTPressableStyle())
        .accessibilityLabel(isOn ? "Rimuovi dai preferiti" : "Aggiungi ai preferiti")
    }
}

private struct NetworkBadge: View {
    let network: CardNetwork?
    let ink: Color

    var body: some View {
        Text(network?.badge ?? "ABT")
            .font(.system(size: 9, weight: .heavy, design: .rounded))
            .foregroundStyle(ink)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(ink.opacity(0.15), in: Capsule())
    }
}

// MARK: - Fronte: nome carta, valuta, quantità

struct CardFrontFace: View {
    let card: AssetCard

    private var design: CardDesign? { card.design }
    private var ink: Color { cardLook(card).ink }
    private var layout: CardDesign.Layout { design?.layout ?? .classic }
    private var cardName: String {
        card.nickname.isEmpty ? (design?.name ?? card.name) : card.nickname
    }
    private var amountText: String {
        Fmt.amount(card.amount, decimals: card.amount < 1 ? 6 : 3)
    }

    var body: some View {
        ZStack {
            CardBackdrop(gradient: cardLook(card).gradient,
                         backdrop: cardLook(card).backdrop,
                         ink: ink)

            VStack(alignment: .leading, spacing: 0) {
                switch layout {
                case .classic: classicBody
                case .minimal: minimalBody
                case .centered: centeredBody
                case .stacked: stackedBody
                }
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
    }

    // MARK: Varianti

    private var classicBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if design?.showsChip ?? true { CardChip() }
                if design?.showsContactless ?? true { ContactlessMark(ink: ink) }
                Spacer()
                NetworkBadge(network: card.network, ink: ink)
            }
            Spacer(minLength: 8)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(cardName.uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Text(card.symbol)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.7))
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 1) {
                    Text("QUANTITÀ EFFETTIVA")
                        .font(.system(size: 7, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(ink.opacity(0.62))
                    Text(amountText)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(ink)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
        }
    }

    private var minimalBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(cardName.uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(ink.opacity(0.85))
                    .lineLimit(1)
                Spacer()
                NetworkBadge(network: card.network, ink: ink)
            }
            Spacer(minLength: 10)
            Text(amountText)
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(card.symbol + " · quantità effettiva")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(ink.opacity(0.66))
            Spacer(minLength: 6)
            Text("ABT WALLET")
                .font(.system(size: 8, weight: .heavy))
                .tracking(2.4)
                .foregroundStyle(ink.opacity(0.5))
        }
    }

    private var centeredBody: some View {
        VStack(alignment: .center, spacing: 8) {
            HStack {
                Spacer()
                NetworkBadge(network: card.network, ink: ink)
            }
            Spacer(minLength: 4)
            Text(cardName.uppercased())
                .font(.system(size: 13, weight: .bold))
                .tracking(2)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Text(card.symbol + " · quantità effettiva")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(ink.opacity(0.66))
            Spacer(minLength: 4)
            Text(amountText)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            if design?.showsChip ?? true { CardChip().padding(.top, 2) }
        }
        .frame(maxWidth: .infinity)
    }

    private var stackedBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(cardName.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.6)
                    .foregroundStyle(ink.opacity(0.9))
                    .lineLimit(1)
                Spacer()
                if design?.showsContactless ?? true { ContactlessMark(ink: ink) }
            }
            Spacer(minLength: 6)
            Text("QUANTITÀ EFFETTIVA")
                .font(.system(size: 7, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(ink.opacity(0.6))
            Text(amountText + " " + card.symbol)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Spacer(minLength: 8)
            HStack(alignment: .bottom) {
                if design?.showsChip ?? true { CardChip() }
                Spacer()
                NetworkBadge(network: card.network, ink: ink)
            }
        }
    }
}

// MARK: - Retro: numero, titolare, indirizzo wallet

struct CardBackFace: View {
    let card: AssetCard

    private var ink: Color { cardLook(card).ink }

    var body: some View {
        ZStack {
            CardBackdrop(gradient: cardLook(card).gradient,
                         backdrop: cardLook(card).backdrop,
                         ink: ink)
            Color.black.opacity(0.24)

            VStack(alignment: .leading, spacing: 0) {
                // Banda magnetica
                Rectangle()
                    .fill(Color.black.opacity(0.82))
                    .frame(height: 40)
                    .padding(.top, 14)

                VStack(alignment: .leading, spacing: 10) {
                    // Striscia firma
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.white.opacity(0.90))
                        .frame(height: 26)
                        .overlay(alignment: .center) {
                            Text(card.username)
                                .font(.system(size: 10, weight: .medium).italic())
                                .foregroundStyle(Color.black.opacity(0.65))
                                .lineLimit(1)
                        }
                        .overlay(alignment: .trailing) {
                            Text("ABT")
                                .font(.system(size: 8, weight: .heavy))
                                .foregroundStyle(Color.black.opacity(0.45))
                                .padding(.trailing, 6)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("NUMERO CARTA")
                            .font(.system(size: 7, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(ink.opacity(0.62))
                        Text(card.maskedNumber)
                            .font(.system(size: 15, weight: .semibold, design: .monospaced))
                            .tracking(1.8)
                            .foregroundStyle(ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }

                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("TITOLARE")
                                .font(.system(size: 7, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(ink.opacity(0.62))
                            Text(card.username)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(ink)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 6)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("INDIRIZZO WALLET")
                                .font(.system(size: 7, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(ink.opacity(0.62))
                            Text(card.addressLabel)
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundStyle(ink)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 0)

                    HStack {
                        Text("ABT WALLET")
                            .font(.system(size: 7, weight: .heavy))
                            .tracking(2)
                            .foregroundStyle(ink.opacity(0.5))
                        Spacer()
                        NetworkBadge(network: card.network, ink: ink)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 16)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
    }
}

// MARK: - Carta girevole

/// Fronte essenziale, retro con i dati: si gira con un tocco o trascinando in orizzontale.
struct FlippableCardFace: View {
    let card: AssetCard

    @State private var angle: Double = 0
    @State private var dragStart: Double?

    private var normalized: Double {
        let value = angle.truncatingRemainder(dividingBy: 360)
        return value < 0 ? value + 360 : value
    }

    private var showsBack: Bool {
        normalized > 90 && normalized < 270
    }

    var body: some View {
        ZStack {
            if showsBack {
                CardBackFace(card: card)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else {
                CardFrontFace(card: card)
            }
        }
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .gesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in
                    if dragStart == nil { dragStart = angle }
                    angle = (dragStart ?? 0) + Double(value.translation.width) * 0.6
                }
                .onEnded { value in
                    let base = dragStart ?? angle
                    dragStart = nil
                    let projected = base + Double(value.predictedEndTranslation.width) * 0.6
                    let snapped = (projected / 180).rounded() * 180
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                        angle = snapped.truncatingRemainder(dividingBy: 360)
                    }
                    Haptics.tap()
                }
        )
        .onTapGesture {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.82)) {
                angle = showsBack ? 0 : 180
            }
            Haptics.tap()
        }
    }
}
