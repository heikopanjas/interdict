@testable import Interdict

/// Counts requests to open the Login Items settings instead of opening System Settings.
@MainActor
enum LoginItemSettingsOpenerSpy: LoginItemSettingsOpening {
    private(set) static var openCount = 0

    static func openSystemSettingsLoginItems() {
        Self.openCount += 1
    }
}
