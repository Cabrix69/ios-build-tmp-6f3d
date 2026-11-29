import Foundation

/// Categorie esercente standard condivise da Tap to Pay, scontrini e ricevute.
/// Ogni categoria ha un'icona SF Symbols, un nome localizzato e una categoria
/// di spesa coerente con lo storico e con i grafici.
enum MerchantCategory: String, CaseIterable, Identifiable, Codable {
    case restaurant, cafe, hotel, grocery, pharmacy, transport, taxi, fuel
    case retail, electronics, fashion, entertainment, health, beauty
    case services, travel, parking, education, other

    var id: String { rawValue }

    /// Chiave italiana: la traduzione passa da L10n.
    var title: String {
        switch self {
        case .restaurant: return "Ristorante"
        case .cafe: return "Bar e caffè"
        case .hotel: return "Hotel"
        case .grocery: return "Supermercato"
        case .pharmacy: return "Farmacia"
        case .transport: return "Trasporti"
        case .taxi: return "Taxi"
        case .fuel: return "Carburante"
        case .retail: return "Negozio"
        case .electronics: return "Elettronica"
        case .fashion: return "Abbigliamento"
        case .entertainment: return "Intrattenimento"
        case .health: return "Salute"
        case .beauty: return "Bellezza"
        case .services: return "Servizi"
        case .travel: return "Viaggi"
        case .parking: return "Parcheggio"
        case .education: return "Istruzione"
        case .other: return "Altro"
        }
    }

    var label: String { L10n.t(title) }

    var icon: String {
        switch self {
        case .restaurant: return "fork.knife"
        case .cafe: return "cup.and.saucer.fill"
        case .hotel: return "bed.double.fill"
        case .grocery: return "cart.fill"
        case .pharmacy: return "cross.case.fill"
        case .transport: return "tram.fill"
        case .taxi: return "car.fill"
        case .fuel: return "fuelpump.fill"
        case .retail: return "bag.fill"
        case .electronics: return "desktopcomputer"
        case .fashion: return "tshirt.fill"
        case .entertainment: return "film.fill"
        case .health: return "heart.text.square.fill"
        case .beauty: return "scissors"
        case .services: return "wrench.and.screwdriver.fill"
        case .travel: return "airplane"
        case .parking: return "parkingsign.circle.fill"
        case .education: return "graduationcap.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    /// Nome di esempio usato quando il campo esercente è vuoto.
    var example: String {
        switch self {
        case .restaurant: return "Trattoria del Borgo"
        case .cafe: return "Caffè Centrale"
        case .hotel: return "Hotel Aurora"
        case .grocery: return "Market 24"
        case .pharmacy: return "Farmacia Verde"
        case .transport: return "Metro City"
        case .taxi: return "Taxi City"
        case .fuel: return "Stazione Servizio"
        case .retail: return "Emporio Luna"
        case .electronics: return "Tech Store"
        case .fashion: return "Boutique Sole"
        case .entertainment: return "Cinema Astra"
        case .health: return "Poliambulatorio Vita"
        case .beauty: return "Salone Chic"
        case .services: return "Studio Bianchi"
        case .travel: return "Agenzia Viaggi"
        case .parking: return "Parcheggio Duomo"
        case .education: return "Libreria Aurora"
        case .other: return "ABT Store"
        }
    }

    /// Categoria usata dallo storico pagamenti e dai grafici di spesa.
    var spending: PaymentCategory {
        switch self {
        case .restaurant, .cafe:
            return .food
        case .hotel, .transport, .taxi, .fuel, .travel, .parking:
            return .travel
        case .grocery, .pharmacy, .retail, .electronics, .fashion:
            return .shopping
        case .entertainment:
            return .entertainment
        case .health, .beauty, .services, .education, .other:
            return .other
        }
    }

    static func from(_ raw: String?) -> MerchantCategory {
        return MerchantCategory(rawValue: raw ?? "") ?? .other
    }

    /// Riconosce la categoria dal nome dell'esercente, in più lingue.
    static func detect(_ name: String) -> MerchantCategory {
        let lower = name.lowercased()
        guard !lower.isEmpty else { return .other }
        let rules: [(MerchantCategory, [String])] = [
            (.cafe, ["caffè", "caffe", "cafe", "coffee", "espresso", "starbucks", "bar ", "bakery", "panificio", "pasticceria", "gelateria", "boulangerie", "konditorei"]),
            (.restaurant, ["ristorante", "restaurant", "trattoria", "osteria", "pizzeria", "pizza", "sushi", "bistro", "grill", "burger", "mcdonald", "osteria"]),
            (.hotel, ["hotel", "albergo", "hostel", "bnb", "b&b", "resort", "pension", "motel"]),
            (.grocery, ["market", "supermercato", "supermarket", "grocery", "esselunga", "coop", "conad", "lidl", "aldi", "carrefour", "spesa"]),
            (.pharmacy, ["farmacia", "pharmacy", "apotheke", "pharmacie", "parafarmacia", "drugstore"]),
            (.taxi, ["taxi", "uber", "lyft", "cab", "taxi city"]),
            (.transport, ["metro", "trenitalia", "train", "bus", "tram", "atac", "atm ", "trasport", "transport", "ferrovia"]),
            (.fuel, ["benzina", "carburante", "fuel", "eni", "q8", "ip ", "shell", "tamoil", "gas station", "tankstelle"]),
            (.electronics, ["apple store", "electronics", "elettronica", "mediaworld", "unieuro", "tech", "computer", "samsung"]),
            (.fashion, ["boutique", "fashion", "abbigliamento", "zara", "h&m", "mango", "scarpe", "shoes", "moda"]),
            (.entertainment, ["cinema", "teatro", "theatre", "netflix", "spotify", "concert", "museum", "museo", "entertainment"]),
            (.health, ["ospedale", "hospital", "clinica", "clinic", "dentista", "dental", "medico", "doctor", "analisi", "lab"]),
            (.beauty, ["salone", "parrucchiere", "hair", "beauty", "estetista", "spa", "barber", "nail"]),
            (.travel, ["agenzia viaggi", "travel", "booking", "airbnb", "hotel.com", "expedia", "ryanair", "easyjet", "ita airways"]),
            (.parking, ["parcheggio", "parking", "garage", "sosta", "posteggio"]),
            (.education, ["scuola", "school", "università", "university", "corso", "course", "libreria", "bookstore", "library"]),
            (.services, ["studio", "consulenza", "consulting", "assicurazione", "insurance", "banca", "bank", "poste", "service", "servizi"]),
            (.retail, ["store", "shop", "negozio", "emporio", "boutique", "acquisti"])
        ]
        for (category, keys) in rules where keys.contains(where: { lower.contains($0) }) {
            return category
        }
        return .other
    }
}
