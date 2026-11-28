import AppKit
import Testing

@testable import Interdict

@MainActor
struct InputTextViewTests {
    let textKit1Guard = TextKit1Guard()
    let delegate = InputDelegateSpy()

    func makeView() -> InputTextView {
        let view = InputTextView.make(role: .input, placeholder: "Word or phrase", typography: Typography())
        view.inputDelegate = self.delegate
        return view
    }

    @Test func inputViewIsAPlainTextKit2View() {
        let view = self.makeView()
        #expect(view.textLayoutManager != nil)
        #expect(view.isRichText == false)
        #expect(view.importsGraphics == false)
        #expect(view.readablePasteboardTypes == [.string])
        #expect(view.font?.pointSize == 20)
        #expect(view.accessibilityPlaceholderValue() == "Word or phrase")
        #expect(self.textKit1Guard.fallbackCount == 0)
    }

    @Test func placeholderShowsOnlyWhileEmpty() {
        let view = self.makeView()
        #expect(view.placeholderLabel.isHidden == false)
        #expect(view.placeholderLabel.stringValue == "Word or phrase")
        view.setText("yield")
        #expect(view.placeholderLabel.isHidden == true)
        view.setText("")
        #expect(view.placeholderLabel.isHidden == false)
    }

    @Test func typingHidesThePlaceholder() {
        let view = self.makeView()
        view.insertText("y", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(view.string == "y")
        #expect(view.placeholderLabel.isHidden == true)
    }

    @Test func returnKeysSubmit() {
        let view = self.makeView()
        view.insertNewline(nil)
        view.insertLineBreak(nil)
        view.insertNewlineIgnoringFieldEditor(nil)
        #expect(self.delegate.submittedViews.count == 3)
        #expect(view.string.isEmpty == true)
    }

    @Test func escapeCancels() {
        let view = self.makeView()
        view.cancelOperation(nil)
        #expect(self.delegate.cancelledViews.count == 1)
    }

    @Test func tabMovesFocusBetweenViews() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 200), styleMask: [.titled], backing: .buffered, defer: true)
        let first = self.makeView()
        let second = self.makeView()
        window.contentView?.addSubview(first)
        window.contentView?.addSubview(second)
        first.nextKeyView = second
        second.nextKeyView = first
        window.makeFirstResponder(first)

        first.insertTab(nil)
        #expect(window.firstResponder === second)
        second.insertBacktab(nil)
        #expect(window.firstResponder === first)
    }

    @Test func pasteInsertsPlainTextOnly() throws {
        let temporary = TemporaryPasteboard()
        let rich = NSAttributedString(string: "Rendite", attributes: [.font: NSFont.boldSystemFont(ofSize: 30)])
        let rtf = try rich.data(
            from: NSRange(location: 0, length: rich.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        temporary.pasteboard.clearContents()
        temporary.pasteboard.setData(rtf, forType: .rtf)
        temporary.pasteboard.setString("Rendite", forType: .string)

        let view = self.makeView()
        #expect(view.readSelection(from: temporary.pasteboard, type: .string) == true)
        #expect(view.string == "Rendite")
        #expect(view.textStorage?.attribute(.font, at: 0, effectiveRange: nil) as? NSFont != NSFont.boldSystemFont(ofSize: 30))
    }
}
