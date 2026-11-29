import AppKit
import Testing

@testable import Interdict

@MainActor
struct TypographyTests {
    let typography = Typography()

    @Test(arguments: [
        (TextRole.input, NSColor.labelColor), (.sectionLabel, .secondaryLabelColor),
        (.senseNumber, .secondaryLabelColor), (.translation, .labelColor), (.explanation, .labelColor),
        (.status, .secondaryLabelColor), (.action, .controlAccentColor), (.labelAction, .controlAccentColor)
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

    @Test(arguments: [TextRole.explanation])
    func readingTextIsHyphenatedWithOpenLines(role: TextRole) {
        let style = self.typography.paragraphStyle(for: role, indented: false, spacing: .regular)
        #expect(style.hyphenationFactor == 1)
        #expect(style.lineHeightMultiple == LineSpacing.normal.lineHeightMultiple)
    }

    @Test func interfaceTextIsNotHyphenated() {
        let style = self.typography.paragraphStyle(for: .status, indented: false, spacing: .regular)
        #expect(style.hyphenationFactor == 0)
        #expect(style.lineHeightMultiple == 0)
        #expect(style.paragraphSpacing == Typography.paragraphSpacing)
        #expect(style.paragraphSpacingBefore == 0)
        #expect(style.headIndent == 0)
    }

    @Test func indentedParagraphsHangTheSenseNumber() {
        let style = self.typography.paragraphStyle(for: .translation, indented: true, spacing: .regular)
        #expect(style.headIndent == Typography.senseIndent)
        #expect(style.firstLineHeadIndent == 0)
        #expect(style.tabStops.map(\.location) == [Typography.senseIndent])
    }

    @Test func sectionsStartWithSpaceBefore() {
        #expect(
            self.typography.paragraphStyle(for: .sectionLabel, indented: false, spacing: .section).paragraphSpacingBefore
                == Typography.sectionSpacing
        )
    }

    static func typography(_ change: (inout TypographySettings) -> Void) -> Typography {
        var settings = TypographySettings()
        change(&settings)
        return Typography(settings: settings)
    }

    @Test func lineSpacingAndHyphenationShapeDefinitions() {
        let typography = Self.typography {
            $0.lineSpacing = .loose
            $0.hyphenation = false
        }
        let style = typography.paragraphStyle(for: .explanation, indented: false, spacing: .regular)
        #expect(style.lineHeightMultiple == 1.6)
        #expect(style.hyphenationFactor == 0)
    }

    @Test func alignmentAppliesToTranslationsAndExplanationsOnly() {
        let typography = Self.typography { $0.alignment = .justified }
        #expect(typography.paragraphStyle(for: .translation, indented: true, spacing: .regular).alignment == .justified)
        #expect(typography.paragraphStyle(for: .explanation, indented: true, spacing: .regular).alignment == .justified)
        #expect(typography.paragraphStyle(for: .status, indented: false, spacing: .regular).alignment == .natural)
        #expect(self.typography.paragraphStyle(for: .translation, indented: false, spacing: .regular).alignment == .natural)
    }

    @Test func paragraphSpacingScalesEverySpace() {
        let style = Self.typography { $0.paragraphSpacing = .relaxed }.paragraphStyle(for: .sectionLabel, indented: false, spacing: .section)
        #expect(style.paragraphSpacingBefore == Typography.sectionSpacing * 1.5)
        #expect(style.paragraphSpacing == Typography.paragraphSpacing * 1.5)
    }

    @Test func characterSpacingTracksReadingTextOnly() throws {
        let typography = Self.typography { $0.characterSpacing = .wide }
        let attributes = typography.attributes(for: .explanation)
        let font = try #require(attributes[.font] as? NSFont)
        #expect(attributes[.kern] as? CGFloat == 0.05 * font.pointSize)
        #expect(typography.attributes(for: .status)[.kern] == nil)
        #expect(typography.attributes(for: .sectionLabel)[.kern] as? CGFloat == Typography.labelTracking)
    }

    @Test func ligaturesFollowTheSettingInReadingText() {
        #expect(self.typography.attributes(for: .translation)[.ligature] as? Int == 1)
        #expect(Self.typography { $0.ligatures = false }.attributes(for: .input)[.ligature] as? Int == 0)
        #expect(self.typography.attributes(for: .action)[.ligature] == nil)
    }

    @Test func typographyUsesTheProvidedFonts() {
        let fonts = SystemFontProvider(settings: TypographySettings())
        let typography = Typography(fonts: fonts)
        #expect(typography.fonts.font(for: .input) == fonts.font(for: .input))
        #expect(Typography.isReading(.input) == true)
        #expect(Typography.isReading(.sectionLabel) == false)
    }
}
