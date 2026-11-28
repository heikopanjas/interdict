import AppKit
import Foundation
import Security
import Testing

@testable import Interdict

@MainActor
struct APIKeysViewControllerTests {
    let test = TestEnvironment()

    func makeRow(_ provider: ProviderID = .claude) -> APIKeyRow {
        let row = APIKeyRow(provider: provider, keychain: self.test.keychain)
        row.refresh()
        return row
    }

    @Test func paneListsOneRowPerProvider() {
        #expect(APIKeysViewController(coder: NSCoder()) == nil)
        let rows = ProviderID.allCases.map { APIKeyRow(provider: $0, keychain: self.test.keychain) }
        let controller = APIKeysViewController(rows: rows)
        #expect(controller.paneTitle == "API Keys")
        #expect(controller.paneSymbolName == "key")
        self.test.storeKey("sk-test-wxyz")
        _ = controller.view
        #expect(rows.map(\.statusLabel.stringValue) == Array(repeating: "Stored key: •••• wxyz", count: 3))
        #expect(rows.map(\.keyField.placeholderString) == ["Claude API key", "OpenAI API key", "Mistral API key"])
        let fields = controller.view.subviews(of: NSSecureTextField.self)
        #expect(fields.count == 3)
    }

    @Test func storedKeyShowsOnlyItsLastFourCharacters() {
        self.test.storeKey("sk-ant-api03-secret-wxyz")
        let row = self.makeRow()
        #expect(row.statusLabel.stringValue == "Stored key: •••• wxyz")
        #expect(row.statusLabel.stringValue.contains("secret") == false)
        #expect(row.removeButton.isEnabled == true)
    }

    @Test func noKeyDisablesRemove() {
        let row = self.makeRow()
        #expect(row.statusLabel.stringValue == "No key is stored.")
        #expect(row.removeButton.isEnabled == false)
    }

    @Test func unreadableKeychainIsShown() {
        self.test.keychainFake.copyStatus = errSecMissingEntitlement
        let row = self.makeRow()
        #expect(row.statusLabel.stringValue == "Interdict could not read the keychain.")
        #expect(row.removeButton.isEnabled == false)
    }

    @Test func saveStoresTheTrimmedKeyClearsTheFieldAndReportsTheChange() throws {
        let row = self.makeRow(.openAI)
        var changes = 0
        row.onChange = { changes += 1 }
        row.keyField.stringValue = "  sk-proj-new-key1 \n"
        row.saveKey(row.saveButton)
        let item = try #require(self.test.keychainFake.addedItems.first)
        #expect(item[kSecValueData as String] as? Data == Data("sk-proj-new-key1".utf8))
        #expect(row.keyField.stringValue.isEmpty == true)
        #expect(changes == 1)
    }

    @Test(arguments: [("   ", "Enter a key first."), ("sk-ant-oat01-token", "This is a Claude subscription token.")])
    func unusableClaudeKeysAreNotSaved(input: String, message: String) {
        let row = self.makeRow()
        row.keyField.stringValue = input
        row.saveKey(nil)
        #expect(self.test.keychainFake.addedItems.isEmpty == true)
        #expect(self.test.keychainFake.updateQueries.isEmpty == true)
        #expect(row.statusLabel.stringValue.hasPrefix(message) == true)
    }

    @Test func otherProvidersAcceptAnyKeyShape() {
        let row = self.makeRow(.mistral)
        row.keyField.stringValue = "sk-ant-oat01-token"
        row.saveKey(nil)
        #expect(self.test.keychainFake.addedItems.count == 1)
    }

    @Test func failedSaveIsShown() {
        self.test.keychainFake.addStatus = errSecMissingEntitlement
        let row = self.makeRow()
        var changes = 0
        row.onChange = { changes += 1 }
        row.keyField.stringValue = "sk-ant-api03-key"
        row.saveKey(nil)
        #expect(row.statusLabel.stringValue == "Interdict could not save the key in the keychain.")
        #expect(changes == 0)
    }

    @Test func removeDeletesTheKeyAndReportsTheChange() {
        self.test.storeKey("sk-ant-api03-key")
        let row = self.makeRow()
        var changes = 0
        row.onChange = { changes += 1 }
        row.removeKey(row.removeButton)
        #expect(self.test.keychainFake.deleteQueries.count == 1)
        #expect(changes == 1)
    }

    @Test func failedRemoveIsShown() {
        self.test.keychainFake.deleteStatus = errSecMissingEntitlement
        let row = self.makeRow()
        row.removeKey(nil)
        #expect(row.statusLabel.stringValue == "Interdict could not remove the key from the keychain.")
    }
}
