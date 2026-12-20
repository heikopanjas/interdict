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

    @Test func placeholderCanChange() {
        let view = self.makeView()
        view.setPlaceholder("Wort oder Wendung")
        #expect(view.placeholderLabel.stringValue == "Wort oder Wendung")
        #expect(view.accessibilityPlaceholderValue() == "Wort oder Wendung")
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

    func viewInWindow(width: CGFloat) -> (InputTextView, NSWindow) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 200), styleMask: [.titled], backing: .buffered, defer: true)
        let view = self.makeView()
        view.frame = NSRect(x: 0, y: 0, width: width, height: 60)
        window.contentView?.addSubview(view)
        return (view, window)
    }

    @Test func longTextShowsWholeWordsWithAnEllipsisButKeepsTheFullText() {
        let (view, _) = self.viewInWindow(width: 420)
        view.setText(TextTruncationTests.passage)
        #expect(view.showShortenedText() == true)
        #expect(view.string.hasSuffix("…") == true)
        #expect(view.text == TextTruncationTests.passage)
        #expect(view.fullText == TextTruncationTests.passage)
    }

    @Test func editingStartsFromTheFullText() {
        let (view, window) = self.viewInWindow(width: 420)
        view.setText(TextTruncationTests.passage)
        view.showShortenedText()
        window.makeFirstResponder(view)
        #expect(view.string == TextTruncationTests.passage)
        #expect(view.fullText == nil)
        #expect(view.selectedRange().location == (TextTruncationTests.passage as NSString).length)
    }

    @Test func shortTextIsNotShortened() {
        let (view, _) = self.viewInWindow(width: 420)
        view.setText("yield")
        #expect(view.showShortenedText() == false)
        #expect(view.string == "yield")
        #expect(view.fullText == nil)
    }

    @Test func viewWithoutWidthLeavesTheTextAlone() {
        let view = self.makeView()
        view.setText(TextTruncationTests.passage)
        #expect(view.showShortenedText() == false)
        #expect(view.string == TextTruncationTests.passage)
    }

    @Test func resizingShortensTheTextAgain() {
        let (view, _) = self.viewInWindow(width: 420)
        view.setText(TextTruncationTests.passage)
        view.showShortenedText()
        let narrow = view.string
        view.setFrameSize(NSSize(width: 800, height: view.frame.height))
        #expect(view.string.count > narrow.count)
        #expect(view.text == TextTruncationTests.passage)
        view.setText("yield")
        view.setFrameSize(NSSize(width: 500, height: view.frame.height))
        #expect(view.string == "yield")
    }

    @Test func newTypographyShortensTheTextAgain() {
        let (view, _) = self.viewInWindow(width: 420)
        view.setText(TextTruncationTests.passage)
        view.showShortenedText()
        let medium = view.string
        var settings = TypographySettings()
        settings.textSize = .extraLarge
        view.apply(Typography(settings: settings), role: .input)
        #expect(view.string.hasSuffix("…") == true)
        #expect(view.string.count < medium.count)
        #expect(view.text == TextTruncationTests.passage)
        let limit = 2 * TextTruncation.lineHeight(of: view.displayFont) + 1
        let bounds = NSAttributedString(string: view.string, attributes: [.font: view.displayFont]).boundingRect(
            with: NSSize(width: 420 - (view.textContainerInset.width + 5) * 2, height: .greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading])
        #expect(ceil(bounds.height) <= limit)
    }

    @Test func heightShowsExactlyTheVisibleLines() {
        let view = self.makeView()
        let lineHeight = TextTruncation.lineHeight(of: view.displayFont)
        #expect(view.heightForVisibleLines == 2 * lineHeight + 2 * view.textContainerInset.height)
        #expect(view.displayFont.pointSize == 20)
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
