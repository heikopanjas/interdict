import AppKit
import ServiceManagement

/// Every dependency of the app, as protocols. `live()` is the only place that names the real system objects.
@MainActor
internal struct AppEnvironment {
    internal let preferences: Preferences
    internal let application: any ActivationPolicyControlling
    internal let menuHost: any MainMenuHosting
    internal let terminator: any ApplicationTerminating
    internal let loginItemService: any LoginItemControlling
    internal let loginItemSettings: any LoginItemSettingsOpening.Type
    internal let urlOpener: any URLOpening
    internal let pasteboard: any PasteboardWriting
    internal let notifications: any NotificationObserving
    internal let appleEvents: any AppleEventProviding
    internal let shortcuts: ShortcutRegistry
    internal let screens: any ScreenLocating
    internal let selection: any SelectionSource
    internal let copier: any SelectionCopying
    internal let clipboard: any PasteboardAccessing
    internal let accessibility: AccessibilityAPI
    internal let keychain: KeychainStore
    internal let registry: ProviderRegistry
    internal let typography: Typography

    internal static func live() -> AppEnvironment {
        let application = NSApplication.shared
        let keychain = KeychainStore(api: .live, configuration: .claudeAPIKey)
        // An ephemeral session keeps no cache, cookies, or credentials on disk, so responses never persist.
        let http = URLSession(configuration: .ephemeral)
        let registry = ProviderRegistry(providers: [
            ClaudeProvider(keychain: keychain, http: http, configuration: .standard),
            DictionaryProvider(dictionary: .live)
        ])
        return AppEnvironment(
            preferences: Preferences(store: UserDefaults.standard), application: application, menuHost: application, terminator: application,
            loginItemService: SMAppService.mainApp, loginItemSettings: SMAppService.self, urlOpener: NSWorkspace.shared,
            pasteboard: NSPasteboard.general,
            notifications: NotificationCenter.default, appleEvents: NSAppleEventManager.shared(), shortcuts: .live, screens: SystemScreenLocator(),
            selection: AccessibilitySelectionSource(api: .live), copier: SelectionCopier(pasteboard: NSPasteboard.general, keyboard: .live),
            clipboard: NSPasteboard.general,
            accessibility: .live, keychain: keychain, registry: registry,
            typography: Typography())
    }
}
