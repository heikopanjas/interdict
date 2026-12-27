import Testing

@testable import Interdict

struct DisplayNameTests {
    static let names = [
        "Chinese (Simplified)", "Chinese (Traditional)", "Dutch", "English", "French", "German", "Italian", "Japanese", "Korean", "Polish",
        "Portuguese", "Russian", "Spanish", "Swedish", "Turkish", "Ukrainian"
    ]

    @Test func languagesHaveNames() {
        #expect(Self.names.count == Language.allCases.count)
        #expect(Language.allCases.map(\.displayName) == Self.names)
        #expect(SourceLanguage.allCases.map(\.displayName) == ["Any Language"] + Self.names)
        #expect(
            Language.allCases.map(\.rawValue) == [
                "zh-Hans", "zh-Hant", "nl", "en", "fr", "de", "it", "ja", "ko", "pl", "pt", "ru", "es", "sv", "tr", "uk"
            ])
    }

    @Test func placeholdersAreWrittenInTheirLanguage() {
        #expect(
            Language.allCases.map(\.wordOrPhrase) == [
                "单词或短语", "單字或片語", "Woord of zinsdeel", "Word or phrase", "Mot ou expression", "Wort oder Wendung",
                "Parola o espressione", "単語またはフレーズ", "단어 또는 구문", "Słowo lub wyrażenie", "Palavra ou expressão",
                "Слово или выражение", "Palabra o expresión", "Ord eller fras", "Kelime veya ifade", "Слово або вираз"
            ])
    }

    @Test func effortsHaveNames() {
        #expect(ReasoningEffort.allCases.map(\.displayName) == ["None", "Low", "Medium", "High"])
    }

    @Test func providersHaveNames() {
        #expect(ProviderID.allCases.map(\.displayName) == ["Claude", "OpenAI"])
    }
}
