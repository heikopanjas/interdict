import Foundation

/// Provides the Apple event the app is currently handling. `NSAppleEventManager` is the live provider.
@MainActor
internal protocol AppleEventProviding: AnyObject {
    var currentAppleEvent: NSAppleEventDescriptor? { get }
}
