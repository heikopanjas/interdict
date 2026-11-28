import Foundation

@testable import Interdict

/// Provides a fixed Apple event.
@MainActor
final class AppleEventProviderStub: AppleEventProviding {
    var currentAppleEvent: NSAppleEventDescriptor?

    init(event: NSAppleEventDescriptor? = nil) {
        self.currentAppleEvent = event
    }
}
