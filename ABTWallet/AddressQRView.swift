import SwiftUI
import UIKit
import CoreImage

// MARK: - QR

enum QRCode {
    static func image(for text: String) -> UIImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(text.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 14, y: 14))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

struct QRCodeView: View {
    let text: String
    var size: CGFloat = 200

    var body: some View {
        Group {
            if let image = QRCode.image(for: text) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
            } else {
                Image(systemName: "qrcode")
                    .font(.system(size: 60, weight: .light))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .frame(width: size, height: size)
        .padding(14)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Sheet indirizzo

struct AddressQRView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let watch: WatchAddress

    private var explorerURL: URL? {
        return URL(string: watch.chain.explorer + watch.address)
    }

    var body: some View {
        SheetShell(
            title: watch.label.isEmpty ? watch.chain.label : watch.label,
            subtitle: "Indirizzo pubblico · sola lettura"
        ) {
            ScrollView {
                VStack(spacing: 16) {
                    QRCodeView(text: watch.address)
                        .padding(.top, 8)

                    VStack(spacing: 4) {
                        Text(watch.chain.label.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(Palette.textTertiary)
                        Text(watch.address)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .multilineTextAlignment(.center)
                            .textSelection(.enabled)
                    }
                    .padding(.horizontal, 20)

                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = watch.address
                            Haptics.tap()
                        } label: {
                            Label("Copia", systemImage: "doc.on.doc")
                        }
                        .buttonStyle(ABTSecondaryButtonStyle())

                        ShareLink(item: watch.address) {
                            Label("Condividi", systemImage: "square.and.arrow.up")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Palette.stroke, lineWidth: 1)
                                )
                        }
                    }

                    if let url = explorerURL {
                        Link(destination: url) {
                            HStack(spacing: 6) {
                                Image(systemName: "safari")
                                Text("Apri su explorer")
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                        }
                    }

                    Text("Il QR contiene solo l'indirizzo pubblico: nessuna chiave privata, nessun pagamento viene inviato dall'app.")
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 26)
            }
        }
    }
}
