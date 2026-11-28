import SwiftUI
import UIKit

// MARK: - Coin badge

struct CoinBadge: View {
    let symbol: String
    let imageURL: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(Palette.cardAlt)
            if let logo = CoinBadge.bundledLogo(symbol) {
                // Logo incluso nell'app: compare subito, anche senza rete.
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .padding(size * 0.12)
            } else if let url = URL(string: imageURL), !imageURL.isEmpty {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .scaledToFit()
                            .padding(size * 0.12)
                    } else {
                        fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
    }

    static func bundledLogo(_ symbol: String) -> UIImage? {
        let clean = symbol.lowercased().filter { $0.isLetter || $0.isNumber }
        guard !clean.isEmpty else { return nil }
        return UIImage(named: "coin_" + clean)
    }

    private var fallback: some View {
        Text(symbol.prefix(2).uppercased())
            .font(.system(size: size * 0.34, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.textSecondary)
    }
}

// MARK: - Sparkline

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
                            colors: [accent.opacity(0.30), accent.opacity(0.02)],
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
                        selectedIndex = Int(ratio * CGFloat(max(values.count - 1, 1)))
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
                    .fill(Palette.stroke.opacity(index == 3 ? 0.2 : 0.5))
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
            if index == 0 { path.move(to: p) } else { path.addLine(to: p) }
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
                .fill(Palette.textSecondary.opacity(0.3))
                .frame(width: 1, height: size.height)
                .offset(x: p.x)
            Circle()
                .fill(accent)
                .frame(width: 10, height: 10)
                .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 2))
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

// MARK: - Search field

struct SearchField: View {
    @Binding var text: String
    var placeholder: String = "Cerca una crypto"

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.textSecondary)
            TextField("", text: $text, prompt: Text(L10n.t(placeholder)).foregroundStyle(Palette.textSecondary))
                .font(.system(size: 14))
                .foregroundStyle(Palette.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Palette.textTertiary)
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .abtGlass(Capsule(), interactive: true)
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Palette.accentBright)
                .frame(width: 68, height: 68)
                .background(Palette.accentDim.opacity(0.55), in: Circle())
            Text(L10n.t(title))
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Palette.text)
            Text(L10n.t(message))
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            if let actionTitle = actionTitle, let action = action {
                Button(actionTitle, action: action)
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .frame(maxWidth: 240)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 18)
    }
}

// MARK: - Metric cell

struct MetricCell: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.text)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .abtCard(radius: 16)
    }
}
