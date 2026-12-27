import AppKit

/// Receives the application's lifecycle events and wires the app's components together.
@MainActor
internal final class AppDelegate: NSObject, NSApplicationDelegate, AppMenuActions {
    internal let environment: AppEnvironment
    internal let lookupWindow: LookupWindowController
    internal let settingsWindow: SettingsWindowController
    internal let dockIcon: DockIconController
    internal let accessibilityAccess: AccessibilityAccess
    internal let about: AboutSettingsViewController

    internal init(environment: AppEnvironment) {
        self.environment = environment
        self.dockIcon = DockIconController(preferences: environment.preferences, application: environment.application)
        self.accessibilityAccess = AccessibilityAccess(api: environment.accessibility, urlOpener: environment.urlOpener)
        let loginItem = LoginItemController(service: environment.loginItemService, settingsOpener: environment.loginItemSettings)
        let general = GeneralSettingsViewController(
            preferences: environment.preferences, dockIcon: self.dockIcon, loginItem: loginItem, accessibility: self.accessibilityAccess,
            terminator: environment.terminator)
        let lookup = LookupSettingsViewController(preferences: environment.preferences, catalog: ModelCatalog(listings: environment.modelListings))
        var keyRows: [APIKeyRow] = []
        for provider in ProviderID.allCases {
            if let keychain = environment.apiKeys[provider] {
                let row = APIKeyRow(provider: provider, keychain: keychain)
                row.onChange = { [weak lookup] in
                    lookup?.reloadModels()
                }
                keyRows.append(row)
            }
        }
        let apiKeys = APIKeysViewController(rows: keyRows)
        let typography = TypographySettingsViewController(preferences: environment.preferences)
        self.about = AboutSettingsViewController(info: environment.info, updater: environment.updater, updatesEnabled: environment.updatesEnabled)
        self.settingsWindow = SettingsWindowController(
            panes: [general, lookup, typography, apiKeys, self.about], application: environment.application,
            notifications: environment.notifications)
        self.lookupWindow = LookupWindowController(
            registry: environment.registry, preferences: environment.preferences, screens: environment.screens,
            application: environment.application, pasteboard: environment.pasteboard)
        super.init()
        self.lookupWindow.openSettings = { [weak self] in
            self?.settingsWindow.show()
        }
        typography.onChange = { [weak self] in
            self?.lookupWindow.applyTypography()
        }
        self.lookupWindow.openAccessibilitySettings = { [weak self] in
            self?.accessibilityAccess.requestAccess()
        }
    }

    internal func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.dockIcon.applyPreference()
        MainMenu.install(in: self.environment.menuHost, actions: self)
        LookupShortcut(registry: self.environment.shortcuts).register { [weak self] in
            _ = self?.shortcutPressed()
        }
        // Only the first launch opens a window, Settings for the initial setup. Later launches, at login too, stay quiet.
        if self.environment.preferences.hasLaunchedBefore == false {
            self.environment.preferences.hasLaunchedBefore = true
            self.settingsWindow.show()
        }
    }

    internal func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // A Dock click brings up the lookup window. Opening the running app again, from Finder or Spotlight, leads to Settings,
        // where the user can also quit.
        switch ReopenSourceReader(events: self.environment.appleEvents, applications: self.environment.runningApplications).read() {
            case .dock:
                self.lookupWindow.reveal()
            case .other:
                self.settingsWindow.show()
        }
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

    @objc internal func showAbout(_ sender: Any?) -> Void {
        self.settingsWindow.show(self.about)
    }

    /// Captures the selection before Interdict activates, then looks it up or opens manual entry with the reason.
    @discardableResult
    internal func shortcutPressed() -> Task<Void, Never> {
        let capture = SelectionCapture(
            source: self.environment.selection, copier: self.environment.copier, clipboard: self.environment.clipboard,
            preferences: self.environment.preferences)
        return Task { [weak self] in
            let start = ContinuousClock.now
            let result = await capture.capture()
            let elapsed = start.duration(to: ContinuousClock.now).milliseconds
            DiagnosticLog.selection.notice(
                "Capture finished: \(result.diagnosticName, privacy: .public) after \(elapsed, privacy: .public) ms")
            self?.show(result)
        }
    }

    internal func show(_ result: SelectionResult) -> Void {
        switch result {
            case .text(let text):
                self.lookupWindow.lookUp(text)
            case .permissionDenied:
                self.lookupWindow.showManualEntry(.permissionDenied)
            case .noSelection:
                self.lookupWindow.showManualEntry(.noSelection)
            case .unreadable:
                self.lookupWindow.showManualEntry(.unreadableSelection)
            case .copyFailed:
                self.lookupWindow.showManualEntry(.copyFailed)
        }
    }
}
