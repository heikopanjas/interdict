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
    var rangeError = AXError.attributeUnsupported
    var rangeValue: CFTypeRef?
    var stringForRangeError = AXError.success
    var stringForRangeValue: CFTypeRef? = "yield" as CFString
    private(set) var trustOptions: [NSDictionary?] = []
    private(set) var timeouts: [Float] = []
    private(set) var requestedAttributes: [String] = []

    /// Makes the app report a selected range of the given length.
    func reportRange(length: Int) {
        var range = CFRange(location: 0, length: length)
        self.rangeError = .success
        self.rangeValue = AXValueCreate(.cfRange, &range)
    }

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
                if attribute as String == kAXSelectedTextRangeAttribute {
                    value.pointee = self.rangeValue
                    return self.rangeError
                }
                value.pointee = self.selectedValue
                return self.selectionError
            },
            copyParameterizedAttributeValue: { _, attribute, _, value in
                self.requestedAttributes.append(attribute as String)
                value.pointee = self.stringForRangeValue
                return self.stringForRangeError
            },
            setMessagingTimeout: { _, timeout in
                self.timeouts.append(timeout)
                return .success
            })
    }
}
