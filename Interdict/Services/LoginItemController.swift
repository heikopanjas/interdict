import ServiceManagement

/// Turns launch at login on and off. macOS is the source of truth, so the status is always read back from it.
@MainActor
internal final class LoginItemController {
    /// The description of the last failed change, cleared by the next successful one.
    internal private(set) var lastError: String?

    private let service: any LoginItemControlling
    private let settingsOpener: any LoginItemSettingsOpening.Type

    internal init(service: any LoginItemControlling, settingsOpener: any LoginItemSettingsOpening.Type) {
        self.service = service
        self.settingsOpener = settingsOpener
    }

    internal var status: LoginItemStatus {
        return Self.status(for: self.service.status)
    }

    internal func setEnabled(_ enabled: Bool) -> Void {
        do {
            if enabled == true {
                try self.service.register()
            }
            else {
                try self.service.unregister()
            }
            self.lastError = nil
        }
        catch {
            self.lastError = error.localizedDescription
        }
    }

    internal func openLoginItemsSettings() -> Void {
        self.settingsOpener.openSystemSettingsLoginItems()
    }

    internal static func status(for status: SMAppService.Status) -> LoginItemStatus {
        switch status {
            case .enabled:
                return .enabled
            case .notRegistered:
                return .disabled
            case .requiresApproval:
                return .requiresApproval
            case .notFound:
                return .notFound
            @unknown default:
                return .disabled
        }
    }
}
