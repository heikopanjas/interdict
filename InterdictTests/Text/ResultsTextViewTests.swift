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

    @Test func newResultsStartAtTheTop() {
        let view = ResultsTextView.make()
        let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 100))
        scrollView.documentView = view
        view.frame = NSRect(x: 0, y: 0, width: 300, height: 100)
        view.show(NSAttributedString(string: String(repeating: "Ein Absatz mit Text.\n", count: 80)))
        view.scroll(NSPoint(x: 0, y: 500))
        view.show(NSAttributedString(string: String(repeating: "Neuer Text.\n", count: 80)))
        #expect(scrollView.contentView.bounds.origin.y == 0)
        #expect(view.selectedRange() == NSRange(location: 0, length: 0))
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
