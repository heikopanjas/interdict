import ApplicationServices

/// The Accessibility functions used to read the selected text of other apps, replaceable in tests.
internal struct AccessibilityAPI: Sendable {
    internal static let live = AccessibilityAPI(
        isProcessTrusted: AXIsProcessTrustedWithOptions, createSystemWide: AXUIElementCreateSystemWide,
        copyAttributeValue: AXUIElementCopyAttributeValue,
        setMessagingTimeout: AXUIElementSetMessagingTimeout)

    internal let isProcessTrusted: @Sendable (CFDictionary?) -> Bool
    internal let createSystemWide: @Sendable () -> AXUIElement
    internal let copyAttributeValue: @Sendable (AXUIElement, CFString, UnsafeMutablePointer<CFTypeRef?>) -> AXError
    internal let setMessagingTimeout: @Sendable (AXUIElement, Float) -> AXError
}
