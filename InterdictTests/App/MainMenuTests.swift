import AppKit
import Testing

@testable import Interdict

@MainActor
struct MainMenuTests {
    let host = MenuHostSpy()
    let actions = MenuActionsSpy()

    init() {
        MainMenu.install(in: self.host, actions: self.actions)
    }

    func item(_ title: String) -> NSMenuItem? {
        for menuItem in self.host.mainMenu?.items ?? [] {
            if let item = menuItem.submenu?.item(withTitle: title) {
                return item
            }
        }
        return nil
    }

    @Test func menusAreInTheStandardOrder() {
        #expect(self.host.mainMenu?.items.map(\.title) == ["Interdict", "File", "Edit", "Window"])
        #expect(self.host.windowsMenu?.title == "Window")
    }

    @Test(arguments: [
        ("Settings…", ","), ("New Lookup", "n"), ("Quit Interdict", "q"), ("Close", "w"), ("Copy", "c"), ("Paste", "v"), ("Select All", "a"),
        ("Undo", "z"), ("Minimize", "m")
    ])
    func itemHasItsKeyEquivalent(title: String, key: String) throws {
        let item = try #require(self.item(title))
        #expect(item.keyEquivalent == key)
    }

    @Test func pasteAndMatchStyleUsesOptionShiftCommandV() throws {
        let item = try #require(self.item("Paste and Match Style"))
        #expect(item.keyEquivalentModifierMask == [.command, .option, .shift])
        #expect(item.action == #selector(NSTextView.pasteAsPlainText(_:)))
    }

    @Test func appActionsTargetTheDelegate() throws {
        let settings = try #require(self.item("Settings…"))
        let newLookup = try #require(self.item("New Lookup"))
        let about = try #require(self.item("About Interdict"))
        for item in [settings, newLookup, about] {
            #expect(item.target === self.actions)
            _ = NSApplication.shared.sendAction(try #require(item.action), to: item.target, from: item)
        }
        #expect(self.actions.showSettingsCount == 1)
        #expect(self.actions.newLookupCount == 1)
        #expect(self.actions.showAboutCount == 1)
    }

    @Test func standardActionsGoToTheResponderChain() throws {
        let quit = try #require(self.item("Quit Interdict"))
        #expect(quit.target == nil)
        #expect(quit.action == #selector(NSApplication.terminate(_:)))
    }
}
