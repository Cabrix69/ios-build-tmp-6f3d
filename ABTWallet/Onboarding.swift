import SwiftUI
import LocalAuthentication

// MARK: - Word list (simulated recovery phrase)

enum Phrase {
    static let words: [String] = [
        "anchor", "apple", "april", "arrow", "artist", "atlas", "autumn", "bamboo", "banjo", "beacon",
        "berry", "bison", "blanket", "blossom", "bottle", "bracket", "breeze", "bronze", "butter", "cabin",
        "cactus", "camera", "candle", "canyon", "carpet", "castle", "cattle", "cello", "cherry", "chimney",
        "cinnamon", "circle", "clover", "cobalt", "coconut", "comet", "compass", "copper", "coral", "cosmic",
        "cotton", "crane", "crater", "cricket", "crystal", "daisy", "dolphin", "dragon", "drift", "eagle",
        "ember", "emerald", "engine", "falcon", "feather", "fern", "fiber", "field", "flame", "flint",
        "forest", "fossil", "fountain", "galaxy", "garden", "glacier", "glider", "granite", "grape", "harbor",
        "hazel", "helmet", "hollow", "honey", "horizon", "indigo", "island", "ivory", "jacket", "jaguar",
        "jungle", "kettle", "kitten", "ladder", "lagoon", "lantern", "lava", "lemon", "lilac", "linen",
        "lotus", "lunar", "magnet", "mango", "maple", "marble", "meadow", "meteor", "mirror", "monsoon",
        "mosaic", "mountain", "nectar", "needle", "nickel", "north", "oasis", "obsidian", "ocean", "olive",
        "onyx", "opal", "orbit", "orchid", "otter", "panda", "paper", "pebble", "pepper", "pine",
        "planet", "plasma", "plum", "polar", "pollen", "prism", "puzzle", "quartz", "quiver", "rabbit",
        "radar", "raven", "ribbon", "river", "rocket", "rosemary", "ruby", "saddle", "saffron", "salmon",
        "sand", "sapphire", "saturn", "shadow", "silver", "snow", "solstice", "sparrow", "spruce", "stellar",
        "stone", "storm", "summit", "sunset", "swallow", "sycamore", "temple", "thunder", "tiger", "timber",
        "titan", "topaz", "torch", "trail", "tulip", "tundra", "turtle", "umber", "valley", "velvet",
        "vessel", "violet", "voyage", "walnut", "willow", "winter", "wolf", "yarrow", "zephyr", "zinc"
    ]

    static func generate(count: Int = 12) -> [String] {
        var result: [String] = []
        var used = Set<String>()
        while result.count < count {
            guard let word = words.randomElement() else { break }
            if !used.contains(word) {
                used.insert(word)
                result.append(word)
            }
        }
        return result
    }
}

// MARK: - Onboarding

struct OnboardingView: View {
    @EnvironmentObject private var store: WalletStore

    private enum Step {
        case welcome, phrase, verify, importPhrase, pin, biometrics
    }

    @State private var step: Step = .welcome
    @State private var phrase: [String] = []
    @State private var pin = ""
    @State private var savedPhrase = false

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .abtScreen()
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var content: some View {
        switch step {
        case .welcome:
            WelcomeStep(
                onCreate: {
                    phrase = Phrase.generate()
                    withAnimation(.easeInOut) { step = .phrase }
                },
                onImport: {
                    phrase = []
                    withAnimation(.easeInOut) { step = .importPhrase }
                }
            )
        case .phrase:
            PhraseStep(phrase: phrase, savedPastCheck: $savedPhrase) {
                withAnimation(.easeInOut) { step = .verify }
            }
        case .verify:
            VerifyStep(phrase: phrase) {
                withAnimation(.easeInOut) { step = .pin }
            } onBack: {
                withAnimation(.easeInOut) { step = .phrase }
            }
        case .importPhrase:
            ImportStep { words in
                phrase = words
                withAnimation(.easeInOut) { step = .pin }
            } onBack: {
                withAnimation(.easeInOut) { step = .welcome }
            }
        case .pin:
            PinSetupStep { value in
                pin = value
                withAnimation(.easeInOut) { step = .biometrics }
            }
        case .biometrics:
            BiometricsStep { enabled in
                store.createWallet(phrase: phrase, pin: pin, biometrics: enabled)
            }
        }
    }
}

private struct OnboardingHighlight: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
}

private struct WelcomeStep: View {
    var onCreate: () -> Void
    var onImport: () -> Void

