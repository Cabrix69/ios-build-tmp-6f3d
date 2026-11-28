import SwiftUI
import UIKit
import PhotosUI
import CoreML
import Vision

// MARK: - Riconoscimento visivo delle spese

final class ProVisionClassifier {
    static let shared = ProVisionClassifier()

    private var visionModel: VNCoreMLModel?

    private init() {
        guard let url = Bundle.main.url(forResource: "MobileNetV2", withExtension: "mlmodelc"),
              let model = try? MLModel(contentsOf: url) else { return }
        visionModel = try? VNCoreMLModel(for: model)
    }

    var isAvailable: Bool { visionModel != nil }

    func classify(_ image: UIImage, completion: @escaping ([(String, Double)]) -> Void) {
        guard let visionModel, let cgImage = image.cgImage else {
            DispatchQueue.main.async { completion([]) }
            return
        }
        let request = VNCoreMLRequest(model: visionModel) { request, _ in
            let observations = (request.results as? [VNClassificationObservation]) ?? []
            let labels = observations.prefix(6).map { ($0.identifier, Double($0.confidence)) }
            DispatchQueue.main.async { completion(labels) }
        }
        request.imageCropAndScaleOption = .centerCrop
        DispatchQueue.global(qos: .userInitiated).async {
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([request])
        }
    }

    /// Traduce le classi ImageNet in categorie di spesa comprensibili.
    static func category(for label: String) -> String {
        let value = label.lowercased()
        let rules: [(String, [String])] = [
            ("Ristorazione", ["restaurant", "cafe", "coffee", "pizza", "bar", "bakery", "wine", "beer", "food", "espresso", "trattoria"]),
            ("Spesa", ["grocery", "supermarket", "market", "fruit", "vegetable", "bread", "cheese", "meat"]),
            ("Salute", ["pharmacy", "medicine", "pill", "bandage", "stethoscope", "hospital"]),
            ("Shopping", ["clothes", "shoe", "sneaker", "shirt", "dress", "bag", "watch", "jewel"]),
            ("Trasporti", ["taxi", "car", "bus", "train", "bicycle", "motorcycle", "airliner"]),
            ("Viaggi", ["hotel", "beach", "airport", "suitcase", "luggage"]),
            ("Tecnologia", ["computer", "laptop", "phone", "keyboard", "monitor", "camera", "tablet"]),
            ("Cultura", ["book", "newspaper", "magazine", "library"]),
            ("Casa", ["furniture", "sofa", "chair", "lamp", "bed", "kitchen"]),
            ("Auto", ["fuel", "gas", "tire", "sports car", "pickup"]),
            ("Animali", ["dog", "cat", "pet", "veterinary"])
        ]
        for (category, keys) in rules where keys.contains(where: { value.contains($0) }) {
            return category
        }
        return "Altro"
    }
}

struct ProVisionView: View {
    @EnvironmentObject private var store: AppStore

    @State private var item: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var labels: [(String, Double)] = []
    @State private var working = false
    @State private var amountText = ""
    @State private var message: String?

    private var amount: Double {
        return Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var currentCategory: String {
        guard let first = labels.first else { return "—" }
        return ProVisionClassifier.category(for: first.0)
    }

    var body: some View {
        LabScreen(title: "Riconoscimento visivo", subtitle: "Un modello Core ML incluso nell'app analizza la foto e propone la categoria di spesa, senza rete.") {
            LabBox(title: "Foto", icon: "photo.badge.magnifyingglass") {
                PhotosPicker(selection: $item, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                        Text(image == nil ? "Scegli una foto" : "Cambia foto")
                    }
                    .font(.pro(12, .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Palette.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Palette.accentBright)
                }

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                if working {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Analisi sul dispositivo…")
                            .font(.pro(10))
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                if !ProVisionClassifier.shared.isAvailable {
                    Text("Modello non disponibile in questa build: le altre funzioni Pro restano attive.")
                        .font(.pro(9.5))
                        .foregroundStyle(Palette.negative)
                }
            }

            if !labels.isEmpty {
                LabBox(title: "Risultato", icon: "sparkles") {
                    LabStatRow {
                        LabStat(label: "Categoria", value: currentCategory, tint: Palette.accentBright)
                        LabStat(label: "Confidenza", value: String(format: "%.0f%%", (labels.first?.1 ?? 0) * 100))
                    }
                    ForEach(Array(labels.prefix(4).enumerated()), id: \.offset) { pair in
                        HStack {
                            Text(pair.element.0)
                                .font(.pro(10))
                                .foregroundStyle(Palette.textSecondary)
                                .lineLimit(1)
                            Spacer()
                            Text(String(format: "%.1f%%", pair.element.1 * 100))
                                .font(.proMono(9, .medium))
                                .foregroundStyle(Palette.textTertiary)
                        }
                        .padding(.vertical, 2)
                    }
                    LabField(title: "Importo", text: $amountText, placeholder: "0,00", keyboard: .decimalPad)
                    LabButton(title: "Registra spesa in \(currentCategory)", icon: "plus.circle.fill", enabled: amount > 0) {
                        store.recordPayment(
                            symbol: "AI",
                            image: "",
                            amount: amount,
                            currency: Fmt.code.uppercased(),
                            last4: store.activeCardLast4.isEmpty ? "0000" : store.activeCardLast4,
                            merchant: currentCategory,
                            debitUSD: store.toUSD(amount)
                        )
                        message = "Spesa registrata nella categoria \(currentCategory)."
                        Haptics.success()
                        ProSound.shared.play("pro-success")
                    }
                    if let message {
                        Text(message)
                            .font(.pro(9.5))
                            .foregroundStyle(Palette.positive)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .onChange(of: item) { _, newItem in
            guard let newItem else { return }
            working = true
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let loaded = UIImage(data: data) {
                    image = loaded
                    ProVisionClassifier.shared.classify(loaded) { result in
                        labels = result
                        working = false
                    }
                } else {
                    working = false
                }
            }
        }
    }
}
