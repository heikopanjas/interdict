import AppKit
import Security

@testable import Interdict

/// An app environment built entirely from doubles, with handles on each of them.
@MainActor
final class TestEnvironment {
    let store = KeyValueStoreDouble()
    let application = ActivationPolicySpy()
    let menuHost = MenuHostSpy()
    let terminator = TerminatorSpy()
    let loginItem = LoginItemServiceDouble()
    let urlOpener = URLOpenerSpy()
    let pasteboard = PasteboardSpy()
    let notifications = NotificationCenter()
    let appleEvents = AppleEventSenderStub()
    var runningApplications = RunningApplicationLocatorStub()
    let shortcuts = ShortcutRegistrySpy()
    var screens = ScreenLocatorStub(visibleFrame: NSRect(x: 0, y: 0, width: 1200, height: 900))
    var selection: any SelectionSource = SelectionSourceStub(result: .noSelection)
    var copier = SelectionCopierStub(text: nil)
    let clipboard = TemporaryPasteboard()
    let accessibility = AccessibilityFake()
    let keychainFake = SecItemFake()
    var providers: [any LookupProvider] = [
        StubProvider(
            id: .claude,
            result: .success(.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], reliability: 90)))
    ]

    var modelListings: [any ModelListing] = []
    let updater = UpdaterSpy()
    let notificationCenter = UserNotificationCenterFake()
    lazy var updateReminder = UpdateReminder(center: self.notificationCenter, application: self.application)

    lazy var preferences = Preferences(store: self.store)

    var environment: AppEnvironment {
        return AppEnvironment(
            preferences: self.preferences, application: self.application, menuHost: self.menuHost, terminator: self.terminator,
            loginItemService: self.loginItem, loginItemSettings: LoginItemSettingsOpenerSpy.self, urlOpener: self.urlOpener,
            pasteboard: self.pasteboard,
            notifications: self.notifications, appleEvents: self.appleEvents,
            runningApplications: self.runningApplications, shortcuts: self.shortcuts.registry, screens: self.screens,
            selection: self.selection, copier: self.copier, clipboard: self.clipboard.pasteboard, accessibility: self.accessibility.api,
            apiKeys: [.claude: self.keychain], modelListings: self.modelListings,
            registry: ProviderRegistry(providers: self.providers), info: AboutSettingsViewControllerTests.info, updater: self.updater,
            updateReminder: self.updateReminder, updatesEnabled: true)
    }

    var keychain: KeychainStore {
        return KeychainStore(api: self.keychainFake.api, configuration: .claudeAPIKey)
    }

    /// Stores a key in the fake keychain, as a successful read returns it.
    func storeKey(_ key: String) {
        self.keychainFake.copyStatus = errSecSuccess
        self.keychainFake.copyResult = Data(key.utf8) as CFData
    }

    var accessibilityAccess: AccessibilityAccess {
        return AccessibilityAccess(api: self.accessibility.api, urlOpener: self.urlOpener)
    }

    func makeGeneralSettings() -> GeneralSettingsViewController {
        let dockIcon = DockIconController(preferences: self.preferences, application: self.application)
        let loginItem = LoginItemController(service: self.loginItem, settingsOpener: LoginItemSettingsOpenerSpy.self)
        return GeneralSettingsViewController(
            preferences: self.preferences, dockIcon: dockIcon, loginItem: loginItem, accessibility: self.accessibilityAccess,
            terminator: self.terminator)
    }

    func makeLookupWindow() -> LookupWindowController {
        return LookupWindowController(
            registry: ProviderRegistry(providers: self.providers), preferences: self.preferences, screens: self.screens,
            application: self.application, pasteboard: self.pasteboard)
    }
}
