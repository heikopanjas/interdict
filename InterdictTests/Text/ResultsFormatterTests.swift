import AppKit
import Testing

@testable import Interdict

@MainActor
struct ResultsFormatterTests {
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
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(
            text.string
                == "TRANSLATION AND DEFINITION  •  COPY\n1\tRendite  finance\n\tDer Ertrag einer Anlage.\n"
                + "2\tErnte  farming\n\tDie Menge, die geerntet wird.\n")
        #expect(text.linkedActions == [.copy(section: 0, part: .all)])
        #expect(text.attributes(of: "Rendite")?[Typography.languageAttribute] as? String == "de")
        #expect(text.attributes(of: "Der Ertrag")?[Typography.languageAttribute] as? String == "de")
    }

    @Test func termWithDefinitionOnlyStartsOnTheNumberLine() {
        let sense = Sense(label: "finance", translation: nil, explanation: "Der Ertrag einer Anlage.")
        let section = LookupSection(kind: .definition, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "DEFINITION  •  COPY\n1\tDer Ertrag einer Anlage.\n")
    }

    @Test func passageShowsTheSummaryBeforeTheTranslation() {
        let sense = Sense(label: "passage", translation: "Erster Absatz.\n\n  Zweiter Absatz.\n", explanation: "Kurz gesagt.")
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\nKurz gesagt.\nTRANSLATION  •  COPY\nErster Absatz.\nZweiter Absatz.\n")
        #expect(text.linkedActions == [.copy(section: 0, part: .definitions), .copy(section: 0, part: .translations)])
    }

    @Test func passageTranslationReadsLikeTheSummaryWhileTermTranslationsStandOut() {
        let sense = Sense(label: "passage", translation: "Der übersetzte Absatz.", explanation: "Kurz gesagt.")
        let passage = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let passageText = self.formatter.format(self.state([passage], request: .testing(text: Self.passageText)))
        let summaryFont = passageText.attributes(of: "Kurz gesagt.")?[.font] as? NSFont
        #expect(passageText.attributes(of: "Der übersetzte Absatz.")?[.font] as? NSFont == summaryFont)
        #expect(passageText.attributes(of: "Der übersetzte Absatz.")?[Typography.languageAttribute] as? String == "de")

        let term = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance], uncertain: false)))
        let termText = self.formatter.format(self.state([term]))
        #expect((termText.attributes(of: "Rendite")?[.font] as? NSFont)?.pointSize == 17)
    }

    @Test func singleTermSenseIsNumberedLikeBefore() throws {
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance], uncertain: false)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "TRANSLATION AND DEFINITION  •  COPY\n1\tRendite\n\tDer Ertrag einer Anlage.\n")
        #expect(try self.style(text, "Rendite").headIndent == Typography.senseIndent)
    }

    @Test func numberedPassageSensesKeepTheirLabels() {
        let senses = [
            Sense(label: "first", translation: "Eins.", explanation: "A."), Sense(label: "second", translation: "Zwei.", explanation: "B.")
        ]
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses(senses, uncertain: false)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\n1\tA.\n2\tB.\nTRANSLATION  •  COPY\n1\tEins.  first\n2\tZwei.  second\n")
    }

    @Test func sensesStandApartWhileEachTranslationStaysWithItsDefinition() throws {
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], uncertain: true)))
        let text = self.formatter.format(self.state([section]))
        #expect(try self.style(text, "TRANSLATION AND DEFINITION").paragraphSpacingBefore == 0)
        #expect((text.attributes(of: "TRANSLATION AND DEFINITION")?[.font] as? NSFont)?.pointSize == 10)
        #expect(try self.style(text, "Rendite").paragraphSpacing == Typography.withinSenseSpacing)
        #expect(try self.style(text, "Der Ertrag").paragraphSpacingBefore == 0)
        #expect(try self.style(text, "Ernte").paragraphSpacingBefore == Typography.senseSpacing)
        #expect(try self.style(text, "Claude is not sure").paragraphSpacingBefore == Typography.senseSpacing)
    }

    @Test func passageBlocksAreSeparatedByLabelSpace() throws {
        let sense = Sense(label: "passage", translation: "Der Text.", explanation: "Kurz.")
        let section = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([sense], uncertain: false)))
        let text = self.formatter.format(self.state([section], request: .testing(text: Self.passageText)))
        #expect(try self.style(text, "SUMMARY").paragraphSpacingBefore == 0)
        #expect(try self.style(text, "TRANSLATION").paragraphSpacingBefore == Typography.sectionSpacing)
        #expect(try self.style(text, "Der Text.").headIndent == 0)
    }

    @Test func copyLinkIsAsSmallAsTheLabelWhileOtherActionsStayReadable() {
        let sections = [
            LookupSection(kind: .translation, provider: .claude, state: .loaded(.senses([Self.finance], uncertain: false))),
            LookupSection(kind: .definition, provider: .claude, state: .failed(.networkUnavailable))
        ]
        let text = self.formatter.format(self.state(sections))
        #expect((text.attributes(of: "COPY")?[.font] as? NSFont)?.pointSize == 10)
        #expect(text.attributes(of: "COPY")?[.foregroundColor] as? NSColor == .controlAccentColor)
        #expect(text.attributes(of: "COPY")?[.kern] as? CGFloat == Typography.labelTracking)
        #expect(text.attributes(of: "•")?[.foregroundColor] as? NSColor == .secondaryLabelColor)
        #expect((text.attributes(of: "Try Again")?[.font] as? NSFont)?.pointSize == 13)
    }

    @Test func separateProvidersShowTranslationThenDefinitionForTerms() {
        let sections = [
            LookupSection(
                kind: .translation, provider: .claude,
                state: .loaded(.senses([Sense(label: "finance", translation: "Rendite", explanation: nil)], uncertain: false))),
            LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry("yield | noun | the return")))
        ]
        let text = self.formatter.format(self.state(sections))
        #expect(text.string == "TRANSLATION  •  COPY\n1\tRendite\nDEFINITION  •  COPY\nyield | noun | the return\n")
        #expect(text.linkedActions == [.copy(section: 0, part: .all), .copy(section: 1, part: .all)])
    }

    @Test func separateProvidersShowTheSummaryFirstForPassages() {
        let sections = [
            LookupSection(kind: .translation, provider: .claude, state: .loading),
            LookupSection(
                kind: .definition, provider: .claude,
                state: .loaded(.senses([Sense(label: "passage", translation: nil, explanation: "Kurz.")], uncertain: false)))
        ]
        let text = self.formatter.format(self.state(sections, request: .testing(text: Self.passageText)))
        #expect(text.string == "SUMMARY  •  COPY\nKurz.\nTRANSLATION\nLooking up…\n")
    }

    @Test(arguments: [
        (SectionKind.combined, ProviderID.claude, TextKind.term, "TRANSLATION AND DEFINITION"),
        (.combined, .claude, .passage, "SUMMARY AND TRANSLATION"),
        (.definition, .claude, .term, "DEFINITION"), (.definition, .claude, .passage, "SUMMARY"),
        (.definition, .macOSDictionary, .passage, "DEFINITION"),
        (.translation, .claude, .passage, "TRANSLATION")
    ])
    func loadingSectionsShowTheirTitle(kind: SectionKind, provider: ProviderID, textKind: TextKind, title: String) {
        let request = LookupRequest.testing(text: (textKind == .term) ? "yield" : Self.passageText)
        let text = self.formatter.format(self.state([LookupSection(kind: kind, provider: provider, state: .loading)], request: request))
        #expect(text.string == title + "\nLooking up…\n")
        #expect(text.linkedActions.isEmpty == true)
    }

    @Test(arguments: [ProviderOutcome.noMatch, .senses([], uncertain: false)])
    func noMatchIsSaidPlainly(outcome: ProviderOutcome) {
        let section = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(outcome))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string == "DEFINITION\nNo match.\n")
    }

    @Test func dictionaryEntryIsShownAsPlainText() throws {
        let entry = "yield | jiːld |\nverb: produce or provide"
        let section = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry(entry)))
        let text = self.formatter.format(self.state([section]))
        #expect(text.string.hasSuffix(entry + "\n") == true)
        #expect(try self.style(text, "verb").usesDefaultHyphenation == true)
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

    @Test func plainTextOfAPartIsWhatCopyWrites() {
        let senses = LookupSection(kind: .combined, provider: .claude, state: .loaded(.senses([Self.finance, Self.farming], uncertain: false)))
        #expect(self.formatter.plainText(of: senses, part: .all) == "Rendite: Der Ertrag einer Anlage.\nErnte: Die Menge, die geerntet wird.")
        #expect(self.formatter.plainText(of: senses, part: .translations) == "Rendite\nErnte")
        #expect(self.formatter.plainText(of: senses, part: .definitions) == "Der Ertrag einer Anlage.\nDie Menge, die geerntet wird.")
        let entry = LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry("yield: produce")))
        #expect(self.formatter.plainText(of: entry, part: .all) == "yield: produce")
        #expect(
            self.formatter.plainText(of: LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.noMatch)), part: .all) == "")
        #expect(self.formatter.plainText(of: LookupSection(kind: .translation, provider: .claude, state: .loading), part: .all) == "")
    }

    @Test func paragraphsAreIndentedOnlyInNumberedLists() {
        #expect(ResultsFormatter.paragraphs(of: "A.\n\n  B.\n", indented: true) == "A.\n\tB.")
        #expect(ResultsFormatter.paragraphs(of: "A.\n\n  B.\n", indented: false) == "A.\nB.")
    }
}
