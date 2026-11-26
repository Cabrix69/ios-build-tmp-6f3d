import SwiftUI
import UIKit

// MARK: - Token picker

struct TokenPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let tokens: [TokenInfo]
    var onSelect: (TokenInfo) -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(tokens) { token in
                        Button {
                            onSelect(token)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                TokenBadge(token: token, size: 36)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(token.symbol)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(Palette.text)
                                    Text(token.name)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Palette.textTertiary)
                                }
                                Spacer()
                                Text(Fmt.price(token.price))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Palette.textSecondary)
                            }
                            .padding(12)
                            .abtCard(radius: 16)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                }
                .padding(16)
            }
            .abtScreen()
            .navigationTitle("Select token")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(Palette.accentBright)
                }
            }
        }
    }
}

// MARK: - Send

struct SendView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    var initialToken: TokenInfo? = nil

    private enum Step {
        case form, review, success
    }

    @State private var token: TokenInfo = Catalog.info("sol")
    @State private var address = ""
    @State private var amountText = ""
    @State private var fiatMode = false
    @State private var step: Step = .form
    @State private var showPicker = false
    @State private var showScanner = false
    @State private var error: String?

    private var balance: Double {
        store.account.amount(token.id)
    }

    private var amountValue: Double {
        let raw = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
        if fiatMode {
            let usd = raw / max(Fmt.rate, 0.0001)
            return usd / max(token.price, 0.0000001)
        }
        return raw
    }

    private var fiatValue: Double { amountValue * token.price }

    private var canContinue: Bool {
        return amountValue > 0 && amountValue <= balance && address.count >= 8
    }

    var body: some View {
        VStack(spacing: 0) {
            switch step {
            case .form:
                form
            case .review:
                review
            case .success:
                success
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .onAppear {
            if let initialToken = initialToken {
                token = initialToken
            } else if let first = store.nonEmptyTokens.first {
                token = first
            }
        }
        .sheet(isPresented: $showPicker) {
            TokenPickerSheet(tokens: Catalog.tokens) { selected in
                token = selected
                amountText = ""
            }
        }
        .sheet(isPresented: $showScanner) {
            ScannerSheet { scanned in
                address = scanned
            }
        }
    }

    private var form: some View {
        VStack(spacing: 0) {
            SheetShell(title: "Send", subtitle: "Simulated transfer") {
                ScrollView {
                    VStack(spacing: 16) {
                        tokenSelector
                        amountField
                        addressSection
                        if let error = error {
                            Text(error)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Palette.negative)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        Button {
                            error = nil
                            step = .review
                        } label: {
                            Text("Review transfer")
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())
                        .disabled(!canContinue)
                        .opacity(canContinue ? 1 : 0.45)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private var tokenSelector: some View {
        Button {
            showPicker = true
        } label: {
            HStack(spacing: 10) {
                TokenBadge(token: token, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(token.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text("Balance " + Fmt.tokenAmount(balance, decimals: token.decimals))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(14)
            .abtCard(radius: 18)
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var amountField: some View {
        VStack(spacing: 8) {
            Text(fiatMode ? "Amount in \(Fmt.code)" : "Amount in \(token.symbol)")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(fiatMode ? Fmt.symbol : "")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Palette.textSecondary)
                TextField("0", text: $amountText)
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(Palette.text)
                    .keyboardType(.decimalPad)
                    .onChange(of: amountText) { _, newValue in
                        if amountValue > balance && balance > 0 {
                            error = "Amount exceeds available balance"
                        } else {
                            error = nil
                        }
                        _ = newValue
                    }
            }

            HStack(spacing: 10) {
                Button {
                    fiatMode.toggle()
                    amountText = ""
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 10, weight: .bold))
                        Text(fiatMode ? token.symbol : Fmt.code)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Palette.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Palette.cardAlt, in: Capsule())
                }
                .buttonStyle(ABTPressableStyle())

                Text(fiatMode ? "≈ " + Fmt.tokenAmount(amountValue, decimals: token.decimals) + " " + token.symbol : "≈ " + Fmt.fiat(fiatValue))
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textTertiary)

                Spacer()

                Button("Max") {
                    amountText = fiatMode
                        ? String(format: "%.2f", balance * token.price)
                        : String(format: "%.6f", balance)
                }
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(Palette.accentBright)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Palette.accentDim, in: Capsule())
            }
        }
        .padding(16)
        .abtCard(radius: 18)
    }

    private var addressSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recipient")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
            AddressField(text: $address) {
                showScanner = true
            }
        }
    }

    private var review: some View {
        SheetShell(title: "Confirm transfer", subtitle: "Check the details before sending") {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 6) {
                        TokenBadge(token: token, size: 54)
                        Text(Fmt.tokenAmount(amountValue, decimals: token.decimals) + " " + token.symbol)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Text(Fmt.fiat(fiatValue))
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    .padding(.vertical, 10)

                    VStack(spacing: 0) {
                        reviewRow("To", Fmt.shortAddress(address, keep: 6))
                        Divider().overlay(Palette.stroke)
                        reviewRow("Network", token.chain)
                        Divider().overlay(Palette.stroke)
                        reviewRow("Network fee", "0.000005 SOL")
                        Divider().overlay(Palette.stroke)
                        reviewRow("Total", Fmt.fiat(fiatValue))
                    }
                    .padding(.horizontal, 16)
                    .abtCard(radius: 18)

                    Button {
                        performSend()
                    } label: {
                        Text("Confirm and send")
                    }
                    .buttonStyle(ABTPrimaryButtonStyle())

                    Button("Back") {
                        step = .form
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Palette.textSecondary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }

    private func reviewRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.text)
                .lineLimit(1)
        }
        .padding(.vertical, 13)
    }

    private var success: some View {
        VStack(spacing: 0) {
            Spacer()
            SuccessCheck()
            Text("Sent")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 18)
            Text(Fmt.tokenAmount(amountValue, decimals: token.decimals) + " " + token.symbol)
                .font(.system(size: 15))
                .foregroundStyle(Palette.textSecondary)
                .padding(.top, 4)
            Text("to " + Fmt.shortAddress(address, keep: 6))
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(Palette.textTertiary)
                .padding(.top, 2)
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(ABTPrimaryButtonStyle())
            Button("View activity") {
                dismiss()
            }
            .font(.system(size: 13))
            .foregroundStyle(Palette.textTertiary)
            .padding(.top, 10)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .onAppear {
            Haptics.success()
        }
    }

    private func performSend() {
        let sent = store.send(tokenID: token.id, amount: amountValue, to: address)
        if sent {
            step = .success
        } else {
            error = "Transfer failed. Check the amount."
            step = .form
        }
    }
}

// MARK: - Scanner (simulated)

struct ScannerSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onResult: (String) -> Void

    @State private var lineOffset: CGFloat = -90
    @State private var detected = false

    var body: some View {
        SheetShell(title: "Scan QR code", subtitle: "Camera scanner simulation") {
            VStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Palette.bgDeep)
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Palette.stroke, lineWidth: 1)
                    scannerFrame
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Palette.accent.opacity(0), Palette.accent.opacity(0.9), Palette.accent.opacity(0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: 2)
                        .offset(y: lineOffset)
                        .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: lineOffset)
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 46, weight: .ultraLight))
                        .foregroundStyle(Palette.textTertiary)
                }
                .frame(height: 300)
                .onAppear { lineOffset = 110 }

                Text("Point the camera at a wallet QR code. This demo cannot access the camera, use a demo address instead.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)

                Button("Use demo address") {
                    detected = true
                    Haptics.success()
                    onResult(WalletStore.makeAddress())
                    dismiss()
                }
                .buttonStyle(ABTPrimaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
    }

    private var scannerFrame: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                CornerShape(index: index)
                    .stroke(Palette.accentBright, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 210, height: 210)
            }
        }
    }
}

