import AppKit
import Testing

@testable import Interdict

@MainActor
struct TypographyTests {
    let typography = Typography()

    @Test(arguments: [
        (TextRole.term, NSColor.labelColor), (.input, .labelColor), (.context, .labelColor), (.sectionLabel, .secondaryLabelColor),
        (.senseNumber, .secondaryLabelColor), (.translation, .labelColor), (.explanation, .labelColor), (.dictionaryEntry, .labelColor),
        (.status, .secondaryLabelColor), (.action, .controlAccentColor)
    ])
    func roleUsesItsSemanticColor(role: TextRole, color: NSColor) {
        #expect(Typography.color(for: role) == color)
        #expect(self.typography.attributes(for: role)[.foregroundColor] as? NSColor == color)
    }

    @Test func attributesCarryFontAndParagraphStyle() {
        let attributes = self.typography.attributes(for: .translation)
        #expect((attributes[.font] as? NSFont)?.pointSize == 17)
        #expect(attributes[.paragraphStyle] is NSParagraphStyle)
        #expect(attributes[Typography.languageAttribute] == nil)
        #expect(attributes[.kern] == nil)
    }

    @Test func sectionLabelsAreTracked() {
        #expect(self.typography.attributes(for: .sectionLabel)[.kern] as? CGFloat == Typography.labelTracking)
    }

    @Test(arguments: Language.allCases)
    func languageIsTagged(language: Language) {
        #expect(self.typography.attributes(for: .explanation, language: language)[Typography.languageAttribute] as? String == language.rawValue)
    }

    @Test(arguments: [TextRole.explanation, .dictionaryEntry])
    func readingTextIsHyphenatedWithOpenLines(role: TextRole) {
        let style = Typography.paragraphStyle(for: role, indented: false, startsSection: false)
        #expect(style.usesDefaultHyphenation == true)
        #expect(style.lineHeightMultiple == Typography.readingLineHeightMultiple)
    }

    @Test func interfaceTextIsNotHyphenated() {
        let style = Typography.paragraphStyle(for: .status, indented: false, startsSection: false)
        #expect(style.usesDefaultHyphenation == false)
        #expect(style.lineHeightMultiple == 0)
        #expect(style.paragraphSpacing == Typography.paragraphSpacing)
        #expect(style.paragraphSpacingBefore == 0)
        #expect(style.headIndent == 0)
    }

    @Test func indentedParagraphsHangTheSenseNumber() {
        let style = Typography.paragraphStyle(for: .translation, indented: true, startsSection: false)
        #expect(style.headIndent == Typography.senseIndent)
        #expect(style.firstLineHeadIndent == 0)
        #expect(style.tabStops.map(\.location) == [Typography.senseIndent])
    }

    @Test func sectionsStartWithSpaceBefore() {
        #expect(
            Typography.paragraphStyle(for: .sectionLabel, indented: false, startsSection: true).paragraphSpacingBefore == Typography.sectionSpacing
        )
    }
}
