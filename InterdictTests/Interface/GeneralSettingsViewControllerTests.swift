import AppKit
import Foundation
import Testing

@testable import Interdict

@MainActor
struct GeneralSettingsViewControllerTests {
    let test = TestEnvironment()

    func makeController() -> GeneralSettingsViewController {
        let controller = self.test.makeGeneralSettings()
        _ = controller.view
        return controller
    }

    @Test func archivedControllersAreNotSupported() {
        #expect(GeneralSettingsViewController(coder: NSCoder()) == nil)
    }

    @Test func unloadedPaneDoesNotQueryMacOS() {
        let controller = self.test.makeGeneralSettings()
        controller.refresh()
        #expect(controller.isViewLoaded == false)
        #expect(self.test.accessibility.trustOptions.isEmpty == true)
    }

    @Test func paneIsTheGeneralTab() {
        let controller = self.makeController()
        #expect(controller.paneTitle == "General")
        #expect(controller.paneSymbolName == "gearshape")
    }

    @Test func freshInstallShowsTheDockIconAndNoLoginItem() {
        let controller = self.makeController()
        #expect(controller.dockIconCheckbox.state == .on)
        #expect(controller.launchAtLoginCheckbox.state == .off)
        #expect(controller.loginStatusLabel.isHidden == true)
        #expect(controller.loginItemsButton.isHidden == true)
    }

    @Test func dockIconCheckboxChangesTheActivationPolicy() {
        let controller = self.makeController()
        controller.dockIconCheckbox.state = .off
        controller.dockIconToggled(controller.dockIconCheckbox)
        #expect(self.test.application.requestedPolicies == [.accessory])
        #expect(controller.dockIconCheckbox.state == .off)
    }

    @Test func launchAtLoginCheckboxRegistersTheApp() {
        let controller = self.makeController()
        controller.launchAtLoginCheckbox.state = .on
        controller.launchAtLoginToggled(controller.launchAtLoginCheckbox)
        #expect(self.test.loginItem.registerCount == 1)
        #expect(controller.launchAtLoginCheckbox.state == .on)
    }

    @Test func approvalRequiredOffersTheLoginItemsSettings() {
        self.test.loginItem.statusAfterRegister = .requiresApproval
        let controller = self.makeController()
        controller.launchAtLoginCheckbox.state = .on
        controller.launchAtLoginToggled(controller.launchAtLoginCheckbox)
        #expect(controller.launchAtLoginCheckbox.state == .on)
        #expect(controller.loginStatusLabel.stringValue.hasPrefix("Approval Required") == true)
        #expect(controller.loginItemsButton.isHidden == false)

        let before = LoginItemSettingsOpenerSpy.openCount
        controller.openLoginItemsSettings(controller.loginItemsButton)
        #expect(LoginItemSettingsOpenerSpy.openCount == before + 1)
    }

    @Test func registrationFailureIsShown() {
        self.test.loginItem.registerError = NSError(domain: "Test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Operation not permitted"])
        let controller = self.makeController()
        controller.launchAtLoginCheckbox.state = .on
        controller.launchAtLoginToggled(controller.launchAtLoginCheckbox)
        #expect(controller.launchAtLoginCheckbox.state == .off)
        #expect(controller.loginStatusLabel.stringValue == "Operation not permitted")
        #expect(controller.loginStatusLabel.isHidden == false)
    }

    @Test(arguments: [(LoginItemStatus.enabled, true), (.disabled, true), (.requiresApproval, false), (.notFound, false)])
    func statusTextExplainsOnlyWhatNeedsAttention(status: LoginItemStatus, isEmpty: Bool) {
        #expect(GeneralSettingsViewController.statusText(for: status, error: nil).isEmpty == isEmpty)
    }

    @Test func trustedAppHidesTheAccessibilityButton() {
        let controller = self.makeController()
        #expect(controller.accessibilityStatusLabel.stringValue == "Allowed to read selected text")
        #expect(controller.accessibilityButton.isHidden == true)
    }

    @Test func untrustedAppOffersTheAccessibilitySettings() {
        self.test.accessibility.isTrusted = false
        let controller = self.makeController()
        #expect(controller.accessibilityStatusLabel.stringValue.hasPrefix("Not allowed") == true)
        #expect(controller.accessibilityButton.isHidden == false)
        controller.openAccessibilitySettings(controller.accessibilityButton)
        #expect(self.test.urlOpener.openedURLs == [AccessibilityAccess.settingsURL].compactMap { $0 })
    }

    @Test func readingSelectionsIsOffUntilTurnedOnAndEnablesCopying() {
        let controller = self.makeController()
        #expect(controller.readSelectionCheckbox.state == .off)
        #expect(controller.copySelectionCheckbox.isEnabled == false)
        controller.readSelectionCheckbox.state = .on
        controller.readSelectionToggled(controller.readSelectionCheckbox)
        #expect(self.test.preferences.readsSelectedText == true)
        #expect(controller.readSelectionCheckbox.state == .on)
        #expect(controller.copySelectionCheckbox.isEnabled == true)
    }

    @Test func readCheckboxSitsAboveTheCopyCheckbox() throws {
        let controller = self.makeController()
        let grid = try #require(controller.view.subviews(of: NSGridView.self).first)
        let readRow = try #require(grid.cell(for: controller.readSelectionCheckbox)?.row)
        let copyRow = try #require(grid.cell(for: controller.copySelectionCheckbox)?.row)
        #expect(grid.index(of: readRow) + 1 == grid.index(of: copyRow))
    }

    @Test func copyFallbackIsOffUntilTurnedOn() {
        let controller = self.makeController()
        #expect(controller.copySelectionCheckbox.state == .off)
        controller.copySelectionCheckbox.state = .on
        controller.copySelectionToggled(controller.copySelectionCheckbox)
        #expect(self.test.preferences.copiesSelectionAsFallback == true)
        #expect(controller.copySelectionCheckbox.state == .on)
    }

    @Test func clipboardFallbackIsOffUntilTurnedOn() {
        let controller = self.makeController()
        #expect(controller.clipboardCheckbox.state == .off)
        controller.clipboardCheckbox.state = .on
        controller.clipboardToggled(controller.clipboardCheckbox)
        #expect(self.test.preferences.usesClipboardAsFallback == true)
        #expect(controller.clipboardCheckbox.state == .on)
    }

    @Test func quitButtonQuitsTheApp() {
        let controller = self.makeController()
        controller.quit(controller.quitButton)
        #expect(self.test.terminator.terminateCount == 1)
    }
}
