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

    /// "Word or phrase" written in this language, the input field's placeholder. It follows the translation language rather than
    /// the interface language, so it is not in the String Catalog.
    internal var wordOrPhrase: String {
        switch self {
            case .chineseSimplified:
                return "单词或短语"
            case .chineseTraditional:
                return "單字或片語"
            case .dutch:
                return "Woord of zinsdeel"
            case .english:
                return "Word or phrase"
            case .french:
                return "Mot ou expression"
            case .german:
                return "Wort oder Wendung"
            case .italian:
                return "Parola o espressione"
            case .japanese:
                return "単語またはフレーズ"
            case .korean:
                return "단어 또는 구문"
            case .polish:
                return "Słowo lub wyrażenie"
            case .portuguese:
                return "Palavra ou expressão"
            case .russian:
                return "Слово или выражение"
            case .spanish:
                return "Palabra o expresión"
            case .swedish:
                return "Ord eller fras"
            case .turkish:
                return "Kelime veya ifade"
            case .ukrainian:
                return "Слово або вираз"
        }
    }
}
