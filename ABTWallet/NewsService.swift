import Foundation

struct NewsItem: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let source: String
    let url: String
    let summary: String
    let publishedAt: Date
    let imageURL: String?

    var host: String {
        guard let host = URL(string: url)?.host else { return source.lowercased() }
        return host.replacingOccurrences(of: "www.", with: "")
    }

    var relativeTime: String {
        let seconds = max(0, Date().timeIntervalSince(publishedAt))
        if seconds < 60 { return "adesso" }
        if seconds < 3600 { return "\(Int(seconds / 60)) min" }
        if seconds < 86_400 { return "\(Int(seconds / 3600)) h" }
        if seconds < 7 * 86_400 { return "\(Int(seconds / 86_400)) g" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: publishedAt)
    }
}

/// Legge i feed RSS pubblici delle testate crypto e li normalizza in `NewsItem`.
final class NewsService {
    static let shared = NewsService()

    struct Feed {
        let name: String
        let url: String
    }

    static let feeds: [Feed] = [
        Feed(name: "CoinDesk", url: "https://www.coindesk.com/arc/outboundfeeds/rss/"),
        Feed(name: "Cointelegraph", url: "https://cointelegraph.com/rss"),
        Feed(name: "Decrypt", url: "https://decrypt.co/feed"),
        Feed(name: "Bitcoin Magazine", url: "https://bitcoinmagazine.com/feed")
    ]

    private let session: URLSession
    private let lock = NSLock()
    private var cached: [NewsItem] = []
    private var lastFetch: Date?

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 18
        config.timeoutIntervalForResource = 25
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    /// Notizie in cache, per mostrare subito qualcosa all'apertura.
    var cachedItems: [NewsItem] {
        lock.lock()
        defer { lock.unlock() }
        return cached
    }

    var lastUpdate: Date? {
        lock.lock()
        defer { lock.unlock() }
        return lastFetch
    }

    /// Scarica tutti i feed in parallelo e restituisce le notizie ordinate per data.
    /// Se un feed non risponde, gli altri vengono comunque restituiti.
    func latest() async -> [NewsItem] {
        var collected: [NewsItem] = []
        await withTaskGroup(of: [NewsItem].self) { group in
            for feed in Self.feeds {
                group.addTask { [session] in
                    await Self.fetch(feed: feed, session: session)
                }
            }
            for await items in group {
                collected.append(contentsOf: items)
            }
        }

        var seen = Set<String>()
        let unique = collected
            .filter { item in
                let key = item.id.lowercased()
                if seen.contains(key) { return false }
                seen.insert(key)
                return true
            }
            .sorted { $0.publishedAt > $1.publishedAt }
        let limited = Array(unique.prefix(80))

        if !limited.isEmpty {
            lock.lock()
            cached = limited
            lastFetch = Date()
            lock.unlock()
        }
        return limited
    }

    private static func fetch(feed: Feed, session: URLSession) async -> [NewsItem] {
        guard let url = URL(string: feed.url) else { return [] }
        var request = URLRequest(url: url)
        request.setValue("ABTWallet/1.0 (iOS; news reader)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/rss+xml, application/xml, text/xml, */*", forHTTPHeaderField: "Accept")
        guard let (data, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              !data.isEmpty else {
            return []
        }
        let parser = RSSParser(source: feed.name)
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.shouldResolveExternalEntities = false
        xml.parse()
        return parser.items.prefix(30).map { $0 }
    }
}

// MARK: - RSS parser

private final class RSSParser: NSObject, XMLParserDelegate {
    private let source: String
    fileprivate var items: [NewsItem] = []

    private var inItem = false
    private var title = ""
    private var link = ""
    private var guid = ""
    private var summaryHTML = ""
    private var contentHTML = ""
    private var dateText = ""
    private var image = ""
    private var buffer = ""

