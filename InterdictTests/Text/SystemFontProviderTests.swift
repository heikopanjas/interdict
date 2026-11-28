import AppKit
import Testing

@testable import Interdict

@MainActor
struct SystemFontProviderTests {
    nonisolated static let sizes: [(TextRole, CGFloat, Bool)] = [
        (.term, 22, true), (.input, 20, true), (.context, 13, false), (.sectionLabel, 11, false), (.senseNumber, 13, false),
        (.translation, 17, true), (.explanation, 15, true), (.dictionaryEntry, 15, true), (.status, 13, false), (.action, 13, false)
    ]

    @Test(arguments: Self.sizes)
    func roleHasItsSizeAndDesign(role: TextRole, size: CGFloat, isSerif: Bool) {
        let font = SystemFontProvider().font(for: role)
        let systemFamily = NSFont.systemFont(ofSize: size).familyName
        #expect(font.pointSize == size)
        #expect((font.familyName != systemFamily) == isSerif)
    }

    @Test func missingSerifDesignFallsBackToTheSystemFont() {
        let provider = SystemFontProvider { _ in
            return nil
        }
        #expect(provider.font(for: .term).familyName == NSFont.systemFont(ofSize: 22).familyName)
    }

    @Test func unavailableSerifFontFallsBackToTheSystemFont() {
        let provider = SystemFontProvider { _ in
            return NSFontDescriptor(fontAttributes: [.name: "Interdict-Missing-Font"])
        }
        #expect(provider.font(for: .translation).familyName == NSFont.systemFont(ofSize: 17).familyName)
    }

    @Test func everyRoleHasASize() {
        #expect(Set(Self.sizes.map { "\($0.0)" }) == Set(TextRole.allCases.map { "\($0)" }))
    }
}
