import Foundation

/// Localizzazione leggera: italiano e inglese per la navigazione e i flussi principali.
enum L10n {
    static var code: String = Locale.current.language.languageCode?.identifier == "it" ? "it" : "en"

    static func apply(_ setting: String) {
        switch setting {
        case "it": code = "it"
        case "en": code = "en"
        default:
            code = Locale.current.language.languageCode?.identifier == "it" ? "it" : "en"
        }
    }

    static func t(_ italian: String, _ english: String) -> String {
        return code == "en" ? english : italian
    }
}
