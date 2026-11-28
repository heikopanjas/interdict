import AppKit
import Testing

@testable import Interdict

@MainActor
struct SelectionCopierTests {
    let temporary = TemporaryPasteboard()

    func copier(_ keyboard: KeyboardFake, modifierTimeout: Duration = .milliseconds(600)) -> SelectionCopier {
        return SelectionCopier(
            pasteboard: self.temporary.pasteboard, keyboard: keyboard.control, pollInterval: .milliseconds(1), modifierTimeout: modifierTimeout,
            copyTimeout: .milliseconds(100))
    }

    func makeKeyboard() -> KeyboardFake {
        return KeyboardFake(pasteboardName: self.temporary.pasteboard.name.rawValue)
    }

    @Test func copiedTextIsReturnedAndTheClipboardRestored() async {
        let pasteboard = self.temporary.pasteboard
        pasteboard.clearContents()
        let previous = NSPasteboardItem()
        previous.setString("previous clipboard", forType: .string)
        previous.setData(Data([1, 2, 3]), forType: NSPasteboard.PasteboardType("com.panjas.interdict.tests.raw"))
        pasteboard.writeObjects([previous])
        let keyboard = self.makeKeyboard()
        keyboard.copiedText = "bond yield"

        #expect(await self.copier(keyboard).copySelection() == "bond yield")
        #expect(pasteboard.string(forType: .string) == "previous clipboard")
        #expect(pasteboard.data(forType: NSPasteboard.PasteboardType("com.panjas.interdict.tests.raw")) == Data([1, 2, 3]))
    }

    @Test func copyIsCommandCDownAndUp() async {
        let keyboard = self.makeKeyboard()
        _ = await self.copier(keyboard).copySelection()
        #expect(keyboard.postedEvents.map(\.keyCode) == [Int64(CopyKeystroke.keyCode), Int64(CopyKeystroke.keyCode)])
        #expect(keyboard.postedEvents.map(\.keyDown) == [true, false])
        #expect(keyboard.postedEvents.allSatisfy { $0.flags == .maskCommand })
    }

    @Test func nothingCopiedLeavesTheClipboardAlone() async {
        let pasteboard = self.temporary.pasteboard
        pasteboard.clearContents()
        pasteboard.setString("previous clipboard", forType: .string)
        let changeCount = pasteboard.changeCount

        #expect(await self.copier(self.makeKeyboard()).copySelection() == nil)
        #expect(pasteboard.changeCount == changeCount)
    }

    @Test func emptyClipboardStaysEmptyAfterTheCopy() async {
        self.temporary.pasteboard.clearContents()
        let keyboard = self.makeKeyboard()
        keyboard.copiedText = "yield"
        #expect(await self.copier(keyboard).copySelection() == "yield")
        #expect(self.temporary.pasteboard.pasteboardItems?.isEmpty ?? true)
    }

    @Test func copyWaitsUntilTheShortcutModifiersAreReleased() async {
        let keyboard = self.makeKeyboard()
        keyboard.heldModifierPolls = 3
        keyboard.copiedText = "yield"
        #expect(await self.copier(keyboard).copySelection() == "yield")
        #expect(keyboard.modifierPolls == 4)
    }

    @Test func heldModifiersDelayTheCopyOnlyUntilTheTimeout() async {
        let keyboard = self.makeKeyboard()
        keyboard.heldModifierPolls = .max
        keyboard.copiedText = "yield"
        #expect(await self.copier(keyboard, modifierTimeout: .milliseconds(10)).copySelection() == "yield")
        #expect(keyboard.postedEvents.count == 2)
    }
}
