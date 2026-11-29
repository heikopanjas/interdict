import AppKit
import Testing

@testable import Interdict

@MainActor
struct SelectionCaptureTests {
    let store = KeyValueStoreDouble()
    let clipboard = TemporaryPasteboard()

    func capture(
        _ result: SelectionResult, copied: String?, fallback: Bool, clipboardText: String? = nil, clipboardFallback: Bool = true
    ) async -> (SelectionResult, Int) {
        let preferences = Preferences(store: self.store)
        preferences.readsSelectedText = true
        preferences.copiesSelectionAsFallback = fallback
        preferences.usesClipboardAsFallback = clipboardFallback
        self.clipboard.pasteboard.clearContents()
        if let clipboardText = clipboardText {
            self.clipboard.pasteboard.setString(clipboardText, forType: .string)
        }
        let copier = SelectionCopierStub(text: copied)
        let capture = SelectionCapture(
            source: SelectionSourceStub(result: result), copier: copier, clipboard: self.clipboard.pasteboard, preferences: preferences)
        return (await capture.capture(), copier.copyCount)
    }

    @Test(arguments: [
        (String?.some("clipboard"), true, SelectionResult.text("clipboard")), (nil, true, .noSelection), ("clipboard", false, .noSelection)
    ])
    func withoutReadingOnlyTheClipboardIsUsed(clipboardText: String?, clipboardFallback: Bool, expected: SelectionResult) async {
        let preferences = Preferences(store: self.store)
        preferences.copiesSelectionAsFallback = true
        preferences.usesClipboardAsFallback = clipboardFallback
        self.clipboard.pasteboard.clearContents()
        if let clipboardText = clipboardText {
            self.clipboard.pasteboard.setString(clipboardText, forType: .string)
        }
        let copier = SelectionCopierStub(text: "copied")
        let capture = SelectionCapture(
            source: UnusedSelectionSource(), copier: copier, clipboard: self.clipboard.pasteboard, preferences: preferences)
        #expect(await capture.capture() == expected)
        #expect(copier.copyCount == 0)
    }

    @Test(arguments: [SelectionResult.text("yield"), .permissionDenied, .noSelection, .unreadable])
    func withoutTheFallbacksNothingElseIsTried(result: SelectionResult) async {
        let (captured, copies) = await self.capture(
            result, copied: "copied", fallback: false, clipboardText: "clipboard", clipboardFallback: false)
        #expect(captured == result)
        #expect(copies == 0)
    }

    @Test(arguments: [SelectionResult.text("yield"), .permissionDenied])
    func readableOrForbiddenSelectionsAreNotCopied(result: SelectionResult) async {
        let (captured, copies) = await self.capture(result, copied: "copied", fallback: true, clipboardText: "clipboard")
        #expect(captured == result)
        #expect(copies == 0)
    }

    @Test(arguments: [SelectionResult.noSelection, .unreadable])
    func hiddenSelectionsAreCopied(result: SelectionResult) async {
        let (captured, copies) = await self.capture(result, copied: "bond yield", fallback: true, clipboardText: "clipboard")
        #expect(captured == .text("bond yield"))
        #expect(copies == 1)
    }

    @Test(arguments: [
        (SelectionResult.unreadable, nil, SelectionResult.copyFailed), (.unreadable, "  ", .copyFailed), (.noSelection, nil, .noSelection)
    ])
    func failedCopyWithAnEmptyClipboardKeepsTheReason(result: SelectionResult, copied: String?, expected: SelectionResult) async {
        let (captured, _) = await self.capture(result, copied: copied, fallback: true)
        #expect(captured == expected)
    }

    @Test(arguments: [SelectionResult.noSelection, .unreadable, .copyFailed])
    func clipboardTextStandsInForAMissingSelection(result: SelectionResult) async {
        let (captured, copies) = await self.capture(result, copied: nil, fallback: false, clipboardText: "dividend")
        #expect(captured == .text("dividend"))
        #expect(copies == 0)
    }

    @Test func clipboardIsUsedAfterAFailedCopy() async {
        let (captured, copies) = await self.capture(.unreadable, copied: nil, fallback: true, clipboardText: "dividend")
        #expect(captured == .text("dividend"))
        #expect(copies == 1)
    }

    @Test func missingAccessibilityAccessIsNotHiddenByTheClipboard() async {
        let (captured, _) = await self.capture(.permissionDenied, copied: nil, fallback: false, clipboardText: "dividend")
        #expect(captured == .permissionDenied)
    }

    @Test(arguments: ["", " \n "])
    func blankClipboardTextIsIgnored(text: String) async {
        let (captured, _) = await self.capture(.noSelection, copied: nil, fallback: false, clipboardText: text)
        #expect(captured == .noSelection)
    }

    @Test func clipboardWithoutTextIsIgnored() async {
        self.clipboard.pasteboard.clearContents()
        let preferences = Preferences(store: self.store)
        preferences.readsSelectedText = true
        let capture = SelectionCapture(
            source: SelectionSourceStub(result: .unreadable), copier: SelectionCopierStub(text: nil), clipboard: self.clipboard.pasteboard,
            preferences: preferences)
        self.clipboard.pasteboard.setData(Data([1, 2]), forType: .png)
        #expect(await capture.capture() == .unreadable)
    }

    @Test func failedCopiesAreNotCopiedAgain() {
        #expect(SelectionCapture.mayHideSelection(.copyFailed) == false)
        #expect(SelectionCapture.mayUseClipboard(.text("yield")) == false)
    }
}

/// A selection source that must not be asked, because reading selections is off.
struct UnusedSelectionSource: SelectionSource {
    func captureSelection() async -> SelectionResult {
        Issue.record("Reading selections is off, so the selection must not be read")
        return .noSelection
    }
}
