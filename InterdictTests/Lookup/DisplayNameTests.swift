import Testing

@testable import Interdict

struct DisplayNameTests {
    @Test func languagesHaveNames() {
        #expect(Language.allCases.map(\.displayName) == ["German", "English"])
        #expect(SourceLanguage.allCases.map(\.displayName) == ["Automatic", "German", "English"])
    }

    @Test func providersHaveNames() {
        #expect(ProviderID.allCases.map(\.displayName) == ["Claude", "OpenAI", "Mistral"])
    }
}
