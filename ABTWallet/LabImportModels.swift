import Foundation

struct LabMovement: Codable, Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var merchant: String
    var amount: Double
    var category: String

    var duplicateKey: String {
        let day = ISO8601DateFormatter.labDay.string(from: date)
        return day + "|" + merchant.lowercased() + "|" + String(format: "%.2f", amount)
    }

    var csvLine: String {
        let day = ISO8601DateFormatter.labDay.string(from: date)
        let cleanMerchant = merchant.replacingOccurrences(of: ",", with: " ")
        return "\(day),\(cleanMerchant),\(String(format: "%.2f", amount)),\(category)"
    }
}

struct LabMerchantRule: Codable, Identifiable, Equatable {
    var id = UUID()
    var pattern: String
    var cleanName: String
}

struct LabImportLog: Codable, Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var imported: Int
    var rejected: Int
    var source: String
}

private extension ISO8601DateFormatter {
    static let labDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

enum LabDates {
    private static let formats = [
        "yyyy-MM-dd", "dd/MM/yyyy", "dd-MM-yyyy", "yyyy/MM/dd",
        "MM/dd/yyyy", "d MMM yyyy", "d MMMM yyyy"
    ]

    static func parse(_ raw: String) -> Date? {
        let clean = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return nil }
        for format in formats {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: format.contains("MMM") ? "it_IT" : "en_US_POSIX")
            formatter.dateFormat = format
            formatter.isLenient = false
            if let date = formatter.date(from: clean) {
                return date
            }
        }
        return nil
    }

    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "it_IT")
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }
}

enum LabCSV {
    struct Result {
        var movements: [LabMovement]
        var errors: [String]
    }

    static func parse(_ text: String, rules: [LabMerchantRule] = []) -> Result {
        var movements: [LabMovement] = []
        var errors: [String] = []
        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else {
            return Result(movements: [], errors: ["Incolla almeno una riga CSV."])
        }

        for (index, line) in lines.enumerated() {
            let separator: Character = line.contains(";") ? ";" : ","
            let columns = line.split(separator: separator, maxSplits: 3, omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            if index == 0, columns.count >= 2, LabDates.parse(columns[0]) == nil {
                continue
            }
            guard columns.count >= 3 else {
                errors.append("Riga \(index + 1): servono data, esercente e importo.")
                continue
            }
            guard let date = LabDates.parse(columns[0]) else {
                errors.append("Riga \(index + 1): data non riconosciuta.")
                continue
            }
            let merchant = columns[1].trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            guard !merchant.isEmpty else {
                errors.append("Riga \(index + 1): esercente vuoto.")
                continue
            }
            var rawAmount = columns[2].replacingOccurrences(of: " ", with: "")
            if separator == ";" {
                rawAmount = rawAmount.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
            } else {
                rawAmount = rawAmount.replacingOccurrences(of: ",", with: "")
            }
            let filtered = rawAmount.filter { $0.isNumber || $0 == "." || $0 == "-" }
            guard let amount = Double(filtered), amount.isFinite, amount != 0 else {
                errors.append("Riga \(index + 1): importo non valido.")
                continue
            }
            let category = columns.count > 3 && !columns[3].isEmpty ? columns[3] : PaymentCategory.other.rawValue
            let applied = rules.first { rule in
                !rule.pattern.isEmpty && merchant.localizedCaseInsensitiveContains(rule.pattern)
            }
            movements.append(LabMovement(
                date: date,
                merchant: applied?.cleanName ?? merchant,
                amount: amount,
                category: category
            ))
        }
        return Result(movements: movements, errors: errors)
    }

    static func csv(_ movements: [LabMovement]) -> String {
        (["Data,Esercente,Importo,Categoria"] + movements.map { $0.csvLine }).joined(separator: "\n")
    }
}