    init(source: String) {
        self.source = source
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let element = localName(elementName)
        buffer = ""
        if element == "item" || element == "entry" {
            inItem = true
            title = ""
            link = ""
            guid = ""
            summaryHTML = ""
            contentHTML = ""
            dateText = ""
            image = ""
            return
        }
        guard inItem else { return }
        if element == "link", let href = attributeDict["href"], !href.isEmpty {
            link = href
        }
        if element == "enclosure", let url = attributeDict["url"], isImage(url, type: attributeDict["type"]) {
            image = url
        }
        if element == "content" || element == "thumbnail" {
            if let url = attributeDict["url"], isImage(url, type: attributeDict["type"]) {
                image = url
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        buffer += string
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if let string = String(data: CDATABlock, encoding: .utf8) {
            buffer += string
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?) {
        guard inItem else { return }
        let element = localName(elementName)
        let value = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        switch element {
        case "title":
            if title.isEmpty { title = value }
        case "link":
            if link.isEmpty { link = value }
        case "guid":
            if guid.isEmpty { guid = value }
        case "pubDate", "published", "updated", "date":
            if dateText.isEmpty { dateText = value }
        case "description", "summary":
            if summaryHTML.isEmpty { summaryHTML = value }
        case "encoded", "content":
            if contentHTML.isEmpty { contentHTML = value }
        case "item", "entry":
            finishItem()
        default:
            break
        }
        buffer = ""
    }

    private func finishItem() {
        defer {
            inItem = false
            buffer = ""
        }
        let rawTitle = Self.clean(title)
        guard !rawTitle.isEmpty else { return }
        let rawLink = link.isEmpty ? guid : link
        guard let url = URL(string: rawLink), url.scheme?.hasPrefix("http") == true else { return }

        let html = summaryHTML.isEmpty ? contentHTML : summaryHTML
        let summary = Self.summarize(html)
        var imageURL = image
        if imageURL.isEmpty {
            imageURL = Self.firstImage(in: html) ?? ""
        }
        imageURL = Self.secure(imageURL)

        let item = NewsItem(
            id: url.absoluteString,
            title: rawTitle,
            source: source,
            url: url.absoluteString,
            summary: summary,
            publishedAt: Self.parseDate(dateText) ?? Date(),
            imageURL: imageURL.isEmpty ? nil : imageURL
        )
        items.append(item)
    }

    private func localName(_ name: String) -> String {
        return name.split(separator: ":").last.map(String.init)?.lowercased() ?? name.lowercased()
    }

    private func isImage(_ url: String, type: String?) -> Bool {
        if let type = type?.lowercased(), type.hasPrefix("image") { return true }
        let lower = url.lowercased()
        return lower.hasSuffix(".jpg") || lower.hasSuffix(".jpeg") || lower.hasSuffix(".png")
            || lower.hasSuffix(".webp") || lower.contains("image") || lower.contains("img")
    }

    // MARK: Helpers

    private static func summarize(_ html: String) -> String {
        var text = clean(html)
        if text.count > 240 {
            let cut = text.index(text.startIndex, offsetBy: 240)
            text = String(text[..<cut])
            if let space = text.lastIndex(of: " ") {
                text = String(text[..<space])
            }
            text += "…"
        }
        return text
    }

    private static func clean(_ html: String) -> String {
        var text = html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let entities = [
            "&nbsp;": " ", "&amp;": "&", "&quot;": "\"", "&#39;": "'", "&apos;": "'",
            "&hellip;": "…", "&mdash;": "—", "&ndash;": "–", "&rsquo;": "’", "&lsquo;": "‘",
            "&ldquo;": "“", "&rdquo;": "”", "&lt;": "<", "&gt;": ">", "&euro;": "€"
        ]
        for (key, value) in entities {
            text = text.replacingOccurrences(of: key, with: value, options: .caseInsensitive)
        }
        text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstImage(in html: String) -> String? {
        let pattern = "<img[^>]+src=[\"']([^\"']+)[\"']"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return nil }
        let range = NSRange(html.startIndex..<html.endIndex, in: html)
        guard let match = regex.firstMatch(in: html, options: [], range: range),
              let srcRange = Range(match.range(at: 1), in: html) else { return nil }
        return String(html[srcRange])
    }

    private static func secure(_ url: String) -> String {
        var value = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return "" }
        if value.hasPrefix("//") { value = "https:" + value }
        if value.hasPrefix("http://") { value = "https://" + value.dropFirst(7) }
        return value
    }

    private static func parseDate(_ text: String) -> Date? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",
            "EEE, d MMM yyyy HH:mm:ss Z",
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "EEE, d MMM yyyy HH:mm:ss zzz",
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ"
        ]
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) { return date }
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }
        iso.formatOptions = [.withInternetDateTime]
        return iso.date(from: value)
    }
}
