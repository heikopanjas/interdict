import Foundation

/// Provides the process that sent the Apple event the app is currently handling. `NSAppleEventManager` is the live provider.
@MainActor
internal protocol AppleEventSenderProviding: AnyObject {
    var currentAppleEventSender: pid_t? { get }
}
