import CoreServices
import Foundation

extension NSAppleEventManager: AppleEventSenderProviding {
    // Only events that macOS delivers carry a sender. A descriptor built in code cannot, so this adapter is the test seam.
    internal var currentAppleEventSender: pid_t? {
        return self.currentAppleEvent?.attributeDescriptor(forKeyword: keySenderPIDAttr)?.int32Value
    }
}
