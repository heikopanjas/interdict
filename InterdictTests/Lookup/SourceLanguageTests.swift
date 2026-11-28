import Testing

@testable import Interdict

struct SourceLanguageTests {
    @Test(arguments: [
        (SourceLanguage.automatic, nil),
        (SourceLanguage.german, Language.german),
        (SourceLanguage.english, Language.english)
    ])
    func specificLanguage(source: SourceLanguage, expected: Language?) {
        #expect(source.language == expected)
    }
}
