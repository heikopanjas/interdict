import AppKit
import Foundation
import Security
import Testing

@testable import Interdict

@MainActor
struct ClaudeSettingsViewControllerTests {
    let test = TestEnvironment()

    func makeController() -> ClaudeSettingsViewController {
        let controller = ClaudeSettingsViewController(keychain: self.test.keychain)
        _ = controller.view
        return controller
    }

    @Test func archivedControllersAreNotSupported() {
        #expect(ClaudeSettingsViewController(coder: NSCoder()) == nil)
        #expect(self.makeController().paneTitle == "Claude")
        #expect(self.makeController().paneSymbolName == "key")
    }

    @Test func storedKeyShowsOnlyItsLastFourCharacters() {
        self.test.storeKey("sk-ant-api03-secret-wxyz")
        let controller = self.makeController()
        #expect(controller.storedKeyLabel.stringValue == "Stored key: •••• wxyz")
        #expect(controller.storedKeyLabel.stringValue.contains("secret") == false)
        #expect(controller.removeButton.isEnabled == true)
    }

    @Test func noKeyDisablesRemove() {
        let controller = self.makeController()
        #expect(controller.storedKeyLabel.stringValue == "No key is stored.")
        #expect(controller.removeButton.isEnabled == false)
    }

    @Test func unreadableKeychainIsShown() {
        self.test.keychainFake.copyStatus = errSecMissingEntitlement
        let controller = self.makeController()
        #expect(controller.storedKeyLabel.stringValue == "Interdict could not read the keychain.")
        #expect(controller.removeButton.isEnabled == false)
    }

    @Test func saveStoresTheTrimmedKeyAndClearsTheField() throws {
        let controller = self.makeController()
        controller.keyField.stringValue = "  sk-ant-api03-new-key1 \n"
        controller.saveKey(controller.saveButton)
        let item = try #require(self.test.keychainFake.addedItems.first)
        #expect(item[kSecValueData as String] as? Data == Data("sk-ant-api03-new-key1".utf8))
        #expect(controller.keyField.stringValue.isEmpty == true)
        #expect(controller.messageLabel.stringValue == "The key is saved.")
    }

    @Test(arguments: [("   ", "Enter a key first."), ("sk-ant-oat01-token", "This is a Claude subscription token.")])
    func unusableKeysAreNotSaved(input: String, message: String) {
        let controller = self.makeController()
        controller.keyField.stringValue = input
        controller.saveKey(nil)
        #expect(self.test.keychainFake.addedItems.isEmpty == true)
        #expect(self.test.keychainFake.updateQueries.isEmpty == true)
        #expect(controller.messageLabel.stringValue.hasPrefix(message) == true)
    }

    @Test func failedSaveIsShown() {
        self.test.keychainFake.addStatus = errSecMissingEntitlement
        let controller = self.makeController()
        controller.keyField.stringValue = "sk-ant-api03-key"
        controller.saveKey(nil)
        #expect(controller.messageLabel.stringValue == "Interdict could not save the key in the keychain.")
    }

    @Test func removeDeletesTheKey() {
        self.test.storeKey("sk-ant-api03-key")
        let controller = self.makeController()
        controller.removeKey(controller.removeButton)
        #expect(self.test.keychainFake.deleteQueries.count == 1)
        #expect(controller.messageLabel.stringValue == "The key is removed.")
    }

    @Test func failedRemoveIsShown() {
        self.test.keychainFake.deleteStatus = errSecMissingEntitlement
        let controller = self.makeController()
        controller.removeKey(nil)
        #expect(controller.messageLabel.stringValue == "Interdict could not remove the key from the keychain.")
    }
}
