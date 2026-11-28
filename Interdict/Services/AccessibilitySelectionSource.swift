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
        DiagnosticLog.selection.notice("Selected text attribute: error \(selectionError.rawValue, privacy: .public)")
        if selectionError == .success {
            if let text = Self.nonBlankText(selectedValue) {
                return .text(text)
            }
        }
        else if Self.isMissingAttribute(selectionError) == false {
            return Self.result(for: selectionError)
        }
        // Some apps expose only the selected range. Its length also tells "nothing selected" apart from "not shared".
        return self.readSelectionByRange(of: element)
    }

    private func readSelectionByRange(of element: AXUIElement) -> SelectionResult {
        var rangeValue: CFTypeRef?
        let rangeError = self.api.copyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeValue)
        DiagnosticLog.selection.notice("Selected range attribute: error \(rangeError.rawValue, privacy: .public)")
        guard rangeError == .success else {
            return .unreadable
        }
        guard let range = rangeValue else {
            return .unreadable
        }
        guard let selectedRange = Self.range(of: range) else {
            return .unreadable
        }
        DiagnosticLog.selection.notice("Selected range length: \(selectedRange.length, privacy: .public)")
        if selectedRange.length == 0 {
            return .noSelection
        }
        var stringValue: CFTypeRef?
        guard
            self.api.copyParameterizedAttributeValue(element, kAXStringForRangeParameterizedAttribute as CFString, range, &stringValue) == .success
        else {
            return .unreadable
        }
        guard let text = Self.nonBlankText(stringValue) else {
            return .noSelection
        }
        return .text(text)
    }

    /// The selected range, when the value is an AXValue that holds a range.
    internal static func range(of value: CFTypeRef) -> CFRange? {
        guard CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        // The type ID check above makes this cast safe. CoreFoundation types cannot be cast conditionally.
        let axValue = unsafeDowncast(value, to: AXValue.self)
        var range = CFRange()
        guard AXValueGetValue(axValue, .cfRange, &range) == true else {
            return nil
        }
        return range
    }

    private static func nonBlankText(_ value: CFTypeRef?) -> String? {
        guard let text = value as? String else {
            return nil
        }
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true {
            return nil
        }
        return text
    }

    /// The app does not report this attribute, so another way of reading the selection may still work.
    private static func isMissingAttribute(_ error: AXError) -> Bool {
        if error == .noValue {
            return true
        }
        return error == .attributeUnsupported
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
