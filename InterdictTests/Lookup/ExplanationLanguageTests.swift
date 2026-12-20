import Testing

@testable import Interdict

struct ExplanationLanguageTests {
    @Test func sameAsTranslationComesFirstThenEveryLanguage() {
        #expect(ExplanationLanguage.allCases.first == .sameAsTranslation)
        #expect(ExplanationLanguage.allCases.dropFirst().map { $0.resolved(translationLanguage: .german) } == Language.allCases)
    }

    @Test(arguments: ExplanationLanguage.allCases)
    func rawValueRoundTrips(explanation: ExplanationLanguage) {
        #expect(ExplanationLanguage(rawValue: explanation.rawValue) == explanation)
    }

    @Test func rawValuesAreCodes() {
        #expect(ExplanationLanguage.sameAsTranslation.rawValue == "translation")
        #expect(ExplanationLanguage.specific(.chineseTraditional).rawValue == "zh-Hant")
        #expect(ExplanationLanguage(rawValue: "auto") == nil)
    }

    @Test func displayNames() {
        #expect(ExplanationLanguage.sameAsTranslation.displayName == "Same as Translation")
        #expect(ExplanationLanguage.specific(.japanese).displayName == "Japanese")
    }

    @Test(arguments: [(ExplanationLanguage.sameAsTranslation, Language.japanese), (.english, .english), (.specific(.french), .french)])
    func resolvesAgainstTheTranslationLanguage(explanation: ExplanationLanguage, expected: Language) {
        #expect(explanation.resolved(translationLanguage: .japanese) == expected)
    }
}
