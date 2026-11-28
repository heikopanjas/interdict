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

    @Test func clickedActionLinksReachTheHandler() {
        let view = ResultsTextView.make()
        var actions: [ResultsAction] = []
        view.actionHandler = { actions.append($0) }
        view.clicked(onLink: ResultsAction.retry.link, at: 0)
        view.clicked(onLink: "https://example.com", at: 0)
        #expect(actions == [.retry])
    }
}
