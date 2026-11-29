import AppKit
import ServiceManagement
import Sparkle
import UserNotifications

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
    internal let appleEvents: any AppleEventSenderProviding
    internal let runningApplications: any RunningApplicationLocating
    internal let shortcuts: ShortcutRegistry
    internal let screens: any ScreenLocating
    internal let selection: any SelectionSource
    internal let copier: any SelectionCopying
    internal let clipboard: any PasteboardAccessing
    internal let accessibility: AccessibilityAPI
    /// The keychain item of each model provider's API key, in the order the API Keys tab lists them.
    internal let apiKeys: [ProviderID: KeychainStore]
    internal let modelListings: [any ModelListing]
    internal let registry: ProviderRegistry
    internal let info: AppInfo
    internal let updater: any UpdaterControlling
    /// Sparkle's delegate, kept here because Sparkle and the notification center hold it weakly.
    internal let updateReminder: UpdateReminder
    /// False in Debug builds, so a development build never replaces itself with the published release.
    internal let updatesEnabled: Bool

    #if DEBUG
    internal static let startsUpdater = false
    #else
    internal static let startsUpdater = true
    #endif

    internal static func live() -> AppEnvironment {
        let application = NSApplication.shared
        let apiKeys: [ProviderID: KeychainStore] = [
            .claude: KeychainStore(api: .live, configuration: .claudeAPIKey),
            .openAI: KeychainStore(api: .live, configuration: .openAIAPIKey),
            .mistral: KeychainStore(api: .live, configuration: .mistralAPIKey)
        ]
        // An ephemeral session keeps no cache, cookies, or credentials on disk, so responses never persist.
        let http = URLSession(configuration: .ephemeral)
        let apis: [any ModelAPI] = [
            ClaudeAPI(configuration: .standard), OpenAIAPI(configuration: .standard), MistralAPI(configuration: .standard)
        ]
        var modelProviders: [APIProvider] = []
        for api in apis {
            if let keychain = apiKeys[api.providerID] {
                modelProviders.append(APIProvider(api: api, keychain: keychain, http: http))
            }
        }
        let registry = ProviderRegistry(providers: modelProviders)
        let notificationCenter = UNUserNotificationCenter.current()
        let updateReminder = UpdateReminder(center: notificationCenter, application: application)
        notificationCenter.delegate = updateReminder
        // The updater keeps Sparkle's user driver, so the controller is not needed after it created both.
        let updater = SPUStandardUpdaterController(startingUpdater: Self.startsUpdater, updaterDelegate: nil, userDriverDelegate: updateReminder)
            .updater
        updateReminder.updater = updater
        return AppEnvironment(
            preferences: Preferences(store: UserDefaults.standard), application: application, menuHost: application, terminator: application,
            loginItemService: SMAppService.mainApp, loginItemSettings: SMAppService.self, urlOpener: NSWorkspace.shared,
            pasteboard: NSPasteboard.general,
            notifications: NotificationCenter.default, appleEvents: NSAppleEventManager.shared(),
            runningApplications: SystemRunningApplicationLocator(), shortcuts: .live, screens: SystemScreenLocator(),
            selection: AccessibilitySelectionSource(api: .live), copier: SelectionCopier(pasteboard: NSPasteboard.general, keyboard: .live),
            clipboard: NSPasteboard.general,
            accessibility: .live, apiKeys: apiKeys, modelListings: modelProviders, registry: registry, info: AppInfo(bundle: .main),
            updater: updater, updateReminder: updateReminder, updatesEnabled: Self.startsUpdater)
    }
}
