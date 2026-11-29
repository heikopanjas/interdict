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

    @Test func providersHaveNames() {
        #expect(ProviderID.allCases.map(\.displayName) == ["Claude", "OpenAI", "Mistral"])
    }
}
