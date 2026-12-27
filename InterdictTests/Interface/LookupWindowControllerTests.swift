import AppKit
import Testing

@testable import Interdict

@MainActor
struct LookupWindowControllerTests {
    let test = TestEnvironment()

    @Test func manualEntryOpensAnEmptyWindowWithAHint() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.termView.setText("old")
        controller.showManualEntry(.noSelection)

        #expect(controller.window.isVisible == true)
        #expect(controller.termView.string.isEmpty == true)
        #expect(controller.resultsView.string.isEmpty == true)
        #expect(controller.window.firstResponder === controller.termView)
        #expect(self.test.application.activationCount == 1)
        #expect(controller.window.frame == WindowPlacement.frame(in: NSRect(x: 0, y: 0, width: 1200, height: 900)))
    }

    @Test func windowStaysWhereItIsWithoutAScreen() {
        self.test.screens = ScreenLocatorStub(visibleFrame: nil)
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        let before = controller.window.frame
        controller.showManualEntry(.manualEntry)
        #expect(controller.window.frame == before)
    }

    @Test func revealKeepsAnOpenWindowAsItIs() {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.reveal()
        #expect(controller.window.isVisible == true)
        controller.termView.setText("yield")
        controller.reveal()
        #expect(controller.termView.string == "yield")
        #expect(self.test.application.activationCount == 2)
    }

    @Test func lookUpShowsTheTextAndItsResults() async throws {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        let task = try #require(controller.lookUp("yield"))
        await task.value

        #expect(controller.termView.string == "yield")
        #expect(controller.resultsView.string.contains("Rendite") == true)
        #expect(controller.window.isVisible == true)
    }

    @Test(.timeLimit(.minutes(1))) func arrivingAnswersShowBeforeTheyAreComplete() async throws {
        let outcome = ProviderOutcome.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], reliability: 90)
        let claude = GatedProvider(id: .claude, outcome: outcome, partial: LookupCoordinatorTests.partial)
        self.test.providers = [claude]
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        let task = try #require(controller.lookUp("yield"))
        while controller.resultsView.string.contains("Ren") == false {
            await Task.yield()
        }
        #expect(controller.resultsView.string == "TRANSLATION AND DEFINITION\n1\tRen\n")
        claude.open()
        await task.value
        #expect(controller.resultsView.string.hasPrefix("TRANSLATION AND DEFINITION  •  COPY\n1\tRendite\n\tErtrag\n") == true)
        // The updated text is styled like one that was shown at once.
        let updated = NSAttributedString(attributedString: controller.resultsView.attributedString())
        let state = try #require(controller.coordinator.state)
        #expect(updated.string == ResultsFormatter(typography: controller.typography).format(state).string)
        #expect(updated.lengthOfCommonStart(with: ResultsFormatter(typography: controller.typography).format(state)) == updated.length)
    }

    @Test func longTextIsShortenedOnScreenButLookedUpInFull() async throws {
        let claude = StubProvider(id: .claude, result: .success(.noMatch))
        self.test.providers = [claude]
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        let task = try #require(controller.lookUp(TextTruncationTests.passage))
        await task.value

        #expect(controller.termView.string.hasSuffix("…") == true)
        #expect(controller.window.firstResponder !== controller.termView)
        #expect(claude.queries.first?.text == TextTruncationTests.passage.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    @Test func shortTextKeepsTheCursorInTheField() async {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        #expect(controller.termView.string == "yield")
        #expect(controller.window.firstResponder === controller.termView)
    }

    @Test func emptyTermShowsAHintInsteadOfLookingUp() {
        let controller = self.test.makeLookupWindow()
        controller.termView.setText("   ")
        #expect(controller.submit() == nil)
        #expect(controller.coordinator.state == nil)
        #expect(controller.resultsView.string.contains("Type a word or phrase first.") == true)
    }

    @Test func returnLooksUpTheTermWithoutContext() async throws {
        let claude = StubProvider(id: .claude, result: .success(.noMatch))
        self.test.providers = [claude]
        let controller = self.test.makeLookupWindow()
        controller.termView.setText("yield")
        controller.inputTextViewDidSubmit(controller.termView)
        await controller.coordinator.start(try #require(controller.coordinator.state?.request)).value
        #expect(claude.queries.first?.text == "yield")
        #expect(claude.queries.first?.context == nil)
    }

    @Test func escapeClosesTheWindowAndCancelsTheLookup() async {
        let gated = GatedProvider(id: .claude, outcome: .noMatch)
        self.test.providers = [gated]
        let controller = self.test.makeLookupWindow()
        let task = controller.lookUp("yield")
        controller.inputTextViewDidCancel(controller.termView)
        gated.open()
        await task?.value

        #expect(controller.window.isVisible == false)
        #expect(controller.coordinator.state?.sections.first?.state == .loading)
    }

    @Test func escapeAnywhereInTheWindowCloses() {
        let controller = self.test.makeLookupWindow()
        controller.showManualEntry(.manualEntry)
        controller.resultsView.cancelOperation(nil)
        #expect(controller.window.isVisible == false)
        controller.showManualEntry(.manualEntry)
        controller.window.cancelOperation(nil)
        #expect(controller.window.isVisible == false)
    }

    @Test func copyWritesTheSectionAsPlainText() async throws {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        controller.perform(.copy(section: 0, part: .all))
        #expect(self.test.pasteboard.writtenStrings == ["Rendite: Ertrag"])
        #expect(self.test.pasteboard.clearCount == 1)
    }

    @Test func copyWithoutResultsWritesNothing() async {
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        controller.perform(.copy(section: 0, part: .all))
        await controller.lookUp("yield")?.value
        controller.perform(.copy(section: 5, part: .all))
        #expect(self.test.pasteboard.writtenStrings.isEmpty == true)
    }

    @Test func retryRunsTheVisibleInputAgain() async {
        let claude = StubProvider(id: .claude, result: .success(.noMatch))
        self.test.providers = [claude]
        let controller = self.test.makeLookupWindow()
        defer { controller.window.close() }
        await controller.lookUp("yield")?.value
        controller.resultsView.clicked(onLink: ResultsAction.retry.link, at: 0)
        await controller.submit()?.value
        #expect(claude.queries.count == 3)
    }

    @Test func settingsAndAccessibilityActionsCallTheirHandlers() {
        let controller = self.test.makeLookupWindow()
        controller.perform(.openSettings)
        controller.perform(.openAccessibilitySettings)
        controller.settingsButtonClicked(nil)
        var settingsCount = 0
        var accessibilityCount = 0
        controller.openSettings = { settingsCount += 1 }
        controller.openAccessibilitySettings = { accessibilityCount += 1 }
        controller.perform(.openSettings)
        controller.settingsButtonClicked(controller.settingsButton)
        controller.perform(.openAccessibilitySettings)
        #expect(settingsCount == 2)
        #expect(accessibilityCount == 1)
    }

    @Test func settingsButtonIsLabelledForAccessibility() {
        let controller = self.test.makeLookupWindow()
        #expect(controller.settingsButton.accessibilityLabel() == "Settings…")
        #expect(controller.settingsButton.target === controller)
        let accessory = controller.window.titlebarAccessoryViewControllers.first
        #expect(accessory?.layoutAttribute == .trailing)
        #expect(controller.settingsButton.isDescendant(of: accessory?.view ?? NSView()) == true)
        #expect(controller.settingsButton.isDescendant(of: controller.window.contentView ?? NSView()) == false)
    }
}
