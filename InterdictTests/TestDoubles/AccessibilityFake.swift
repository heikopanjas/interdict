import ApplicationServices
import Foundation

@testable import Interdict

/// A fake Accessibility API with a configurable focused element and selection, recording trust checks and timeouts.
final class AccessibilityFake: @unchecked Sendable {
    var isTrusted = true
    var focusError = AXError.success
    var focusedValue: CFTypeRef? = AXUIElementCreateApplication(getpid())
    var selectionError = AXError.success
    var selectedValue: CFTypeRef? = "yield" as CFString
    private(set) var trustOptions: [NSDictionary?] = []
    private(set) var timeouts: [Float] = []
    private(set) var requestedAttributes: [String] = []

    var api: AccessibilityAPI {
        return AccessibilityAPI(
            isProcessTrusted: { options in
                self.trustOptions.append(options as NSDictionary?)
                return self.isTrusted
            },
            createSystemWide: {
                return AXUIElementCreateSystemWide()
            },
            copyAttributeValue: { _, attribute, value in
                self.requestedAttributes.append(attribute as String)
                if attribute as String == kAXFocusedUIElementAttribute {
                    value.pointee = self.focusedValue
                    return self.focusError
                }
                value.pointee = self.selectedValue
                return self.selectionError
            },
            setMessagingTimeout: { _, timeout in
                self.timeouts.append(timeout)
                return .success
            })
    }
}
