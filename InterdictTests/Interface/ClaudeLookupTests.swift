import AppKit
import Foundation
import Testing

@testable import Interdict

/// Whole lookups through the window, the coordinator, and the Claude provider, with a scripted HTTP client.
@MainActor
struct ClaudeLookupTests {
    let test = TestEnvironment()

    func useClaude(replies: [HTTPClientStub.Reply]) -> HTTPClientStub {
        let http = HTTPClientStub(replies: replies)
        self.test.providers = [ClaudeProvider(keychain: self.test.keychain, http: http, configuration: .standard)]
        return http
    }

    @Test func claudeForBothTasksMakesOneRequestAndPairsTheSenses() async {
        self.test.storeKey("sk-ant-api03-test")
        let http = self.useClaude(replies: [.response(ClaudeFixtures.paired, status: 200, headers: [:])])
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value

        #expect(http.requests.count == 1)
        #expect(controller.resultsView.string.contains("TRANSLATION AND EXPLANATION · CLAUDE") == true)
        #expect(controller.resultsView.string.contains("1\tRendite  finance\n\tDer Ertrag einer Geldanlage.") == true)
    }

    @Test func contextPicksTheFinancialSense() async {
        self.test.storeKey("sk-ant-api03-test")
        let answer = ClaudeFixtures.answer(senses: [ClaudeFixtures.finance])
        let http = self.useClaude(replies: [.response(ClaudeFixtures.message(answer: answer), status: 200, headers: [:])])
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.termView.setText("yield")
        controller.contextView.setText("The bond yields 4%.")
        await controller.submit()?.value

        #expect(http.requests.first?.lookupObject["context"] as? String == "The bond yields 4%.")
        #expect(controller.resultsView.string.contains("Rendite") == true)
        #expect(controller.resultsView.string.contains("2\t") == false)
    }

    @Test func rejectedKeyLinksToSettings() async {
        self.test.storeKey("sk-ant-api03-old")
        _ = self.useClaude(replies: [.response(ClaudeFixtures.error(type: "authentication_error"), status: 401, headers: [:])])
        let delegate = AppDelegate(environment: self.test.environment)
        defer {
            delegate.lookupWindow.window.close()
            delegate.settingsWindow.window.close()
        }
        await delegate.lookupWindow.lookUp("yield")?.value

        let results = delegate.lookupWindow.resultsView.attributedString()
        #expect(results.linkedActions == [.openSettings])
        delegate.lookupWindow.resultsView.clicked(onLink: ResultsAction.openSettings.link, at: 0)
        #expect(delegate.settingsWindow.window.isVisible == true)
        #expect(
            (delegate.settingsWindow.window.contentViewController as? NSTabViewController)?.tabViewItems.map(\.label) == [
                "General", "Lookup", "Claude"
            ])
    }

    @Test func tryAgainRerunsTheVisibleInput() async {
        self.test.storeKey("sk-ant-api03-test")
        let http = self.useClaude(replies: [
            .failure(URLError(.notConnectedToInternet)), .response(ClaudeFixtures.paired, status: 200, headers: [:])
        ])
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        #expect(controller.resultsView.attributedString().linkedActions == [.retry])

        controller.perform(.retry)
        await controller.submit()?.value
        #expect(http.requests.count == 3)
        #expect(controller.resultsView.string.contains("Rendite") == true)
    }
}
