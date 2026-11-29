import AppKit
import Testing

@testable import Interdict

@MainActor
struct SettingsWindowControllerTests {
    let test = TestEnvironment()

    func makeGeneral() -> GeneralSettingsViewController {
        return self.test.makeGeneralSettings()
    }

    @Test func showRefreshesActivatesAndOpensTheWindow() {
        let general = self.makeGeneral()
        let controller = SettingsWindowController(panes: [general], application: self.test.application, notifications: self.test.notifications)
        defer { controller.window.close() }
        controller.show()
        #expect(controller.window.isVisible == true)
        #expect(self.test.application.activationCount == 1)
        #expect((controller.window.contentViewController as? NSTabViewController)?.tabViewItems.map(\.label) == ["General"])
    }

    @Test func showOpensTheGivenPane() throws {
        let general = self.makeGeneral()
        let about = AboutSettingsViewController(info: AboutSettingsViewControllerTests.info, updater: UpdaterSpy(), updatesEnabled: true)
        let controller = SettingsWindowController(
            panes: [general, about], application: self.test.application, notifications: self.test.notifications)
        defer { controller.window.close() }
        let tabs = try #require(controller.window.contentViewController as? NSTabViewController)
        controller.show(about)
        #expect(tabs.selectedTabViewItemIndex == 1)
        controller.show()
        #expect(tabs.selectedTabViewItemIndex == 1)
        controller.show(general)
        #expect(tabs.selectedTabViewItemIndex == 0)
    }

    @Test func returningToTheAppRefreshesThePanes() {
        let general = self.makeGeneral()
        let controller = SettingsWindowController(panes: [general], application: self.test.application, notifications: self.test.notifications)
        _ = general.view
        #expect(general.launchAtLoginCheckbox.state == .off)
        self.test.loginItem.status = .enabled
        self.test.notifications.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        #expect(general.launchAtLoginCheckbox.state == .on)
        _ = controller
    }

    @Test func releasedControllerStopsObserving() {
        let general = self.makeGeneral()
        var controller: SettingsWindowController? = SettingsWindowController(
            panes: [general], application: self.test.application, notifications: self.test.notifications)
        #expect(controller != nil)
        controller = nil
        _ = general.view
        self.test.loginItem.status = .enabled
        self.test.notifications.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        #expect(general.launchAtLoginCheckbox.state == .off)
    }
}
