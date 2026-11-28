import Foundation
import Testing

@testable import Interdict

struct ResultsActionTests {
    @Test(arguments: [
        ResultsAction.copy(section: 0, part: .all), .copy(section: 3, part: .translations), .copy(section: 1, part: .definitions), .retry,
        .openSettings, .openAccessibilitySettings
    ])
    func linkRoundTrips(action: ResultsAction) throws {
        #expect(ResultsAction(link: action.link) == action)
        let url = try #require(URL(string: action.link))
        #expect(ResultsAction(link: url) == action)
    }

    @Test(arguments: [
        (ResultsAction.copy(section: 1, part: .all), "Copy"), (.retry, "Try Again"), (.openSettings, "Open Settings"),
        (.openAccessibilitySettings, "Open Accessibility Settings")
    ])
    func actionHasATitle(action: ResultsAction, title: String) {
        #expect(action.title == title)
    }

    @Test(arguments: [
        "https://example.com/copy?section=1", "interdict-action://delete", "interdict-action://copy",
        "interdict-action://copy?section=first&part=all",
        "interdict-action://copy?section=1&part=other", "interdict-action://copy?section=1", "http://["
    ])
    func otherLinksAreNotActions(link: String) {
        #expect(ResultsAction(link: link) == nil)
    }

    @Test func nonTextLinksAreNotActions() {
        #expect(ResultsAction(link: 42) == nil)
    }
}
