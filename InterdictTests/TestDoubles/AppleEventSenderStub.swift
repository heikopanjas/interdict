import Foundation

@testable import Interdict

/// Reports a fixed sender for the current Apple event.
@MainActor
final class AppleEventSenderStub: AppleEventSenderProviding {
    var currentAppleEventSender: pid_t?

    init(sender: pid_t? = nil) {
        self.currentAppleEventSender = sender
    }
}
