import ApplicationServices
import Foundation

/// The Accessibility permission: its status, and the user action that asks for it.
@MainActor
internal struct AccessibilityAccess {
    internal static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    /// The value of `kAXTrustedCheckOptionPrompt`. Swift 6 treats the imported global as shared mutable state.
    internal static let promptOption = "AXTrustedCheckOptionPrompt"

    internal let api: AccessibilityAPI
    internal let urlOpener: any URLOpening

    /// Checks the permission without prompting.
    internal var isTrusted: Bool {
        return self.api.isProcessTrusted(nil)
    }

    /// Asks macOS to add Interdict to the Accessibility list and opens that pane. Only a user action may call this.
    internal func requestAccess() -> Void {
        let options = [Self.promptOption: true] as CFDictionary
        _ = self.api.isProcessTrusted(options)
        if let url = Self.settingsURL {
            self.urlOpener.open(url)
        }
    }
}
