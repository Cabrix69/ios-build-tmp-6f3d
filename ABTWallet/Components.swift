import SwiftUI
import UIKit
import CoreImage

// MARK: - Token visuals

struct TokenBadge: View {
    let token: TokenInfo
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [token.color, token.color.opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Text(token.glyph)
                .font(.system(size: size * 0.44, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.white)
        }
        .frame(width: size, height: size)
    }
}

struct Sparkline: View {
    let values: [Double]
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            Sparkline.makePath(values: values, size: geometry.size)
                .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
        }
        .frame(height: 26)
    }

    static func makePath(values: [Double], size: CGSize) -> Path {
        var path = Path()
        guard values.count > 1, size.width > 0, size.height > 0 else { return path }
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? 1
        let span = max(maximum - minimum, 0.0000001)
        for index in values.indices {
            let x = size.width * CGFloat(index) / CGFloat(values.count - 1)
            let normalized = (values[index] - minimum) / span
            let y = size.height - (CGFloat(normalized) * size.height)
            if index == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
        }
        return path
    }
}

// MARK: - Chart

struct PriceChart: View {
    let values: [Double]
    let accent: Color
    var scrubLabel: ((Double) -> String)? = nil

    @State private var selectedIndex: Int? = nil

    private var minimum: Double { values.min() ?? 0 }
    private var maximum: Double { values.max() ?? 1 }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                gridLines(size: geometry.size)
                areaPath(size: geometry.size)
                    .fill(
                        LinearGradient(
                            colors: [accent.opacity(0.32), accent.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                linePath(size: geometry.size)
                    .stroke(accent, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                if let index = selectedIndex, values.indices.contains(index) {
                    marker(index: index, size: geometry.size)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let width = max(geometry.size.width, 1)
                        let ratio = min(max(value.location.x / width, 0), 1)
                        let index = Int(ratio * CGFloat(values.count - 1))
                        selectedIndex = index
                    }
                    .onEnded { _ in
                        selectedIndex = nil
                    }
            )
        }
    }

    private func gridLines(size: CGSize) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { index in
                Rectangle()
                    .fill(Palette.stroke.opacity(index == 3 ? 0 : 0.55))
                    .frame(height: 1)
                if index < 3 { Spacer(minLength: 0) }
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func point(at index: Int, size: CGSize) -> CGPoint {
        guard values.count > 1 else { return CGPoint(x: 0, y: size.height / 2) }
        let span = max(maximum - minimum, 0.0000001)
        let x = size.width * CGFloat(index) / CGFloat(values.count - 1)
        let normalized = (values[index] - minimum) / span
        let y = size.height - CGFloat(normalized) * size.height
        return CGPoint(x: x, y: min(max(y, 1), size.height - 1))
    }

    private func linePath(size: CGSize) -> Path {
        var path = Path()
        guard values.count > 1 else { return path }
        for index in values.indices {
            let p = point(at: index, size: size)
            if index == 0 {
                path.move(to: p)
            } else {
                path.addLine(to: p)
            }
        }
        return path
    }

    private func areaPath(size: CGSize) -> Path {
        var path = linePath(size: size)
        guard values.count > 1 else { return path }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.addLine(to: CGPoint(x: 0, y: size.height))
        path.closeSubpath()
        return path
    }

    private func marker(index: Int, size: CGSize) -> some View {
        let p = point(at: index, size: size)
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Palette.textSecondary.opacity(0.35))
                .frame(width: 1, height: size.height)
                .offset(x: p.x)
            Circle()
                .fill(accent)
                .frame(width: 10, height: 10)
                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 2))
                .offset(x: p.x - 5, y: p.y - 5)
            if let label = scrubLabel {
                Text(label(values[index]))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Palette.cardAlt, in: Capsule())
                    .offset(x: min(max(p.x - 40, 0), max(size.width - 80, 0)), y: 4)
            }
        }
    }
}

// MARK: - QR code

enum QRMaker {
    static func image(from string: String, scale: CGFloat = 12) -> UIImage? {
        let data = Data(string.utf8)
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

struct QRCodeView: View {
    let content: String

    var body: some View {
        ZStack {
            if let image = QRMaker.image(from: content) {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(14)
            } else {
                Image(systemName: "qrcode")
                    .resizable()
                    .scaledToFit()
                    .padding(28)
                    .foregroundStyle(Palette.bg)
            }
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Palette.accentBright)
                .frame(width: 46, height: 46)
                .overlay(
                    Text("A")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                )
        }
        .background(Color.white, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

// MARK: - Segmented pill tabs

struct PillTabs: View {
    let titles: [String]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(titles.indices, id: \.self) { index in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { selection = index }
                } label: {
                    Text(titles[index])
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(index == selection ? Palette.text : Palette.textSecondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Group {
                                if index == selection {
                                    Capsule().fill(Palette.cardAlt)
                                } else {
                                    Capsule().fill(Color.clear)
                                }
                            }
                        )
                        .overlay(
                            Capsule().stroke(index == selection ? Palette.stroke : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
    }
}

// MARK: - Sheet shell

struct SheetShell<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.text)
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Palette.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(Palette.cardAlt, in: Circle())
                }
                .buttonStyle(ABTPressableStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            content()
        }
        .background(Palette.bg.ignoresSafeArea())
    }
}

// MARK: - PIN

struct PinDots: View {
    let filled: Int
    var total: Int = 6

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < filled ? Palette.accent : Color.clear)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(index < filled ? Palette.accent : Palette.stroke, lineWidth: 1.5))
            }
        }
    }
}

struct PinKeypad: View {
    var onDigit: (Int) -> Void
    var onDelete: () -> Void

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "⌫"]
    ]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 14) {
                    ForEach(rows[rowIndex].indices, id: \.self) { columnIndex in
                        key(label: rows[rowIndex][columnIndex])
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func key(label: String) -> some View {
        if label.isEmpty {
            Color.clear.frame(width: 84, height: 60)
        } else if label == "⌫" {
            Button(action: onDelete) {
                Image(systemName: "delete.left")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                    .frame(width: 84, height: 60)
            }
            .buttonStyle(ABTPressableStyle())
        } else {
            Button {
                onDigit(Int(label) ?? 0)
            } label: {
                Text(label)
                    .font(.system(size: 26, weight: .medium, design: .rounded))
                    .foregroundStyle(Palette.text)
                    .frame(width: 84, height: 60)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(ABTPressableStyle())
        }
    }
}

// MARK: - Address field

struct AddressField: View {
    @Binding var text: String
    var onScan: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            TextField("", text: $text, prompt: Text("Wallet address or domain").foregroundStyle(Palette.textTertiary))
                .font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundStyle(Palette.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(1)
                .truncationMode(.middle)

            Button {
                if let clip = UIPasteboard.general.string, !clip.isEmpty {
                    text = clip.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())

            Button(action: onScan) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Palette.stroke, lineWidth: 1)
        )
    }
}

// MARK: - Haptics

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

// MARK: - Success overlay

struct SuccessCheck: View {
    @State private var scale: CGFloat = 0.6

    var body: some View {
        ZStack {
            Circle()
                .fill(Palette.positive.opacity(0.16))
                .frame(width: 120, height: 120)
            Circle()
                .fill(Palette.positive)
                .frame(width: 84, height: 84)
            Image(systemName: "checkmark")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(Palette.bg)
        }
        .scaleEffect(scale)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { scale = 1 }
        }
    }
}
