import Testing

@testable import Interdict

struct SourceLanguageTests {
    @Test func anyLanguageComesFirstThenEveryLanguage() {
        #expect(SourceLanguage.allCases.first == .automatic)
        #expect(SourceLanguage.allCases.dropFirst().compactMap(\.language) == Language.allCases)
    }

    @Test(arguments: SourceLanguage.allCases)
    func rawValueRoundTrips(source: SourceLanguage) {
        #expect(SourceLanguage(rawValue: source.rawValue) == source)
    }

    @Test func rawValuesAreCodes() {
        #expect(SourceLanguage.automatic.rawValue == "auto")
        #expect(SourceLanguage.specific(.chineseTraditional).rawValue == "zh-Hant")
        #expect(SourceLanguage(rawValue: "xx") == nil)
    }

    @Test(arguments: [(SourceLanguage.automatic, nil), (.german, Language.german), (.specific(.japanese), .japanese)])
    func specificLanguage(source: SourceLanguage, expected: Language?) {
        #expect(source.language == expected)
    }
}
