import SwiftUI
import UIKit

// MARK: - Design della carta

/// Una carta del catalogo: colori, circuito, layout e colore del testo calcolato
/// dal contrasto, così i dati restano leggibili su ogni fondo.
struct CardDesign: Identifiable, Hashable, Codable {
    enum Layout: String, Codable, CaseIterable {
        /// Chip in alto, nome in basso a sinistra, importo in basso a destra.
        case classic
        /// Nome in alto, importo grande al centro, niente chip.
        case minimal
        /// Nome e importo centrati, chip in alto al centro.
        case centered
        /// Nome in alto, importo grande a sinistra, circuito in basso a destra.
        case stacked

        var label: String {
            switch self {
            case .classic: return "Classico"
            case .minimal: return "Minimal"
            case .centered: return "Centrato"
            case .stacked: return "Verticale"
            }
        }
    }

    /// Sfondo grafico della carta, disegnato in codice (nessuna immagine esterna).
    enum Backdrop: String, Codable, CaseIterable {
        case mesh
        case wave
        case brushed
        case holographic
        case carbon
        case grid
        case marble
        case metal
    }

    let id: String
    let name: String
    let issuer: String
    let network: CardNetwork?
    let category: String
    let topHex: UInt32
    let bottomHex: UInt32
    let layout: Layout
    var backdrop: Backdrop = .mesh
    var showsChip: Bool = true
    var showsContactless: Bool = true

    init(id: String,
         name: String,
         issuer: String,
         network: CardNetwork?,
         category: String,
         topHex: UInt32,
         bottomHex: UInt32,
         layout: Layout,
         backdrop: Backdrop = .mesh,
         showsChip: Bool = true,
         showsContactless: Bool = true) {
        self.id = id
        self.name = name
        self.issuer = issuer
        self.network = network
        self.category = category
        self.topHex = topHex
        self.bottomHex = bottomHex
        self.layout = layout
        self.backdrop = backdrop
        self.showsChip = showsChip
        self.showsContactless = showsContactless
    }

    var gradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: topHex), Color(hex: bottomHex)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Testo bianco o quasi nero in base alla luminanza del fondo (contrasto migliore).
    var ink: Color {
        return CardDesign.readableInk(on: [topHex, bottomHex])
    }

    var secondaryInk: Color {
        return ink.opacity(ink == .white ? 0.68 : 0.62)
    }

    static func readableInk(on hexes: [UInt32]) -> Color {
        func linear(_ value: Double) -> Double {
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        func luminance(_ hex: UInt32) -> Double {
            let r = Double((hex >> 16) & 0xFF) / 255
            let g = Double((hex >> 8) & 0xFF) / 255
            let b = Double(hex & 0xFF) / 255
            return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }
        func contrast(_ first: Double, _ second: Double) -> Double {
            return (max(first, second) + 0.05) / (min(first, second) + 0.05)
        }

        let backgrounds = hexes.map(luminance)
        let darkInk = luminance(0x080B10)
        // Il colore del testo è quello che mantiene il contrasto migliore sul caso peggiore
        // del gradiente: così resta leggibile sia nella zona chiara sia in quella scura.
        let worstWithWhite = backgrounds.map { contrast(1.0, $0) }.min() ?? 21
        let worstWithDark = backgrounds.map { contrast(darkInk, $0) }.min() ?? 21
        return worstWithDark >= worstWithWhite ? Color(hex: 0x080B10) : .white
    }

    static func find(_ id: String) -> CardDesign? {
        return CardCatalog.all.first { $0.id == id }
    }
}

// MARK: - Catalogo

enum CardCatalog {
    static let categories = ["Tutte", "Circuiti", "Classiche", "Premium", "Business", "Stili"]