    private let highlights: [OnboardingHighlight] = [
        OnboardingHighlight(icon: "bolt.fill", text: "Instant simulated transfers"),
        OnboardingHighlight(icon: "chart.line.uptrend.xyaxis", text: "Live-looking charts for every token"),
        OnboardingHighlight(icon: "square.grid.2x2.fill", text: "Multiple accounts and portfolios"),
        OnboardingHighlight(icon: "lock.shield.fill", text: "PIN and Face ID protection")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 24)
            largeMark
            Spacer(minLength: 20)
            Text("Your whole\nwallet in one place.")
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(Palette.text)
                .lineSpacing(-2)
            Text("Track tokens, send, receive and swap on a fully simulated ABT portfolio.")
                .font(.system(size: 15))
                .foregroundStyle(Palette.textSecondary)
                .padding(.top, 14)
            Spacer(minLength: 24)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(highlights) { item in
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.accentBright)
                            .frame(width: 30, height: 30)
                            .background(Palette.accentDim, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        Text(item.text)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Palette.text)
                        Spacer()
                    }
                }
            }
            Spacer(minLength: 24)
            VStack(spacing: 10) {
                Button("Create new wallet", action: onCreate)
                    .buttonStyle(ABTPrimaryButtonStyle())
                Button("I already have a phrase", action: onImport)
                    .buttonStyle(ABTSecondaryButtonStyle())
            }
            Text("ABT Wallet is a simulator. No real crypto is stored, moved or generated.")
                .font(.system(size: 11))
                .foregroundStyle(Palette.textTertiary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private var largeMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Palette.accentGradient)
                .frame(width: 88, height: 88)
                .shadow(color: Palette.accent.opacity(0.45), radius: 30, y: 12)
            Text("A")
                .font(.system(size: 46, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
        }
    }
}

private struct PhraseStep: View {
    let phrase: [String]
    let savedPastCheck: Binding<Bool>
    var onContinue: () -> Void

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingHeader(step: "Step 1 of 3", title: "Your recovery phrase", subtitle: "Write these 12 words down. They are the only way to restore this simulated wallet.")
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(phrase.indices, id: \.self) { index in
                        HStack(spacing: 6) {
                            Text("\(index + 1)")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Palette.textTertiary)
                            Text(phrase[index])
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Palette.text)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 12)
                        .background(Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                    }
                }
                loginNote
            }
            footer
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private var loginNote: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13))
                .foregroundStyle(Palette.accentBright)
            Text("Never share this phrase. In this app it only unlocks local demo data.")
                .font(.system(size: 12))
                .foregroundStyle(Palette.textSecondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.accentDim.opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.top, 18)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                savedPastCheck.wrappedValue.toggle()
                Haptics.tap()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: savedPastCheck.wrappedValue ? "checkmark.square.fill" : "square")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(savedPastCheck.wrappedValue ? Palette.accentBright : Palette.textSecondary)
                    Text("I saved my recovery phrase")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.text)
                    Spacer()
                }
            }
            .buttonStyle(ABTPressableStyle())

            Button("Continue", action: onContinue)
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(!savedPastCheck.wrappedValue)
                .opacity(savedPastCheck.wrappedValue ? 1 : 0.45)
        }
        .padding(.vertical, 14)
    }
}

private struct VerifyStep: View {
    let phrase: [String]
    var onVerified: () -> Void
    var onBack: () -> Void

    @State private var targets: [Int] = []
    @State private var picks: [String] = []
    @State private var options: [String] = []
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingHeader(step: "Step 2 of 3", title: "Verify your phrase", subtitle: "Select the words in the right order to confirm your backup.")
            wordProgress
            optionsGrid
            Spacer(minLength: 12)
            if failed {
                Text("Wrong word, try again.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.negative)
            }
            Button("Verify", action: verify)
                .buttonStyle(ABTPrimaryButtonStyle())
                .disabled(picks.count < targets.count)
                .opacity(picks.count < targets.count ? 0.45 : 1)
            Button("Back", action: onBack)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .onAppear(perform: prepare)
    }

    private var wordProgress: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(targets.indices, id: \.self) { index in
                HStack(spacing: 12) {
                    Text("#\(targets[index] + 1)")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Palette.textTertiary)
                        .frame(width: 34, alignment: .leading)
                    Text(index < picks.count ? picks[index] : "—")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(index < picks.count ? Palette.text : Palette.textTertiary)
                    Spacer()
                    if index < picks.count {
                        Button {
                            if !picks.isEmpty { picks.removeLast() }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Palette.textTertiary)
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 14)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.vertical, 16)
    }

    private var optionsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(options, id: \.self) { word in
                Button {
                    guard picks.count < targets.count else { return }
                    picks.append(word)
                    failed = false
                    Haptics.tap()
                } label: {
                    Text(word)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Palette.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Palette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(ABTPressableStyle())
            }
        }
    }

    private func prepare() {
        targets = Array(0..<phrase.count).shuffled().prefix(3).sorted()
        var pool = Set<String>()
        for index in targets {
            if phrase.indices.contains(index) { pool.insert(phrase[index]) }
        }
        while pool.count < 9, let extra = Phrase.words.randomElement() {
            pool.insert(extra)
        }
        options = Array(pool).shuffled()
    }

    private func verify() {
        let expected = targets.compactMap { phrase.indices.contains($0) ? phrase[$0] : nil }
        if picks == expected {
            Haptics.success()
            onVerified()
        } else {
            failed = true
            picks = []
            Haptics.warning()
        }
    }
}

private struct ImportStep: View {
    var onImport: ([String]) -> Void
    var onBack: () -> Void

