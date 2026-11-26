import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: WalletStore
    @Environment(\.dismiss) private var dismiss

    @State private var pinPrompt = false
    @State private var pinInput = ""
    @State private var pinError: String?
    @State private var showPhrase = false
    @State private var showChangePin = false
    @State private var showReset = false
    @State private var copied = false

    var body: some View {
        SheetShell(title: "Settings", subtitle: "ABT Wallet v1.0") {
            ScrollView {
                VStack(spacing: 14) {
                    walletCard
                    securityCard
                    preferencesCard
                    accountsCard
                    aboutCard
                    resetButton
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showPhrase) {
            PhraseRevealSheet(words: store.settings.recoveryPhrase)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showChangePin) {
            ChangePinSheet { newPin in
                store.settings.pin = newPin
                store.settings = store.settings
            }
            .presentationDetents([.height(380)])
            .presentationDragIndicator(.visible)
        }
        .alert("Enter your PIN", isPresented: $pinPrompt) {
            TextField("6-digit PIN", text: $pinInput)
                .keyboardType(.numberPad)
            Button("Show phrase") {
                if pinInput == store.settings.pin || store.settings.pin.isEmpty {
                    pinInput = ""
                    pinError = nil
                    showPhrase = true
                } else {
                    pinError = "Wrong PIN."
                    pinInput = ""
                }
            }
            Button("Cancel", role: .cancel) {
                pinInput = ""
            }
        } message: {
            Text(pinError ?? "Your recovery phrase unlocks this simulated wallet.")
        }
        .alert("Reset wallet?", isPresented: $showReset) {
            Button("Reset", role: .destructive) {
                store.resetWallet()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All accounts, balances and history stored on this device will be deleted.")
        }
    }

    private var walletCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                GradientCircle(hue: store.account.hue, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.account.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text("Created " + Fmt.dateGroup(store.settings.walletCreatedAt))
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
            }

            Button {
                UIPasteboard.general.string = store.account.address
                copied = true
                Haptics.tap()
            } label: {
                HStack(spacing: 8) {
                    Text(Fmt.shortAddress(store.account.address, keep: 8))
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(Palette.textSecondary)
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.accentBright)
                    Spacer()
                }
                .padding(12)
                .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(ABTPressableStyle())
        }
        .padding(16)
        .abtCard()
    }

    private var securityCard: some View {
        SettingsCard(title: "Security") {
            SettingsRow(icon: "lock.fill", title: "Change PIN") {
                showChangePin = true
            }
            divider
            SettingsRow(
                icon: "faceid",
                title: "Face ID",
                trailing: store.settings.biometricsEnabled ? "On" : "Off"
            ) {
                store.settings.biometricsEnabled.toggle()
                Haptics.tap()
            }
            divider
            SettingsRow(icon: "eye.slash.fill", title: "Hide balances", trailing: store.settings.hideBalances ? "On" : "Off") {
                store.toggleHidden()
            }
            divider
            SettingsRow(icon: "key.fill", title: "Recovery phrase") {
                pinInput = ""
                pinError = nil
                pinPrompt = true
            }
        }
    }

    private var preferencesCard: some View {
        SettingsCard(title: "Preferences") {
            Menu {
                ForEach(["USD", "EUR", "GBP"], id: \.self) { code in
                    Button(code) { store.setCurrency(code) }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "dollarsign.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Palette.accentBright)
                        .frame(width: 26)
                    Text("Currency")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.text)
                    Spacer()
                    Text(store.settings.currencyCode)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                .padding(.vertical, 12)
            }
            divider
            HStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 26)
                Text("Appearance")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Palette.text)
                Spacer()
                Text("Dark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .padding(.vertical, 12)
        }
    }

    private var accountsCard: some View {
        SettingsCard(title: "Accounts") {
            ForEach(store.accounts) { account in
                HStack(spacing: 12) {
                    GradientCircle(hue: account.hue, size: 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(account.name)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Text(Fmt.fiat(account.totalValue))
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Spacer()
                    Menu {
                        Button("Rename") {
                            rename(account)
                        }
                        if store.accounts.count > 1 {
                            Button("Delete", role: .destructive) {
                                store.deleteAccount(account.id)
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(width: 30, height: 30)
                    }
                }
                .padding(.vertical, 10)
            }
            divider
            SettingsRow(icon: "plus.circle.fill", title: "Add account") {
                store.addAccount(name: "Account \(store.accounts.count + 1)")
            }
        }
    }

    private var aboutCard: some View {
        SettingsCard(title: "About") {
            HStack(spacing: 12) {
                ABTLogoMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("ABT Wallet")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                    Text("Version 1.0 (1) · Simulator build")
                        .font(.system(size: 11))
                        .foregroundStyle(Palette.textTertiary)
                }
                Spacer()
            }
            .padding(.vertical, 10)
            Text("This app is a simulation. Balances, prices, charts, addresses and recovery phrases are generated locally on this device. It does not connect to any blockchain, cannot hold or move real funds, and nothing shown here has monetary value.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .padding(.top, 4)
                .padding(.bottom, 6)
        }
    }

    private var resetButton: some View {
        Button {
            showReset = true
        } label: {
            Text("Reset wallet")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Palette.negative)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Palette.negative.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var divider: some View {
        Rectangle()
            .fill(Palette.stroke)
            .frame(height: 1)
    }

    private func rename(_ account: WalletAccount) {
        let alert = UIAlertController(title: "Rename account", message: nil, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = account.name
            field.autocapitalizationType = .words
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { _ in
            let name = alert.textFields?.first?.text ?? account.name
            if !name.isEmpty {
                store.renameAccount(account.id, to: name)
            }
        })
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.keyWindow?.rootViewController {
            root.present(alert, animated: true)
        }
    }
}

// MARK: - Building blocks

struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(Palette.textTertiary)
                .padding(.bottom, 10)
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .abtCard()
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    var trailing: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.accentBright)
                    .frame(width: 26)
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Palette.text)
                Spacer()
                if let trailing = trailing {
                    Text(trailing)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.textTertiary)
            }
            .padding(.vertical, 12)
        }
        .buttonStyle(ABTPressableStyle())
    }
}

