import ApplicationServices
import Foundation

/// Reads the selected text of the focused element through the Accessibility API, off the main actor and with a bounded wait.
internal struct AccessibilitySelectionSource: SelectionSource {
    /// How long one Accessibility call may wait for the active app. A capture makes two calls.
    internal static let messagingTimeout: Float = 0.25

    internal let api: AccessibilityAPI

    internal func captureSelection() async -> SelectionResult {
        return self.readSelection()
    }

    internal func readSelection() -> SelectionResult {
        guard self.api.isProcessTrusted(nil) == true else {
            return .permissionDenied
        }
        let systemWide = self.api.createSystemWide()
        _ = self.api.setMessagingTimeout(systemWide, Self.messagingTimeout)

        var focusedValue: CFTypeRef?
        let focusError = self.api.copyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focusedValue)
        guard focusError == .success else {
            return Self.result(for: focusError)
        }
        guard let focused = focusedValue else {
            return .unreadable
        }
        guard CFGetTypeID(focused) == AXUIElementGetTypeID() else {
            return .unreadable
        }
        // The type ID check above makes this cast safe. CoreFoundation types cannot be cast conditionally.
        let element = unsafeDowncast(focused, to: AXUIElement.self)

        var selectedValue: CFTypeRef?
        let selectionError = self.api.copyAttributeValue(element, kAXSelectedTextAttribute as CFString, &selectedValue)
        guard selectionError == .success else {
            return Self.result(for: selectionError)
        }
        guard let text = selectedValue as? String else {
            return .unreadable
        }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            return .noSelection
        }
        return .text(text)
    }

    internal static func result(for error: AXError) -> SelectionResult {
        if error == .noValue {
            return .noSelection
        }
        if error == .apiDisabled {
            return .permissionDenied
        }
        return .unreadable
    }
}