    static let all: [CardDesign] = [
        // Circuiti
        CardDesign(id: "visa-classic", name: "Visa Classic", issuer: "Visa", network: .visa, category: "Circuiti", topHex: 0x2C6BED, bottomHex: 0x0B2E7A, layout: .classic, backdrop: .mesh),
        CardDesign(id: "mastercard-standard", name: "Mastercard Standard", issuer: "Mastercard", network: .mastercard, category: "Circuiti", topHex: 0xE8453C, bottomHex: 0x7A1208, layout: .classic, backdrop: .wave),
        CardDesign(id: "amex-classic", name: "American Express", issuer: "American Express", network: .amex, category: "Circuiti", topHex: 0x3AA0F0, bottomHex: 0x00386E, layout: .classic, backdrop: .mesh),
        CardDesign(id: "discover-classic", name: "Discover", issuer: "Discover", network: .discover, category: "Circuiti", topHex: 0xFF9B4A, bottomHex: 0xB23A00, layout: .classic, backdrop: .wave),
        CardDesign(id: "jcb-classic", name: "JCB", issuer: "JCB", network: .jcb, category: "Circuiti", topHex: 0x4A86D8, bottomHex: 0x072E63, layout: .classic, backdrop: .grid),
        CardDesign(id: "unionpay-classic", name: "UnionPay", issuer: "UnionPay", network: .unionPay, category: "Circuiti", topHex: 0xE23B48, bottomHex: 0x6B0713, layout: .classic, backdrop: .wave),
        CardDesign(id: "diners-classic", name: "Diners Club", issuer: "Diners Club", network: .diners, category: "Circuiti", topHex: 0x4FA8D8, bottomHex: 0x0A3B57, layout: .classic, backdrop: .brushed),
        CardDesign(id: "maestro-classic", name: "Maestro", issuer: "Maestro", network: .maestro, category: "Circuiti", topHex: 0x3BB5E8, bottomHex: 0x0A4C7A, layout: .classic, backdrop: .wave),
        CardDesign(id: "mir-classic", name: "Mir", issuer: "Mir", network: .mir, category: "Circuiti", topHex: 0x2FA97A, bottomHex: 0x0A3A2A, layout: .classic, backdrop: .grid),
        CardDesign(id: "rupay-classic", name: "RuPay", issuer: "RuPay", network: .rupay, category: "Circuiti", topHex: 0x2AA98A, bottomHex: 0x0A3A33, layout: .classic, backdrop: .wave),

        // Classiche
        CardDesign(id: "classic-navy", name: "Blu notte", issuer: "ABT", network: nil, category: "Classiche", topHex: 0x2B3F6B, bottomHex: 0x0A1224, layout: .classic, backdrop: .mesh),
        CardDesign(id: "classic-ink", name: "Inchiostro", issuer: "ABT", network: nil, category: "Classiche", topHex: 0x2A2F3A, bottomHex: 0x080A0F, layout: .classic, backdrop: .carbon),
        CardDesign(id: "classic-sand", name: "Sabbia", issuer: "ABT", network: nil, category: "Classiche", topHex: 0xF2E4CE, bottomHex: 0xC7A87C, layout: .classic, backdrop: .marble),
        CardDesign(id: "classic-silver", name: "Argento", issuer: "ABT", network: nil, category: "Classiche", topHex: 0xF4F6F8, bottomHex: 0xB8C0CA, layout: .minimal, backdrop: .metal, showsChip: false),

        // Premium
        CardDesign(id: "premium-gold", name: "Oro", issuer: "ABT", network: nil, category: "Premium", topHex: 0xF7E7A8, bottomHex: 0xA9812A, layout: .classic, backdrop: .metal),
        CardDesign(id: "premium-platinum", name: "Platino", issuer: "ABT", network: nil, category: "Premium", topHex: 0xE9EDF2, bottomHex: 0x8E9AA8, layout: .centered, backdrop: .holographic),
        CardDesign(id: "premium-black", name: "Black", issuer: "ABT", network: nil, category: "Premium", topHex: 0x24262B, bottomHex: 0x05060A, layout: .centered, backdrop: .carbon),
        CardDesign(id: "premium-emerald", name: "Smeraldo", issuer: "ABT", network: nil, category: "Premium", topHex: 0x2FA37B, bottomHex: 0x08362A, layout: .classic, backdrop: .marble),
        CardDesign(id: "premium-ruby", name: "Rubino", issuer: "ABT", network: nil, category: "Premium", topHex: 0xC2375B, bottomHex: 0x4A0A1C, layout: .classic, backdrop: .mesh),

        // Business
        CardDesign(id: "business-steel", name: "Acciaio", issuer: "ABT", network: nil, category: "Business", topHex: 0x9AA6B2, bottomHex: 0x3A4652, layout: .minimal, backdrop: .brushed),
        CardDesign(id: "business-graphite", name: "Grafite", issuer: "ABT", network: nil, category: "Business", topHex: 0x4A4F58, bottomHex: 0x14171C, layout: .minimal, backdrop: .carbon),
        CardDesign(id: "business-corporate", name: "Corporate", issuer: "ABT", network: nil, category: "Business", topHex: 0x2E5C8A, bottomHex: 0x0C2338, layout: .classic, backdrop: .grid),

        // Stili
        CardDesign(id: "style-sunset", name: "Tramonto", issuer: "ABT", network: nil, category: "Stili", topHex: 0xFF8A5B, bottomHex: 0xC02D6A, layout: .centered, backdrop: .mesh),
        CardDesign(id: "style-ocean", name: "Oceano", issuer: "ABT", network: nil, category: "Stili", topHex: 0x4ADEDE, bottomHex: 0x1B3B8F, layout: .classic, backdrop: .wave),
        CardDesign(id: "style-forest", name: "Foresta", issuer: "ABT", network: nil, category: "Stili", topHex: 0x4CAF7A, bottomHex: 0x123B26, layout: .minimal, backdrop: .marble),
        CardDesign(id: "style-violet", name: "Viola", issuer: "ABT", network: nil, category: "Stili", topHex: 0x9B6BFF, bottomHex: 0x2C1466, layout: .classic, backdrop: .mesh),
        CardDesign(id: "style-neon", name: "Neon", issuer: "ABT", network: nil, category: "Stili", topHex: 0x9CFF4A, bottomHex: 0x1F6B00, layout: .centered, backdrop: .grid),
        CardDesign(id: "style-rose", name: "Rosa", issuer: "ABT", network: nil, category: "Stili", topHex: 0xFFC2D6, bottomHex: 0xD6708F, layout: .minimal, backdrop: .marble),
        CardDesign(id: "style-desert", name: "Deserto", issuer: "ABT", network: nil, category: "Stili", topHex: 0xE8B98A, bottomHex: 0x8A5A2B, layout: .classic, backdrop: .brushed),
        CardDesign(id: "style-midnight", name: "Mezzanotte", issuer: "ABT", network: nil, category: "Stili", topHex: 0x1B2B5E, bottomHex: 0x05070F, layout: .centered)
    ]

