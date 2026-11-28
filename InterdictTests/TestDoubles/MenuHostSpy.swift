import AppKit

@testable import Interdict

/// Receives the installed menus instead of the test host.
@MainActor
final class MenuHostSpy: MainMenuHosting {
    var mainMenu: NSMenu?
    var windowsMenu: NSMenu?
}
