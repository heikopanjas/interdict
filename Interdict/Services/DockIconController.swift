import AppKit

/// Shows or hides the Dock icon by switching the activation policy, and remembers the choice.
@MainActor
internal final class DockIconController {
    private let preferences: Preferences
    private let application: any ActivationPolicyControlling

    internal init(preferences: Preferences, application: any ActivationPolicyControlling) {
        self.preferences = preferences
        self.application = application
    }

    /// Whether the Dock icon is visible right now, whatever the preference says.
    internal var isDockIconVisible: Bool {
        return self.application.activationPolicy() == .regular
    }

    /// Applies the saved preference at launch, without activating the app.
    internal func applyPreference() -> Void {
        _ = self.application.setActivationPolicy(Self.policy(showsDockIcon: self.preferences.showsDockIcon))
    }

    /// Saves and applies the choice, then activates the app so its windows stay in front.
    internal func setShowsDockIcon(_ showsDockIcon: Bool) -> Void {
        self.preferences.showsDockIcon = showsDockIcon
        _ = self.application.setActivationPolicy(Self.policy(showsDockIcon: showsDockIcon))
        self.application.activate()
    }

    private static func policy(showsDockIcon: Bool) -> NSApplication.ActivationPolicy {
        return (showsDockIcon == true) ? .regular : .accessory
    }
}
