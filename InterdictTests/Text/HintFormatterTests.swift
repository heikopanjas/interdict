import AppKit
import Testing

@testable import Interdict

@MainActor
struct HintFormatterTests {
    let formatter = HintFormatter(typography: Typography())

    @Test func missingSelectionNeedsNoHint() {
        #expect(self.formatter.format(.noSelection).length == 0)
    }

    @Test(arguments: [LookupHint.manualEntry, .copyFailed, .emptyInput])
    func hintIsAStatusParagraphWithoutActions(hint: LookupHint) {
        let text = self.formatter.format(hint)
        #expect(text.string.hasSuffix("\n") == true)
        #expect(text.string.count > 10)
        #expect(text.linkedActions.isEmpty == true)
        #expect(text.attributes(at: 0, effectiveRange: nil)[.foregroundColor] as? NSColor == .secondaryLabelColor)
    }

    @Test func permissionHintOffersTheAccessibilitySettings() {
        let text = self.formatter.format(.permissionDenied)
        #expect(text.string.contains("Accessibility") == true)
        #expect(text.linkedActions == [.openAccessibilitySettings])
    }

    @Test func unshareableSelectionOffersSettings() {
        let text = self.formatter.format(.unreadableSelection)
        #expect(text.string.contains("does not share its selection") == true)
        #expect(text.linkedActions == [.openSettings])
    }

    @Test func hintsAreDistinct() {
        let hints: [LookupHint] = [.manualEntry, .noSelection, .permissionDenied, .unreadableSelection, .copyFailed, .emptyInput]
        #expect(Set(hints.map { self.formatter.format($0).string }).count == hints.count)
    }
}