// MARK: - Recovery phrase sheet

struct PhraseRevealSheet: View {
    @Environment(\.dismiss) private var dismiss
    let words: [String]

    var body: some View {
        SheetShell(title: "Recovery phrase", subtitle: "Keep it private") {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.shield.fill")
                            .foregroundStyle(Palette.accentBright)
                        Text("Anyone with these words can open this wallet.")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.textSecondary)
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                        ForEach(words.indices, id: \.self) { index in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(index + 1)")
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(Palette.textTertiary)
                                Text(words[index])
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Palette.text)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    Button {
                        UIPasteboard.general.string = words.joined(separator: " ")
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "doc.on.doc")
                            Text("Copy phrase")
                        }
                    }
                    .buttonStyle(ABTSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }
}

// MARK: - Change PIN sheet

struct ChangePinSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onSave: (String) -> Void

    @State private var first = ""
    @State private var second = ""
    @State private var error: String?

    var body: some View {
        SheetShell(title: "Change PIN", subtitle: "Enter a new 6-digit code") {
            VStack(alignment: .leading, spacing: 12) {
                SecureField("New PIN", text: $first)
                    .keyboardType(.numberPad)
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .padding(14)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                SecureField("Confirm PIN", text: $second)
                    .keyboardType(.numberPad)
                    .font(.system(size: 18, weight: .semibold, design: .monospaced))
                    .padding(14)
                    .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if let error = error {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.negative)
                }
                Button("Save PIN") {
                    guard first.count == 6, first == second else {
                        error = "PINs must match and be 6 digits."
                        return
                    }
                    onSave(first)
                    Haptics.success()
                    dismiss()
                }
                .buttonStyle(ABTPrimaryButtonStyle())
                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }
}
