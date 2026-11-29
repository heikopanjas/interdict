import Foundation

/// A language that Interdict translates into or explains in. The raw value is its BCP 47 code, which the request and the text's
/// language attribute use. Menus list the languages in this order: by English name, Chinese in its simplified and traditional script.
internal enum Language: String, CaseIterable, Sendable {
    case chineseSimplified = "zh-Hans"
    case chineseTraditional = "zh-Hant"
    case dutch = "nl"
    case english = "en"
    case french = "fr"
    case german = "de"
    case italian = "it"
    case japanese = "ja"
    case korean = "ko"
    case polish = "pl"
    case portuguese = "pt"
    case russian = "ru"
    case spanish = "es"
    case swedish = "sv"
    case turkish = "tr"
    case ukrainian = "uk"

    internal var displayName: String {
        switch self {
            case .chineseSimplified:
                return String(localized: "Chinese (Simplified)")
            case .chineseTraditional:
                return String(localized: "Chinese (Traditional)")
            case .dutch:
                return String(localized: "Dutch")
            case .english:
                return String(localized: "English")
            case .french:
                return String(localized: "French")
            case .german:
                return String(localized: "German")
            case .italian:
                return String(localized: "Italian")
            case .japanese:
                return String(localized: "Japanese")
            case .korean:
                return String(localized: "Korean")
            case .polish:
                return String(localized: "Polish")
            case .portuguese:
                return String(localized: "Portuguese")
            case .russian:
                return String(localized: "Russian")
            case .spanish:
                return String(localized: "Spanish")
            case .swedish:
                return String(localized: "Swedish")
            case .turkish:
                return String(localized: "Turkish")
            case .ukrainian:
                return String(localized: "Ukrainian")
        }
    }
}
