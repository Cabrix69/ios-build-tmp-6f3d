import SwiftUI
import UIKit

/// Immagine personalizzata della carta multivaluta, salvata sul dispositivo.
@MainActor
final class LiquidityCardArt: ObservableObject {
    static let shared = LiquidityCardArt()

    @Published private(set) var image: UIImage?

    private var fileURL: URL {
        return FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("abt-liquidity-card.jpg")
    }

    init() {
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        image = UIImage(data: data)
    }

    func save(_ newImage: UIImage?) {
        guard let newImage, let data = newImage.jpegData(compressionQuality: 0.9) else {
            try? FileManager.default.removeItem(at: fileURL)
            image = nil
            return
        }
        try? data.write(to: fileURL, options: .atomic)
        image = newImage
    }

    var hasImage: Bool {
        return image != nil
    }
}