struct CornerShape: Shape {
    let index: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let length: CGFloat = 34
        switch index % 4 {
        case 0:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        case 1:
            path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        case 2:
            path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        default:
            path.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        }
        return path
    }
}

// MARK: - Receive

struct ReceiveView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    var initialToken: TokenInfo? = nil

    @State private var selected: TokenInfo = Catalog.info("sol")
    @State private var copied = false

    private var address: String { store.account.address }

    var body: some View {
        SheetShell(title: "Receive", subtitle: "Share your address to get paid") {
            ScrollView {
                VStack(spacing: 18) {
                    tokenChips

                    QRCodeView(content: "abt:" + address)
                        .frame(width: 240, height: 240)
                        .padding(10)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                    VStack(spacing: 6) {
                        Text("Your Solana address")
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                        Text(address)
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(Palette.text)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 10)
                    }

                    HStack(spacing: 10) {
                        Button {
                            UIPasteboard.general.string = address
                            copied = true
                            Haptics.success()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                Text(copied ? "Copied" : "Copy address")
                            }
                        }
                        .buttonStyle(ABTPrimaryButtonStyle())

                        ShareLink(item: address) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Palette.text)
                                .frame(width: 54, height: 54)
                                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }

                    VStack(spacing: 8) {
                        infoRow("Network", selected.chain)
                        infoRow("Receiving", selected.symbol)
                        infoRow("Minimum", "No minimum")
                    }
                    .padding(16)
                    .abtCard(radius: 18)

                    Text("Simulated address. Sending crypto to it is not possible, and any transfer shown in this app only changes local demo data.")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
        .onAppear {
            if let initialToken = initialToken {
                selected = initialToken
            }
        }
    }

    private var tokenChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Catalog.tokens) { token in
                    Button {
                        selected = token
                    } label: {
                        HStack(spacing: 6) {
                            TokenBadge(token: token, size: 20)
                            Text(token.symbol)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(selected.id == token.id ? Palette.text : Palette.textSecondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(selected.id == token.id ? Palette.cardAlt : Palette.card, in: Capsule())
                        .overlay(Capsule().stroke(selected.id == token.id ? Palette.accent : Palette.stroke, lineWidth: 1))
                    }
                    .buttonStyle(ABTPressableStyle())
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.text)
        }
    }
}
