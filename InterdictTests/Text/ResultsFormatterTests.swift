import AppKit
import Testing

@testable import Interdict

@MainActor
struct ResultsFormatterTests {
    /// The last line of every answer with a reliability of 90, formatted for the current locale.
    static let reliability90 = ResultsFormatter.reliabilityText(90, provider: .claude).uppercased(with: .current) + "\n"

    let formatter = ResultsFormatter(typography: Typography())
    static let finance = Sense(label: "finance", translation: "Rendite", explanation: "Der Ertrag einer Anlage.")
    static let farming = Sense(label: "farming", translation: "Ernte", explanation: "Die Menge, die geerntet wird.")
    static let passageText = "One two three four five six seven eight nine"

    func state(_ sections: [LookupSection], request: LookupRequest = .testing()) -> LookupState {
        return LookupState(request: request, sections: sections)
    }

    func style(_ text: NSAttributedString, _ fragment: String) throws -> NSParagraphStyle {
        return try #require(text.attributes(of: fragment)?[.paragraphStyle] as? NSParagraphStyle)
    }

    @Test func termGroupsEachTranslationWithItsDefinition() {
        let section = LookupSection(provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], reliability: 90)))
        let text = self.formatter.format(self.state([section]))
        #expect(
            text.string
                == "TRANSLATION AND DEFINITION  •  COPY\n1\tRendite  finance\n\tDer Ertrag einer Anlage.\n"
                + "2\tErnte  farming\n\tDie Menge, die geerntet wird.\n" + Self.reliability90)
        #expect(text.linkedActions == [.copy(section: 0, part: .all)])
        #expect(text.attributes(of: "Rendite")?[Typography.languageAttribute] as? String == "de")
        #expect(text.attributes(of: "Der Ertrag")?[Typography.languageAttribute] as? String == "de")
    }

    @Test func termWithDefinitionOnlyStartsOnTheNumberLine() {
        let sense = Sense(label: "finance", translation: nil, explanation: "Der Ertrag einer Anlage.")
        let section = LookupSection(provider: .claude, state: .loaded(.senses([sense], reliability: 90)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "TRANSLATION AND DEFINITION  •  COPY\n1\tDer Ertrag einer Anlage.\n" + Self.reliability90)
    }

    @Test func passageShowsTheSummaryBeforeTheTranslation() {
        let sense = Sense(label: "passage", translation: "Erster Absatz.\n\n  Zweiter Absatz.\n", explanation: "Kurz gesagt.")
        let section = LookupSection(provider: .claude, state: .loaded(.senses([sense], reliability: 90)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\nKurz gesagt.\nTRANSLATION  •  COPY\nErster Absatz.\nZweiter Absatz.\n" + Self.reliability90)
        #expect(text.linkedActions == [.copy(section: 0, part: .definitions), .copy(section: 0, part: .translations)])
    }

    @Test func arrivingAnswersHaveNoCopyLinksAndNoReliability() {
        let started = Sense(label: "farming", translation: "Ern", explanation: nil)
        let term = self.formatter.format(self.state([LookupSection(provider: .claude, state: .streaming([Self.finance, started]))]))
        #expect(term.string == "TRANSLATION AND DEFINITION\n1\tRendite  finance\n\tDer Ertrag einer Anlage.\n2\tErn  farming\n")
        #expect(term.linkedActions.isEmpty == true)

        let summary = LookupSection(provider: .claude, state: .streaming([Sense(label: "passage", translation: nil, explanation: "Kurz ge")]))
        let passage = self.formatter.format(self.state([summary], request: .testing(text: Self.passageText)))
        #expect(passage.string == "SUMMARY\nKurz ge\n")
        #expect(self.formatter.plainText(of: summary, part: .all).isEmpty == true)
    }

    @Test func passageWithoutTranslationShowsOnlyItsSummary() {
        let sense = Sense(label: "passage", translation: nil, explanation: "Kurz.")
        let section = LookupSection(provider: .claude, state: .loaded(.senses([sense], reliability: 90)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\nKurz.\n" + Self.reliability90)
    }

    @Test func passageTranslationReadsLikeTheSummaryWhileTermTranslationsStandOut() {
        let sense = Sense(label: "passage", translation: "Der übersetzte Absatz.", explanation: "Kurz gesagt.")
        let passage = LookupSection(provider: .claude, state: .loaded(.senses([sense], reliability: 90)))
        let passageText = self.formatter.format(self.state([passage], request: .testing(text: Self.passageText)))
        let summaryFont = passageText.attributes(of: "Kurz gesagt.")?[.font] as? NSFont
        #expect(passageText.attributes(of: "Der übersetzte Absatz.")?[.font] as? NSFont == summaryFont)
        #expect(passageText.attributes(of: "Der übersetzte Absatz.")?[Typography.languageAttribute] as? String == "de")

        let term = LookupSection(provider: .claude, state: .loaded(.senses([Self.finance], reliability: 90)))
        let termText = self.formatter.format(self.state([term]))
        #expect((termText.attributes(of: "Rendite")?[.font] as? NSFont)?.pointSize == 17)
    }

    @Test func singleTermSenseIsNumberedLikeBefore() throws {
        let section = LookupSection(provider: .claude, state: .loaded(.senses([Self.finance], reliability: 90)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "TRANSLATION AND DEFINITION  •  COPY\n1\tRendite\n\tDer Ertrag einer Anlage.\n" + Self.reliability90)
        #expect(try self.style(text, "Rendite").headIndent == Typography.senseIndent)
    }

    @Test func numberedPassageSensesKeepTheirLabels() {
        let senses = [
            Sense(label: "first", translation: "Eins.", explanation: "A."), Sense(label: "second", translation: "Zwei.", explanation: "B.")
        ]
        let section = LookupSection(provider: .claude, state: .loaded(.senses(senses, reliability: 90)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\n1\tA.\n2\tB.\nTRANSLATION  •  COPY\n1\tEins.  first\n2\tZwei.  second\n" + Self.reliability90)
    }

    @Test func sensesStandApartWhileEachTranslationStaysWithItsDefinition() throws {
        let section = LookupSection(provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], reliability: 40)))
        let text = self.formatter.format(self.state([section]))
        #expect(try self.style(text, "TRANSLATION AND DEFINITION").paragraphSpacingBefore == 0)
        #expect((text.attributes(of: "TRANSLATION AND DEFINITION")?[.font] as? NSFont)?.pointSize == 10)
        #expect(try self.style(text, "Rendite").paragraphSpacing == Typography.withinSenseSpacing)
        #expect(try self.style(text, "Der Ertrag").paragraphSpacingBefore == 0)
        #expect(try self.style(text, "Ernte").paragraphSpacingBefore == Typography.senseSpacing)
        #expect(
            try self.style(text, ResultsFormatter.reliabilityText(40, provider: .claude).uppercased(with: .current)).paragraphSpacingBefore
                == Typography.senseSpacing)
    }

    @Test func reliabilityNamesTheScoreAndWhoEstimatedIt() {
        let percent = (0.85).formatted(.percent)
        #expect(ResultsFormatter.reliabilityText(85, provider: .openAI) == "Reliability \(percent), as estimated by OpenAI")
        let section = LookupSection(provider: .openAI, state: .loaded(.senses([Self.finance], reliability: 30)))
        let text = self.formatter.format(self.state([section]))
        let line = ResultsFormatter.reliabilityText(30, provider: .openAI).uppercased(with: .current)
        #expect(text.string.hasSuffix(line + "\n") == true)
        #expect(line.hasPrefix("RELIABILITY ") == true)
        #expect(line.hasSuffix(", AS ESTIMATED BY OPENAI") == true)
        let attributes = text.attributes(of: line)
        #expect((attributes?[.font] as? NSFont)?.pointSize == 10)
        #expect(attributes?[.foregroundColor] as? NSColor == .secondaryLabelColor)
        #expect(attributes?[.kern] as? CGFloat == Typography.labelTracking)
        #expect(attributes?[.font] as? NSFont == text.attributes(of: "COPY")?[.font] as? NSFont)
        #expect(text.string.contains("not sure") == false)
    }

    @Test func passageBlocksAreSeparatedByLabelSpace() throws {
        let sense = Sense(label: "passage", translation: "Der Text.", explanation: "Kurz.")
        let section = LookupSection(provider: .claude, state: .loaded(.senses([sense], reliability: 90)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(try self.style(text, "SUMMARY").paragraphSpacingBefore == 0)
        #expect(try self.style(text, "TRANSLATION").paragraphSpacingBefore == Typography.sectionSpacing)
        #expect(try self.style(text, "Der Text.").headIndent == 0)
    }

    @Test func copyLinkIsAsSmallAsTheLabelWhileOtherActionsStayReadable() {
        let loaded = self.formatter.format(
            self.state([LookupSection(provider: .claude, state: .loaded(.senses([Self.finance], reliability: 90)))]))
        #expect((loaded.attributes(of: "COPY")?[.font] as? NSFont)?.pointSize == 10)
        #expect(loaded.attributes(of: "COPY")?[.foregroundColor] as? NSColor == .controlAccentColor)
        #expect(loaded.attributes(of: "COPY")?[.kern] as? CGFloat == Typography.labelTracking)
        #expect(loaded.attributes(of: "•")?[.foregroundColor] as? NSColor == .secondaryLabelColor)
        let failed = self.formatter.format(self.state([LookupSection(provider: .claude, state: .failed(.networkUnavailable))]))
        #expect((failed.attributes(of: "Try Again")?[.font] as? NSFont)?.pointSize == 13)
    }

    @Test(arguments: [(TextKind.term, "TRANSLATION AND DEFINITION"), (.passage, "SUMMARY AND TRANSLATION")])
    func loadingSectionsShowTheirTitle(textKind: TextKind, title: String) {
        let request = LookupRequest.testing(text: (textKind == .term) ? "yield" : Self.passageText)
        let text = self.formatter.format(self.state([LookupSection(provider: .claude, state: .loading)], request: request))
        #expect(text.string == title + "\nLooking up…\n")
        #expect(text.linkedActions.isEmpty == true)
    }

    @Test(arguments: [ProviderOutcome.noMatch, .senses([], reliability: 90)])
    func noMatchIsSaidPlainly(outcome: ProviderOutcome) {
        let section = LookupSection(provider: .claude, state: .loaded(outcome))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "TRANSLATION AND DEFINITION\nNo match.\n")
    }

    @Test func failureShowsItsMessageAndAction() {
        let text = self.formatter.format(self.state([LookupSection(provider: .openAI, state: .failed(.rejectedAPIKey))]))
        #expect(text.string.contains(LookupErrorPresentation.message(for: .rejectedAPIKey, provider: .openAI)) == true)
        #expect(text.string.contains("OpenAI rejected the API key.") == true)
        #expect(text.linkedActions == [.openSettings])
    }

    @Test func plainTextOfAPartIsWhatCopyWrites() {
        let senses = LookupSection(provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], reliability: 90)))
        #expect(self.formatter.plainText(of: senses, part: .all) == "Rendite: Der Ertrag einer Anlage.\nErnte: Die Menge, die geerntet wird.")
        #expect(self.formatter.plainText(of: senses, part: .translations) == "Rendite\nErnte")
        #expect(self.formatter.plainText(of: senses, part: .definitions) == "Der Ertrag einer Anlage.\nDie Menge, die geerntet wird.")
        #expect(self.formatter.plainText(of: LookupSection(provider: .claude, state: .loaded(.noMatch)), part: .all) == "")
        #expect(self.formatter.plainText(of: LookupSection(provider: .claude, state: .loading), part: .all) == "")
    }

    @Test func paragraphsAreIndentedOnlyInNumberedLists() {
        #expect(ResultsFormatter.paragraphs(of: "A.\n\n  B.\n", indented: true) == "A.\n\tB.")
        #expect(ResultsFormatter.paragraphs(of: "A.\n\n  B.\n", indented: false) == "A.\nB.")
    }
}
