import AppKit

/// Reads and changes the app's activation policy and activates the app. `NSApplication` is the live controller.
@MainActor
internal protocol ActivationPolicyControlling: AnyObject {
    func activationPolicy() -> NSApplication.ActivationPolicy
    func setActivationPolicy(_ activationPolicy: NSApplication.ActivationPolicy) -> Bool
    func activate()
}
