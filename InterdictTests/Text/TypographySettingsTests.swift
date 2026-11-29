import AppKit
import CoreText
import Testing

@testable import Interdict

struct TypographySettingsTests {
    @Test func standardSettingsKeepTheDesignedLook() {
        let standard = TypographySettings.standard
        #expect(standard.readingFont == .newYork)
        #expect(standard.translationWeight == .medium)
        #expect(standard.textSize == .medium)
        #expect(standard.numberStyle == .lining)
        #expect(standard.lineSpacing == .normal)
        #expect(standard.paragraphSpacing == .normal)
        #expect(standard.characterSpacing == .normal)
        #expect(standard.alignment == .left)
        #expect(standard.hyphenation == true)
        #expect(standard.ligatures == true)
    }

    @Test func readingFontsNameTheirFamilies() {
        #expect(
            ReadingFont.allCases.map(\.displayName) == [
                "New York", "Georgia", "Iowan Old Style", "Charter", "Palatino", "Baskerville", "Hoefler Text", "SF Pro"
            ])
        #expect(
            ReadingFont.allCases.map(\.familyName) == [
                nil, "Georgia", "Iowan Old Style", "Charter", "Palatino", "Baskerville", "Hoefler Text", nil
            ])
        #expect(ReadingFont.newYork.systemDesign == .serif)
        #expect(ReadingFont.sanFrancisco.systemDesign == .default)
        #expect(ReadingFont.allCases.map(\.rawValue).contains("iowan-old-style") == true)
    }

    @Test func choicesHaveNamesAndValues() {
        #expect(TranslationWeight.allCases.map(\.displayName) == ["Regular", "Medium", "Semibold", "Bold"])
        #expect(TranslationWeight.allCases.map(\.weight) == [.regular, .medium, .semibold, .bold])
        #expect(TextSize.allCases.map(\.displayName) == ["Small", "Medium", "Large", "Extra Large"])
        #expect(TextSize.allCases.map(\.scale) == [0.85, 1, 1.15, 1.3])
        #expect(NumberStyle.allCases.map(\.displayName) == ["Lining", "Old-Style"])
        #expect(NumberStyle.allCases.map(\.selector) == [kUpperCaseNumbersSelector, kLowerCaseNumbersSelector])
        #expect(LineSpacing.allCases.map(\.displayName) == ["Compact", "Normal", "Relaxed", "Loose"])
        #expect(LineSpacing.allCases.map(\.lineHeightMultiple) == [1.1, 1.3, 1.45, 1.6])
        #expect(ParagraphSpacingLevel.allCases.map(\.displayName) == ["Compact", "Normal", "Relaxed"])
        #expect(ParagraphSpacingLevel.allCases.map(\.factor) == [0.6, 1, 1.5])
        #expect(CharacterSpacing.allCases.map(\.displayName) == ["Tight", "Normal", "Loose", "Wide"])
        #expect(CharacterSpacing.allCases.map(\.em) == [-0.01, 0, 0.02, 0.05])
        #expect(ReadingAlignment.allCases.map(\.displayName) == ["Left", "Justified"])
        #expect(ReadingAlignment.allCases.map(\.textAlignment) == [.natural, .justified])
    }
}
