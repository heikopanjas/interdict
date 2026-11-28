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

    @Test(arguments: [AXError.attributeUnsupported, .noValue])
    func missingSelectedTextWithoutRangeIsUnreadable(error: AXError) {
        self.fake.selectionError = error
        #expect(self.source.readSelection() == .unreadable)
        #expect(self.fake.requestedAttributes.last == kAXSelectedTextRangeAttribute)
    }

    @Test(arguments: [(AXError.cannotComplete, SelectionResult.unreadable), (.apiDisabled, .permissionDenied)])
    func otherSelectionErrorsSkipTheRange(error: AXError, result: SelectionResult) {
        self.fake.selectionError = error
        #expect(self.source.readSelection() == result)
        #expect(self.fake.requestedAttributes.contains(kAXSelectedTextRangeAttribute) == false)
    }

    @Test func missingFocusedElementIsUnreadable() {
        self.fake.focusedValue = nil
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func focusedValueThatIsNotAnElementIsUnreadable() {
        self.fake.focusedValue = "not an element" as CFString
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test(arguments: ["", "  \n "])
    func emptySelectionWithAnEmptyRangeIsNoSelection(text: String) {
        self.fake.selectedValue = text as CFString
        self.fake.reportRange(length: 0)
        #expect(self.source.readSelection() == .noSelection)
    }

    @Test func selectionThatIsNotTextFallsBackToTheRange() {
        self.fake.selectedValue = 42 as CFNumber
        self.fake.reportRange(length: 5)
        self.fake.stringForRangeValue = "yield" as CFString
        #expect(self.source.readSelection() == .text("yield"))
        #expect(self.fake.requestedAttributes.last == kAXStringForRangeParameterizedAttribute)
    }

    @Test func rangeOnlyAppsShareTheirSelection() {
        self.fake.selectionError = .noValue
        self.fake.reportRange(length: 4)
        self.fake.stringForRangeValue = "bond" as CFString
        #expect(self.source.readSelection() == .text("bond"))
    }

    @Test func rangeWithoutValueIsUnreadable() {
        self.fake.selectionError = .noValue
        self.fake.rangeError = .success
        self.fake.rangeValue = nil
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func rangeThatIsNotARangeIsUnreadable() {
        self.fake.selectionError = .noValue
        self.fake.rangeError = .success
        self.fake.rangeValue = "not a range" as CFString
        #expect(self.source.readSelection() == .unreadable)
        var point = CGPoint(x: 1, y: 2)
        self.fake.rangeValue = AXValueCreate(.cgPoint, &point)
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func failedStringForRangeIsUnreadable() {
        self.fake.selectionError = .noValue
        self.fake.reportRange(length: 4)
        self.fake.stringForRangeError = .cannotComplete
        #expect(self.source.readSelection() == .unreadable)
    }

    @Test func blankStringForRangeIsNoSelection() {
        self.fake.selectionError = .noValue
        self.fake.reportRange(length: 2)
        self.fake.stringForRangeValue = "  " as CFString
        #expect(self.source.readSelection() == .noSelection)
    }
}
