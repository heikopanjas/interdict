import ApplicationServices
import Foundation
import Testing

@testable import Interdict

struct AccessibilitySelectionSourceTests {
    let fake = AccessibilityFake()

    var source: AccessibilitySelectionSource {
        return AccessibilitySelectionSource(api: self.fake.api)
    }

    @Test func selectedTextIsReturnedAsIs() async {
        self.fake.selectedValue = "  Bond Yield " as CFString
        #expect(await self.source.captureSelection() == .text("  Bond Yield "))
        #expect(self.fake.requestedAttributes == [kAXFocusedUIElementAttribute, kAXSelectedTextAttribute])
        #expect(self.fake.timeouts == [AccessibilitySelectionSource.messagingTimeout])
        #expect(self.fake.trustOptions.count == 1)
        #expect(self.fake.trustOptions.first == .some(nil))
    }

    @Test func untrustedAppReadsNothing() {
        self.fake.isTrusted = false
        #expect(self.source.readSelection() == .permissionDenied)
        #expect(self.fake.requestedAttributes.isEmpty == true)
    }

    @Test(arguments: [(AXError.noValue, SelectionResult.noSelection), (.apiDisabled, .permissionDenied), (.cannotComplete, .unreadable)])
    func focusErrorsAreMapped(error: AXError, result: SelectionResult) {
        self.fake.focusError = error
        #expect(self.source.readSelection() == result)
    }

    @Test(arguments: [(AXError.attributeUnsupported, SelectionResult.unreadable), (.noValue, .noSelection)])
    func selectionErrorsAreMapped(error: AXError, result: SelectionResult) {
        self.fake.selectionError = error
        #expect(self.source.readSelection() == result)
    }

    @Test func missingFocusedElementIsUnreadable() {
        self.fake.focusedValue = nil
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func focusedValueThatIsNotAnElementIsUnreadable() {
        self.fake.focusedValue = "not an element" as CFString
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func selectionThatIsNotTextIsUnreadable() {
        self.fake.selectedValue = 42 as CFNumber
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test(arguments: ["", "  \n "])
    func emptySelectionIsNoSelection(text: String) {
        self.fake.selectedValue = text as CFString
        #expect(self.source.readSelection() == .noSelection)
    }
}
