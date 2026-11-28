import AppKit
import Testing

@testable import Interdict

@MainActor
struct AppDelegateTests {
    @Test func hostApplicationUsesAppDelegate() {
        #expect(NSApplication.shared.delegate is AppDelegate)
    }
}
