import KeyboardShortcuts
import Testing

@testable import Interdict

@MainActor
struct LookupShortcutTests {
    @Test func lookupShortcutStartsAsControlOptionCommandD() {
        #expect(KeyboardShortcuts.Name.lookup.initialShortcut == KeyboardShortcuts.Shortcut(.d, modifiers: [.control, .option, .command]))
    }

    @Test func registerInstallsTheHandlerForTheLookupName() {
        let spy = ShortcutRegistrySpy()
        var presses = 0
        LookupShortcut(registry: spy.registry).register {
            presses += 1
        }
        spy.press(.lookup)
        #expect(presses == 1)
    }
}
