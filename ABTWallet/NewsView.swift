import SwiftUI
import SafariServices

struct NewsTab: View {
    @EnvironmentObject private var store: AppStore

    @State private var article: NewsItem?
    @State private var query = ""
    @State private var savedOnly = false

    private var visibleNews: [NewsItem] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.newsItems.filter { item in
            if savedOnly && !store.isNewsSaved(item.id) { return false }
            guard !needle.isEmpty else { return true }
            return item.title.lowercased().contains(needle)
                || item.summary.lowercased().contains(needle)
                || item.source.lowercased().contains(needle)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header
                if !store.newsItems.isEmpty {
                    SearchField(text: $query, placeholder: "Cerca nelle news")
                        .padding(.horizontal, 18)
                    HStack(spacing: 8) {
                        filterChip("Tutte", active: !savedOnly) { savedOnly = false }
                        filterChip("Salvate", active: savedOnly) { savedOnly = true }
                    }
                    .padding(.horizontal, 18)
                }
                if let error = store.newsError, store.newsItems.isEmpty {
                    InlineBanner(kind: .error, message: error, actionTitle: "Riprova") {
                        Task { await store.refreshNews(force: true, notify: false) }
                    }
                    .padding(.horizontal, 18)
                }
                content
                footer
            }
            .padding(.bottom, 26)
        }
        .refreshable {
            await store.refreshNews(force: true, notify: false)
        }
        .task {
            store.markNewsSeen()
            await store.refreshNews()
            store.markNewsSeen()
        }
        .sheet(item: $article) { item in
            if let url = URL(string: item.url) {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Palette.positive)
                            .frame(width: 6, height: 6)
                        Text("LIVE")
                            .font(.system(size: 9, weight: .heavy))
                            .tracking(1.2)
                            .foregroundStyle(Palette.positive)
                        Text("· aggiornate ogni 60 s")
                            .font(.system(size: 10))
                            .foregroundStyle(Palette.textTertiary)
                    }
                    Text("News")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Palette.text)
                }
                Spacer()
                Button {
                    store.setNewsNotifications(!store.newsNotificationsEnabled)
                    Haptics.tap()
                } label: {
                    Image(systemName: store.newsNotificationsEnabled ? "bell.fill" : "bell.slash")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(store.newsNotificationsEnabled ? Palette.accentBright : Palette.textSecondary)
                        .frame(width: 38, height: 38)
                        .background(Palette.cardAlt, in: Circle())
                        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
                }
                .buttonStyle(ABTPressableStyle())
                Button {
                    Task { await store.refreshNews(force: true, notify: false) }
                    Haptics.tap()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.text)
                        .frame(width: 38, height: 38)
                        .background(Palette.cardAlt, in: Circle())
                        .overlay(Circle().stroke(Palette.stroke, lineWidth: 1))
                }
                .buttonStyle(ABTPressableStyle())
            }

            HStack(spacing: 6) {
                Text(store.newsNotificationsEnabled ? "Notifiche news attive" : "Notifiche news disattivate")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(store.newsNotificationsEnabled ? Palette.accentBright : Palette.textTertiary)
                Spacer()
                if let date = store.newsLastUpdate {
                    Text(Fmt.refreshLabel(date))
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textTertiary)
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    @ViewBuilder
    private var content: some View {
        if store.newsItems.isEmpty && store.isLoadingNews {
            VStack(spacing: 10) {
                SkeletonRow()
                SkeletonRow()
                SkeletonRow()
            }
            .padding(.top, 8)
        } else if store.newsItems.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: "newspaper")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(Palette.textTertiary)
                Text("Nessuna news disponibile")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.text)
                Text("Controlla la connessione e riprova: le fonti vengono lette direttamente dai loro feed RSS.")
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.textTertiary)
                    .multilineTextAlignment(.center)
                Button("Riprova") {
                    Task { await store.refreshNews(force: true, notify: false) }
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.accentBright)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30)
            .padding(.vertical, 42)
        } else if visibleNews.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: savedOnly ? "bookmark" : "magnifyingglass")
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(Palette.textTertiary)
                Text(savedOnly ? "Nessun articolo salvato" : "Nessun risultato per “\(query)”")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 34)
        } else {
            VStack(spacing: 8) {
                ForEach(visibleNews) { item in
                    HStack(alignment: .top, spacing: 6) {
                        Button {
                            article = item
                            store.markNewsSeen()
                            Haptics.tap()
                        } label: {
                            NewsRow(item: item)
                        }
                        .buttonStyle(ABTPressableStyle())

                        Button {
                            store.toggleSavedNews(item.id)
                            Haptics.tap()
                        } label: {
                            Image(systemName: store.isNewsSaved(item.id) ? "bookmark.fill" : "bookmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(store.isNewsSaved(item.id) ? Palette.accentBright : Palette.textTertiary)
                                .frame(width: 32, height: 40)
                        }
                        .buttonStyle(ABTPressableStyle())
                    }
                    .padding(.horizontal, 18)
                }
            }
        }
    }

    private func filterChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(active ? Palette.bg : Palette.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(active ? Palette.accentBright : Palette.card, in: Capsule())
        }
        .buttonStyle(ABTPressableStyle())
    }

    private var footer: some View {
        Text("Fonti: CoinDesk, Cointelegraph, Decrypt, Bitcoin Magazine. Le notifiche sono locali: arrivano quando l'app aggiorna i feed, anche in background quando iOS concede tempo (di norma non più di ogni 15 minuti). Per un push istantaneo h24 serve un server.")
            .font(.system(size: 10))
            .foregroundStyle(Palette.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 26)
            .padding(.top, 14)
    }
}

private struct NewsRow: View {
    let item: NewsItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            thumbnail
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.source.uppercased())
                        .font(.system(size: 9, weight: .heavy))
                        .tracking(0.5)
                        .foregroundStyle(Palette.accentBright)
                        .lineLimit(1)
                    Text("·")
                        .font(.system(size: 9))
                        .foregroundStyle(Palette.textTertiary)
                    Text(item.relativeTime)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Palette.textTertiary)
                    Spacer(minLength: 2)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Palette.textTertiary)
                }
                Text(item.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.text)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                if !item.summary.isEmpty {
                    Text(item.summary)
                        .font(.system(size: 10))
                        .foregroundStyle(Palette.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }
            }
        }
        .padding(10)
        .abtCard(radius: 16)
    }

    private var thumbnail: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Palette.cardAlt)
            if let value = item.imageURL, let url = URL(string: value) {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "newspaper")
                            .font(.system(size: 18, weight: .light))
                            .foregroundStyle(Palette.textTertiary)
                    }
                }
            } else {
                Image(systemName: "newspaper")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(Palette.textTertiary)
            }
        }
        .frame(width: 82, height: 82)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(Palette.stroke, lineWidth: 1)
        )
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Palette.accentBright)
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
