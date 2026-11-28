import AppKit

/// Receives the application's lifecycle events and wires the app's components together.
@MainActor
internal final class AppDelegate: NSObject, NSApplicationDelegate, AppMenuActions {
    internal let environment: AppEnvironment
    internal let lookupWindow: LookupWindowController
    internal let settingsWindow: SettingsWindowController
    internal let dockIcon: DockIconController
    internal private(set) var launchContext: LaunchContext = .explicit

    internal init(environment: AppEnvironment) {
        self.environment = environment
        self.dockIcon = DockIconController(preferences: environment.preferences, application: environment.application)
        let loginItem = LoginItemController(service: environment.loginItemService, settingsOpener: environment.loginItemSettings)
        let general = GeneralSettingsViewController(dockIcon: self.dockIcon, loginItem: loginItem, terminator: environment.terminator)
        self.settingsWindow = SettingsWindowController(
            panes: [general], application: environment.application, notifications: environment.notifications)
        self.lookupWindow = LookupWindowController(
            registry: environment.registry, preferences: environment.preferences, typography: environment.typography, screens: environment.screens,
            application: environment.application, pasteboard: environment.pasteboard)
        super.init()
        self.lookupWindow.openSettings = { [weak self] in
            self?.settingsWindow.show()
        }
    }

    internal func applicationWillFinishLaunching(_ notification: Notification) -> Void {
        self.launchContext = LaunchContextReader(events: self.environment.appleEvents).read()
    }

    internal func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.dockIcon.applyPreference()
        MainMenu.install(in: self.environment.menuHost, actions: self)
        LookupShortcut(registry: self.environment.shortcuts).register { [weak self] in
            self?.shortcutPressed()
        }
        // A login launch stays quiet. An explicit launch opens the window for manual entry. Neither starts a lookup.
        if self.launchContext == .explicit {
            self.lookupWindow.showManualEntry(.manualEntry)
        }
    }

    internal func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        self.lookupWindow.reveal()
        return false
    }

    internal func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    @objc internal func newLookup(_ sender: Any?) -> Void {
        self.lookupWindow.showManualEntry(.manualEntry)
    }

    @objc internal func showSettings(_ sender: Any?) -> Void {
        self.settingsWindow.show()
    }

    internal func shortcutPressed() -> Void {
        self.lookupWindow.showManualEntry(.manualEntry)
    }
}
