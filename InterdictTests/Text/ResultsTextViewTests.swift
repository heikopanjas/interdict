import AppKit
import Testing

@testable import Interdict

@MainActor
struct ResultsTextViewTests {
    let textKit1Guard = TextKit1Guard()

    @Test func resultsViewIsAReadOnlyTextKit2View() {
        let view = ResultsTextView.make()
        view.show(NSAttributedString(string: "yield\n"))
        #expect(view.textLayoutManager != nil)
        #expect(view.isEditable == false)
        #expect(view.isSelectable == true)
        #expect(view.string == "yield\n")
        #expect(view.textContainerInset == Typography.contentInsets)
        #expect(self.textKit1Guard.fallbackCount == 0)
    }

    /// A small window around the view. Outside a window, a text view does not grow with its text and cannot scroll.
    static func window(showing view: ResultsTextView) -> (NSWindow, NSScrollView) {
        let frame = NSRect(x: 0, y: 0, width: 300, height: 100)
        let scrollView = NSScrollView(frame: frame)
        view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        view.frame = frame
        scrollView.documentView = view
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = scrollView
        return (window, scrollView)
    }

    @Test func newResultsStartAtTheTop() {
        let view = ResultsTextView.make()
        let (window, scrollView) = Self.window(showing: view)
        view.show(NSAttributedString(string: String(repeating: "Ein Absatz mit Text.\n", count: 80)))
        window.displayIfNeeded()
        view.scroll(NSPoint(x: 0, y: 500))
        #expect(scrollView.contentView.bounds.origin.y == 500)
        view.show(NSAttributedString(string: String(repeating: "Neuer Text.\n", count: 80)))
        #expect(scrollView.contentView.bounds.origin.y == 0)
        #expect(view.selectedRange() == NSRange(location: 0, length: 0))
    }

    static let lines = String(repeating: "Ein Absatz mit Text.\n", count: 80)

    @Test func updatesKeepTheScrollPositionAndTheSelection() {
        let view = ResultsTextView.make()
        let (window, scrollView) = Self.window(showing: view)
        view.show(NSAttributedString(string: "TITEL\nWort eins.\n" + Self.lines))
        window.displayIfNeeded()
        view.scroll(NSPoint(x: 0, y: 500))
        view.setSelectedRange(NSRange(location: 6, length: 4))

        view.update(NSAttributedString(string: "TITEL  COPY\nWort eins.\n" + Self.lines + "Mehr.\n"))

        #expect(view.string == "TITEL  COPY\nWort eins.\n" + Self.lines + "Mehr.\n")
        #expect(scrollView.contentView.bounds.origin.y == 500)
        #expect(view.selectedRange() == NSRange(location: 12, length: 4))
        #expect(self.textKit1Guard.fallbackCount == 0)

        // Selected text that is gone leaves no selection.
        view.update(NSAttributedString(string: "Fehler"))
        #expect(view.string == "Fehler")
        #expect(view.selectedRange() == NSRange(location: 0, length: 0))
    }

    nonisolated static let commonStarts: [(String, String, Int)] = [
        ("abc", "abd", 2), ("abc", "abc", 3), ("", "a", 0), ("a", "abc", 1), ("a😀", "a😁", 1)
    ]

    @Test(arguments: Self.commonStarts)
    func commonStartsEndBetweenCharacters(first: String, second: String, length: Int) {
        #expect(NSAttributedString(string: first).lengthOfCommonStart(with: NSAttributedString(string: second)) == length)
    }

    @Test func commonStartsEndWhereTheAttributesDiffer() {
        let plain = NSMutableAttributedString(string: "abcdef")
        let colored = NSMutableAttributedString(string: "abcdef")
        colored.addAttribute(.foregroundColor, value: NSColor.red, range: NSRange(location: 3, length: 3))
        #expect(plain.lengthOfCommonStart(with: colored) == 3)
        #expect(colored.lengthOfCommonStart(with: colored) == 6)
    }

    @Test func clickedActionLinksReachTheHandler() {
        let view = ResultsTextView.make()
        var actions: [ResultsAction] = []
        view.actionHandler = { actions.append($0) }
        view.clicked(onLink: ResultsAction.retry.link, at: 0)
        view.clicked(onLink: "https://example.com", at: 0)
        #expect(actions == [.retry])
    }
}
