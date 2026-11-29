import AppKit
import Testing

@testable import Interdict

@MainActor
struct SystemFontProviderTests {
    nonisolated static let sizes: [(TextRole, CGFloat, Bool)] = [
        (.input, 20, true), (.sectionLabel, 10, false), (.senseNumber, 13, false),
        (.translation, 17, true), (.explanation, 15, true), (.status, 13, false), (.action, 13, false),
        (.labelAction, 10, false)
    ]

    @Test(arguments: Self.sizes)
    func roleHasItsSizeAndDesign(role: TextRole, size: CGFloat, isSerif: Bool) {
        let font = SystemFontProvider().font(for: role)
        let systemFamily = NSFont.systemFont(ofSize: size).familyName
        #expect(font.pointSize == size)
        #expect((font.familyName != systemFamily) == isSerif)
    }

    @Test func missingSerifDesignFallsBackToTheSystemFont() {
        let provider = SystemFontProvider { _, _ in
            return nil
        }
        #expect(provider.font(for: .input).familyName == NSFont.systemFont(ofSize: 20).familyName)
    }

    @Test func unavailableSerifFontFallsBackToTheSystemFont() {
        let provider = SystemFontProvider { _, _ in
            return NSFontDescriptor(fontAttributes: [.name: "Interdict-Missing-Font"])
        }
        #expect(provider.font(for: .translation).familyName == NSFont.systemFont(ofSize: 17).familyName)
    }

    static func provider(_ change: (inout TypographySettings) -> Void) -> SystemFontProvider {
        var settings = TypographySettings()
        change(&settings)
        return SystemFontProvider(settings: settings)
    }

    @Test(arguments: Self.sizes)
    func textSizeScalesEveryRole(role: TextRole, size: CGFloat, isSerif: Bool) {
        #expect(Self.provider { $0.textSize = .extraLarge }.font(for: role).pointSize == size * 1.3)
    }

    @Test func readingFontSetsReadingTextOnly() {
        let georgia = Self.provider { $0.readingFont = .georgia }
        #expect(georgia.font(for: .explanation).familyName == "Georgia")
        #expect(georgia.font(for: .input).familyName == "Georgia")
        #expect(georgia.font(for: .status).familyName == NSFont.systemFont(ofSize: 13).familyName)
        let sans = Self.provider { $0.readingFont = .sanFrancisco }
        #expect(sans.font(for: .translation).familyName == NSFont.systemFont(ofSize: 17).familyName)
    }

    @Test func translationWeightSetsTheTranslation() {
        let bold = Self.provider { $0.translationWeight = .bold }.font(for: .translation)
        let regular = Self.provider { $0.translationWeight = .regular }.font(for: .translation)
        #expect(bold.fontDescriptor.symbolicTraits.contains(.bold) == true)
        #expect(regular.fontDescriptor.symbolicTraits.contains(.bold) == false)
    }

    @Test func figureStyleChangesTheFigures() {
        func width(_ style: NumberStyle) -> CGFloat {
            let font = Self.provider { $0.numberStyle = style }.font(for: .explanation)
            return NSAttributedString(string: "2024", attributes: [.font: font]).size().width
        }
        // New York has both figure styles, and its old-style figures set wider than its lining figures.
        #expect(width(.oldStyle) != width(.lining))
    }

    @Test func everyRoleHasASize() {
        #expect(Set(Self.sizes.map { "\($0.0)" }) == Set(TextRole.allCases.map { "\($0)" }))
    }
}
