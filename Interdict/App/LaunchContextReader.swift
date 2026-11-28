import CoreServices
import Foundation

/// Tells a login-item launch apart from an explicit one, using the Apple event that opened the app.
@MainActor
internal struct LaunchContextReader {
    internal let events: any AppleEventProviding

    internal func read() -> LaunchContext {
        return Self.launchContext(of: self.events.currentAppleEvent)
    }

    internal static func launchContext(of event: NSAppleEventDescriptor?) -> LaunchContext {
        guard let event = event else {
            return .explicit
        }
        guard event.eventID == kAEOpenApplication else {
            return .explicit
        }
        guard let property = event.paramDescriptor(forKeyword: keyAEPropData) else {
            return .explicit
        }
        if property.enumCodeValue == keyAELaunchedAsLogInItem {
            return .loginItem
        }
        return .explicit
    }
}
