import SwiftUI
import UIKit
import PhotosUI

struct CardSettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let card: AssetCard

    @State private var nickname = ""
    @State private var copied = false
    @State private var limitText = ""
    @State private var photoItem: PhotosPickerItem?
    @ObservedObject private var art = LiquidityCardArt.shared

    private let palette: [UInt32] = [0xFF3B30, 0x0A84FF, 0x30D158, 0xFF9F0A, 0xBF5AF2, 0x64D2FF, 0xFFD60A]

    /// La personalizzazione (colori e foto) è riservata alla carta multivaluta.
    private var canPersonalize: Bool { card.id == LiquidityCard.id }

    private var limit: Double { store.cardLimit(card.id) }
    private var isFrozen: Bool { store.isCardFrozen(card.id) }
    private var isDefault: Bool { store.defaultCardID == card.id.uuidString }
    private var spentToday: Double { store.paidToday(for: card.id) }

    var body: some View {
        SheetShell(title: "Gestisci carta", subtitle: card.symbol + " · " + card.maskedNumber) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Soprannome")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 8) {
                            TextField("", text: $nickname, prompt: Text("es. Spese quotidiane").foregroundStyle(Palette.textTertiary))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 11)
                                .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                            Button("Salva") {
                                store.setCardNickname(card.id, nickname)
                                Haptics.success()
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                    }
                    .padding(14)
                    .abtCard()

                    if canPersonalize {
                        colorSection
                        imageSection
                    }

                    VStack(spacing: 0) {
                        Toggle(isOn: Binding(
                            get: { isFrozen },
                            set: { _ in
                                store.toggleCardFreeze(card.id)
                                Haptics.tap()
                            }
                        )) {
                            Label(isFrozen ? "Carta bloccata" : "Blocca carta", systemImage: isFrozen ? "lock.fill" : "lock.open")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                        }
                        .tint(Palette.negative)
                        .padding(.vertical, 10)

                        divider

                        Toggle(isOn: Binding(
                            get: { isDefault },
                            set: { value in
                                store.setDefaultCard(value ? card.id : nil)
                                Haptics.tap()
                            }
                        )) {
                            Label("Carta predefinita per i pagamenti", systemImage: "star")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                        }
                        .tint(Palette.accent)
                        .padding(.vertical, 10)
                    }
                    .padding(.horizontal, 14)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Limite giornaliero")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.textSecondary)
                            Spacer()
                            Text(limit > 0 ? Fmt.currency(limit, code: Fmt.code, decimals: 2) : "Nessun limite")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.text)
                        }
                        HStack(spacing: 8) {
                            ForEach([0, 50, 100, 250, 500], id: \.self) { value in
                                Button {
                                    store.setCardLimit(card.id, Double(value))
                                    Haptics.tap()
                                } label: {
                                    Text(value == 0 ? "Off" : "\(value)")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(limit == Double(value) ? Palette.bg : Palette.text)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(limit == Double(value) ? Palette.accentBright : Palette.cardAlt, in: Capsule())
                                }
                                .buttonStyle(ABTPressableStyle())
                            }
                        }
                        HStack(spacing: 8) {
                            TextField("", text: $limitText, prompt: Text("Importo personalizzato").foregroundStyle(Palette.textTertiary))
                                .keyboardType(.decimalPad)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 9)
                                .background(Palette.bg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                            Button("Imposta") {
                                let raw = limitText.replacingOccurrences(of: ",", with: ".")
                                let value = min(max(Double(raw) ?? 0, 0), 100000)
                                store.setCardLimit(card.id, value)
                                limitText = value > 0 ? String(format: "%.2f", value) : ""
                                Haptics.success()
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                        Text("Speso oggi: " + Fmt.currency(spentToday, code: Fmt.code, decimals: 2))
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    .padding(14)
                    .abtCard()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dati carta")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.textSecondary)
                        Text(card.number)
                            .font(.system(size: 16, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .textSelection(.enabled)
                        Text("Titolare: " + card.username)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textSecondary)
                        Button {
                            UIPasteboard.general.string = card.number
                            copied = true
                            Haptics.success()
                        } label: {
                            Label(copied ? "Copiato" : "Copia numero", systemImage: copied ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Palette.accentBright)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .abtCard()

                    Button("Fine") { dismiss() }
                        .buttonStyle(ABTPrimaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
        .onAppear {
            nickname = store.nickname(for: card.id)
            limitText = limit > 0 ? String(format: "%.2f", limit) : ""
        }
    }

    private var divider: some View {
        Rectangle().fill(Palette.stroke).frame(height: 1)
    }

    // MARK: Personalizzazione carta multivaluta

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Colore carta")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            HStack(spacing: 10) {
                Button {
                    store.setCardColor(card.id, nil)
                    Haptics.tap()
                } label: {
                    Circle()
                        .fill(Palette.cardAlt)
                        .frame(width: 26, height: 26)
                        .overlay(
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.textSecondary)
                        )
                        .overlay(
                            Circle().stroke(Palette.text, lineWidth: store.cardColor(card.id) == nil ? 2 : 1)
                        )
                }
                .buttonStyle(ABTPressableStyle())

                ForEach(palette, id: \.self) { hex in
                    Button {
                        store.setCardColor(card.id, hex)
                        Haptics.tap()
                    } label: {
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle().stroke(Color.white.opacity(store.cardColor(card.id) == hex ? 0.9 : 0.2), lineWidth: store.cardColor(card.id) == hex ? 2 : 1)
                            )
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .abtCard()
    }

    private var imageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Foto della carta")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
            Text(art.hasImage
                 ? "La tua foto è il fondo della carta multivaluta. Il colore resta sopra come velatura."
                 : "Scegli un'immagine dalla galleria: diventa il fondo della carta multivaluta.")
                .font(.system(size: 10))
                .foregroundStyle(Palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if let picture = art.image {
                Image(uiImage: picture)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 92)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Palette.stroke, lineWidth: 1)
                    )
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(art.hasImage ? "Cambia foto" : "Scegli dalla galleria", systemImage: "photo.on.rectangle.angled")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Palette.cardAlt, in: Capsule())
                }

                if art.hasImage {
                    Button {
                        art.save(nil)
                        Haptics.tap()
                    } label: {
                        Label("Rimuovi", systemImage: "trash")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.negative)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Palette.cardAlt, in: Capsule())
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .abtCard()
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    art.save(image)
                    Haptics.success()
                }
            }
        }
    }
}