    @State private var text = ""
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OnboardingHeader(step: "Restore", title: "Import a phrase", subtitle: "Enter the 12 words of your ABT recovery phrase, separated by spaces.")
            TextEditor(text: $text)
                .font(.system(size: 15, weight: .medium, design: .monospaced))
                .foregroundStyle(Palette.text)
                .scrollContentBackground(.hidden)
                .frame(height: 160)
                .padding(12)
                .background(Palette.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Palette.stroke, lineWidth: 1))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if let error = error {
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.negative)
                    .padding(.top, 10)
            }
            Button {
                let words = text.split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
                if words.count >= 12 {
                    error = nil
                    onImport(Array(words.prefix(12)))
                } else {
                    error = "Enter all 12 words."
                    Haptics.warning()
                }
            } label: {
                Text("Import wallet")
            }
            .buttonStyle(ABTPrimaryButtonStyle())
            .padding(.top, 18)
            Button("Back", action: onBack)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

private struct PinSetupStep: View {
    var onDone: (String) -> Void

    @State private var first = ""
    @State private var confirm = ""
    @State private var stage = 0
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            OnboardingHeader(
                step: "Step 3 of 3",
                title: stage == 0 ? "Create a PIN" : "Confirm your PIN",
                subtitle: stage == 0 ? "This 6-digit code locks your wallet on this device." : "Enter the same code one more time."
            )
            PinDots(filled: stage == 0 ? first.count : confirm.count)
                .padding(.vertical, 28)
            if let error = error {
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.negative)
                    .padding(.bottom, 8)
            }
            PinKeypad(onDigit: { digit in append(digit) }, onDelete: { delete() })
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func append(_ digit: Int) {
        Haptics.tap()
        if stage == 0 {
            guard first.count < 6 else { return }
            first.append(String(digit))
            if first.count == 6 {
                stage = 1
                error = nil
            }
        } else {
            guard confirm.count < 6 else { return }
            confirm.append(String(digit))
            if confirm.count == 6 {
                if confirm == first {
                    onDone(first)
                } else {
                    error = "PINs don't match."
                    first = ""
                    confirm = ""
                    stage = 0
                    Haptics.warning()
                }
            }
        }
    }

    private func delete() {
        if stage == 0 {
            if !first.isEmpty { first.removeLast() }
        } else if !confirm.isEmpty {
            confirm.removeLast()
        }
    }
}

private struct BiometricsStep: View {
    var onDone: (Bool) -> Void

    private var available: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(systemName: "faceid")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(Palette.accentBright)
            Text("Enable Face ID?")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 18)
            Text("Unlock ABT Wallet with your face instead of typing the PIN.")
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
                .padding(.top, 8)
            Spacer()
            VStack(spacing: 10) {
                Button("Enable Face ID") { onDone(true) }
                    .buttonStyle(ABTPrimaryButtonStyle())
                    .disabled(!available)
                    .opacity(available ? 1 : 0.4)
                Button("Not now") { onDone(false) }
                    .buttonStyle(ABTSecondaryButtonStyle())
            }
            .padding(.bottom, 16)
        }
        .padding(.horizontal, 22)
    }
}

private struct OnboardingHeader: View {
    let step: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(step.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(Palette.accentBright)
            Text(title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Palette.text)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 26)
        .padding(.bottom, 18)
    }
}

// MARK: - Lock screen

struct LockView: View {
    @EnvironmentObject private var store: WalletStore
    @State private var pin = ""
    @State private var error: String?

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 30)
            ABTLogoMark(size: 58)
            Text("ABT Wallet")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.text)
                .padding(.top, 14)
            Text("Enter your PIN")
                .font(.system(size: 14))
                .foregroundStyle(Palette.textSecondary)
                .padding(.top, 4)
            PinDots(filled: pin.count)
                .padding(.top, 30)
            if let error = error {
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.negative)
                    .padding(.top, 12)
            }
            Spacer(minLength: 20)
            PinKeypad(onDigit: { append($0) }, onDelete: { deleteDigit() })
            if store.settings.biometricsEnabled {
                Button {
                    authenticate()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "faceid")
                        Text("Unlock with Face ID")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.accentBright)
                }
                .buttonStyle(ABTPressableStyle())
                .padding(.top, 18)
            }
            Spacer(minLength: 12)
        }
        .padding(.horizontal, 24)
        .abtScreen()
        .preferredColorScheme(.dark)
    }

    private func append(_ digit: Int) {
        guard pin.count < 6 else { return }
        Haptics.tap()
        pin.append(String(digit))
        error = nil
        if pin.count == 6 {
            if pin == store.settings.pin || store.settings.pin.isEmpty {
                Haptics.success()
                store.isUnlocked = true
            } else {
                error = "Wrong PIN, try again."
                pin = ""
                Haptics.warning()
            }
        }
    }

    private func deleteDigit() {
        if !pin.isEmpty { pin.removeLast() }
    }

    private func authenticate() {
        let context = LAContext()
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Unlock ABT Wallet") { success, _ in
            DispatchQueue.main.async {
                if success {
                    store.isUnlocked = true
                } else {
                    error = "Face ID not recognised."
                }
            }
        }
    }
}