    static let `default` = all[0]
}

// MARK: - Anteprima del design

struct CardDesignPreview: View {
    let design: CardDesign
    var selected: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                CardBackdrop(gradient: design.gradient, backdrop: design.backdrop, ink: design.ink, cornerRadius: 12)

                HStack {
                    Text("ABT")
                        .font(.system(size: 8, weight: .heavy, design: .rounded))
                        .foregroundStyle(design.ink)
                    Spacer()
                    if let network = design.network {
                        Text(network.badge)
                            .font(.system(size: 7, weight: .heavy, design: .rounded))
                            .foregroundStyle(design.ink)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(design.ink.opacity(0.16), in: Capsule())
                    }
                }
                .padding(8)

                VStack(alignment: .leading, spacing: 2) {
                    Spacer()
                    Text("••••  ••••  ••••  4291")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundStyle(design.ink)
                    Text("NOME COGNOME")
                        .font(.system(size: 6, weight: .semibold))
                        .foregroundStyle(design.secondaryInk)
                }
                .padding(8)
            }
            .frame(height: 62)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Palette.accentBright : Color.clear, lineWidth: 2)
            )

            Text(design.name)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
            Text(design.issuer)
                .font(.system(size: 9))
                .foregroundStyle(Palette.textTertiary)
                .lineLimit(1)
        }
    }
}

// MARK: - Selezione della carta

struct CardDesignSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var category = "Tutte"

    private var results: [CardDesign] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return CardCatalog.all.filter { design in
            let matchesCategory = category == "Tutte" || design.category == category
            guard matchesCategory else { return false }
            guard !needle.isEmpty else { return true }
            let text = (design.name + " " + design.issuer + " " + (design.network?.name ?? "") + " " + design.category).lowercased()
            return text.contains(needle)
        }
    }

    var body: some View {
        SheetShell(title: "Scegli la carta", subtitle: store.liquidityCardDesign.name) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SearchField(text: $query, placeholder: "Cerca carta o circuito")

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(CardCatalog.categories, id: \.self) { item in
                                Button {
                                    category = item
                                    Haptics.tap()
                                } label: {
                                    Text(item)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(category == item ? .white : Palette.textSecondary)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(category == item ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(Palette.cardAlt), in: Capsule())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        .padding(.horizontal, 2)
                    }

                    if results.isEmpty {
                        Text("Nessuna carta per questa ricerca.")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 14) {
                            ForEach(results) { design in
                                Button {
                                    store.setLiquidityCardDesign(design.id)
                                    Haptics.success()
                                    dismiss()
                                } label: {
                                    CardDesignPreview(design: design, selected: design.id == store.liquidityCardDesignID)
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                    }

                    Text("Il layout (numero, titolare, scadenza) e il colore del testo si adattano automaticamente alla carta scelta.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 26)
            }
        }
    }
}
