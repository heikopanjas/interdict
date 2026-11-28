import AppKit
import Testing

@testable import Interdict

@MainActor
struct ResultsFormatterTests {
    let formatter = ResultsFormatter(typography: Typography())
    static let finance = Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Anlage.")
    static let farming = Sense(label: "farming", translation: "Ernte", explanation: "Die Menge, die geerntet wird.")

    func state(_ sections: [LookupSection], request: LookupRequest = .testing()) -> LookupState {
        return LookupState(request: request, sections: sections)
    }

    @Test func termComesFirstAndCarriesTheSourceLanguage() {
        let request = LookupRequest(
            input: LookupRequest.testing().input, sourceLanguage: .english, translationLanguage: .german, explanationLanguage: .german,
            translationProvider: .claude, definitionProvider: .claude)
        let text = self.formatter.format(self.state([], request: request))
        #expect(text.string == "yield\n")
        #expect(text.attributes(of: "yield")?[Typography.languageAttribute] as? String == "en")
        #expect((text.attributes(of: "yield")?[.font] as? NSFont)?.pointSize == 22)
    }

    @Test func automaticSourceLanguageLeavesTheTermUntagged() {
        let text = self.formatter.format(self.state([]))
        #expect(text.attributes(of: "yield")?[Typography.languageAttribute] == nil)
    }

    @Test func loadingSectionShowsItsLabelAndStatusWithoutCopy() {
        let text = self.formatter.format(self.state([LookupSection(kind: .combined, provider: .claude, state: .loading)]))
        #expect(text.string.contains("TRANSLATION AND EXPLANATION · CLAUDE") == true)
        #expect(text.string.contains("Looking up…") == true)
        #expect(text.linkedActions.isEmpty == true)
    }

    @Test func combinedSensesPairTranslationAndExplanation() {
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.contains("1\tRendite  finance\n\tDer Ertrag einer Anlage.\n") == true)
        #expect(text.string.contains("2\tErnte  farming\n\tDie Menge, die geerntet wird.\n") == true)
        #expect(text.attributes(of: "Rendite")?[Typography.languageAttribute] as? String == "de")
        #expect(text.attributes(of: "Der Ertrag")?[Typography.languageAttribute] as? String == "de")
        #expect((text.attributes(of: "Rendite")?[.paragraphStyle] as? NSParagraphStyle)?.headIndent == Typography.senseIndent)
        #expect(text.linkedActions == [.copy(section: 0)])
        #expect(text.string.contains("not sure") == false)
    }

    @Test func singleSenseHidesItsLabelAndUncertaintyIsNoted() {
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance], uncertain: true)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.contains("finance") == false)
        #expect(text.string.contains("Claude is not sure about this answer.") == true)
    }

    @Test func translationWithoutExplanationIsOneLine() {
        let sense = Sense(label: "finance", translation: "Rendite", explanation: nil)
        let section = LookupSection(kind: .translation, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.hasSuffix("TRANSLATION · CLAUDE   Copy\n1\tRendite\n") == true)
    }

    @Test func explanationWithoutTranslationStartsOnTheNumberLine() {
        let sense = Sense(label: "finance", translation: nil, explanation: "Der Ertrag einer Anlage.")
        let section = LookupSection(kind: .definition, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.contains("EXPLANATION · CLAUDE") == true)
        #expect(text.string.hasSuffix("1\tDer Ertrag einer Anlage.\n") == true)
    }

    @Test func dictionaryEntryIsShownAsPlainText() {
        let entry = "yield | jiːld |\nverb: produce or provide"
        let section = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry(entry)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.contains("DEFINITION · MACOS DICTIONARY") == true)
        #expect(text.string.hasSuffix(entry + "\n") == true)
        #expect((text.attributes(of: "verb")?[.paragraphStyle] as? NSParagraphStyle)?.usesDefaultHyphenation == true)
    }

    @Test(arguments: [ProviderOutcome.noMatch, .senses([], uncertain: false)])
    func noMatchIsSaidPlainly(outcome: ProviderOutcome) {
        let section = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(outcome))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.hasSuffix("No match.\n") == true)
        #expect(text.linkedActions.isEmpty == true)
    }

    @Test func failureShowsItsMessageAndAction() {
        let sections = [
            LookupSection(kind: .translation, provider: .claude, state: .failed(.rejectedAPIKey)),
            LookupSection(kind: .definition, provider: .claude, state: .failed(.refused))
        ]
        let text = self.formatter.format(self.state(sections))
        #expect(text.string.contains(LookupErrorPresentation.message(for: .rejectedAPIKey)) == true)
        #expect(text.string.contains(LookupErrorPresentation.message(for: .refused)) == true)
        #expect(text.linkedActions == [.openSettings])
    }

    @Test func plainTextOfASectionIsWhatCopyWrites() {
        let senses = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], uncertain: false)))
        #expect(self.formatter.plainText(of: senses) == "Rendite: Der Ertrag einer Anlage.\nErnte: Die Menge, die geerntet wird.")
        let entry = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry("yield: produce")))
        #expect(self.formatter.plainText(of: entry) == "yield: produce")
        #expect(self.formatter.plainText(of: LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.noMatch))) == "")
        #expect(self.formatter.plainText(of: LookupSection(kind: .translation, provider: .claude, state: .loading)) == "")
    }
}
