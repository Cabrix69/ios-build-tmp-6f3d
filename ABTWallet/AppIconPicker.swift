import SwiftUI
import PhotosUI
import UIKit

// MARK: - Icone alternative

/// Icone incluse nel bundle (asset catalog). `id` è il nome dell'asset: stringa vuota = icona predefinita.
struct AppIconOption: Identifiable, Hashable {
    let id: String
    let label: String
    let hex: UInt32

    static let all: [AppIconOption] = [
        AppIconOption(id: "", label: "Blu", hex: 0x2E6BFF),
        AppIconOption(id: "AppIconOro", label: "Oro", hex: 0xF0B32B),
        AppIconOption(id: "AppIconArancione", label: "Arancio", hex: 0xF97B18),
        AppIconOption(id: "AppIconVerde", label: "Verde", hex: 0x22C55E),
        AppIconOption(id: "AppIconTeal", label: "Teal", hex: 0x14B8A6),
        AppIconOption(id: "AppIconViola", label: "Viola", hex: 0xA855F7),
        AppIconOption(id: "AppIconRosso", label: "Rosso", hex: 0xEF4444),
        AppIconOption(id: "AppIconGrafite", label: "Grafite", hex: 0x8E939B)
    ]
}

// MARK: - Card impostazioni

struct AppIconCard: View {
    @State private var current: String? = UIApplication.shared.alternateIconName
    @State private var photoItem: PhotosPickerItem?
    @State private var message: String?

    var body: some View {
        SettingsCard(title: "Icona app") {
            VStack(alignment: .leading, spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(AppIconOption.all) { option in
                            swatch(option)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Text("Tocca un colore per cambiare l'icona sulla schermata Home. iOS può chiedere conferma con un avviso.")
                    .font(.system(size: 10))
                    .foregroundStyle(Palette.textTertiary)

                Rectangle()
                    .fill(Palette.stroke)
                    .frame(height: 1)
                    .padding(.vertical, 2)

                PhotosPicker(selection: $photoItem, matching: .images) {
                    HStack(spacing: 12) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 15))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Icona dalla foto")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Palette.text)
                            Text("Scegli un'immagine dalle foto")
                                .font(.system(size: 10))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }

                if let message = message {
                    Text(message)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 10)
        }
        .onChange(of: photoItem) { _, item in
            guard let item = item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    let icon = IconExport.square(image)
                    IconExport.saveToPhotos(icon)
                    message = "Icona 1024×1024 salvata in Foto. iOS non permette a un'app di impostare una foto come icona: per averla sulla Home apri Comandi rapidi → nuovo comando → Aggiungi alla schermata Home → scegli l'immagine salvata."
                } else {
                    message = "Non riesco a leggere questa immagine. Prova con un'altra foto."
                }
                photoItem = nil
            }
        }
    }

    private func swatch(_ option: AppIconOption) -> some View {
        let selected = current == (option.id.isEmpty ? nil : option.id)
        return Button {
            setIcon(option.id.isEmpty ? nil : option.id)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: option.hex).lightened(0.18), Color(hex: option.hex).darkened(0.28)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    Text("ABT")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                }
                .frame(width: 54, height: 54)
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(selected ? Palette.accentBright : Palette.stroke, lineWidth: selected ? 2 : 1)
                )
                Text(option.label)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(selected ? Palette.text : Palette.textTertiary)
            }
        }
        .buttonStyle(ABTPressableStyle())
    }

    private func setIcon(_ name: String?) {
        guard UIApplication.shared.alternateIconName != name else {
            Haptics.tap()
            return
        }
        Haptics.tap()
        UIApplication.shared.setAlternateIconName(name) { error in
            DispatchQueue.main.async {
                if error == nil {
                    current = name
                    message = nil
                } else {
                    message = "iOS non ha applicato l'icona: \(error?.localizedDescription ?? "errore sconosciuto")."
                }
            }
        }
    }
}

// MARK: - Icona personalizzata

enum IconExport {
    /// Ritaglia al centro in un quadrato e scala a 1024 px (formato richiesto dalle icone).
    static func square(_ image: UIImage, side: CGFloat = 1024) -> UIImage {
        let scale = max(side / image.size.width, side / image.size.height)
        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { context in
            UIColor.black.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            image.draw(in: CGRect(x: (side - drawn.width) / 2, y: (side - drawn.height) / 2, width: drawn.width, height: drawn.height))
        }
    }

    static func saveToPhotos(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
    }
}
