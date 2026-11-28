import AppKit

/// The Claude tab: enter, replace, or remove the API key. The key is never shown again, only its last four characters.
@MainActor
internal final class ClaudeSettingsViewController: NSViewController, SettingsPane {
    internal let keyField = NSSecureTextField()
    internal let saveButton = NSButton(title: String(localized: "Save Key"), target: nil, action: nil)
    internal let removeButton = NSButton(title: String(localized: "Remove Key"), target: nil, action: nil)
    internal let storedKeyLabel = NSTextField(labelWithString: "")
    internal let messageLabel = NSTextField(wrappingLabelWithString: "")

    private let keychain: KeychainStore

    internal init(keychain: KeychainStore) {
        self.keychain = keychain
        super.init(nibName: nil, bundle: nil)
    }

    internal required init?(coder: NSCoder) {
        return nil
    }

    internal var paneTitle: String {
        return String(localized: "Claude")
    }

    internal var paneSymbolName: String {
        return "key"
    }

    override internal func loadView() {
        self.keyField.placeholderString = String(localized: "sk-ant-api…")
        self.keyField.setAccessibilityLabel(String(localized: "Claude API Key"))
        self.saveButton.target = self
        self.saveButton.action = #selector(self.saveKey(_:))
        self.removeButton.target = self
        self.removeButton.action = #selector(self.removeKey(_:))
        self.storedKeyLabel.textColor = .secondaryLabelColor
        self.messageLabel.preferredMaxLayoutWidth = 320
        let note = NSTextField(
            wrappingLabelWithString: String(
                localized:
                    "Use an API key from the Claude Console. Interdict keeps it in your keychain and uses it for translations and explanations."))
        note.textColor = .secondaryLabelColor
        note.preferredMaxLayoutWidth = 320
        let buttons = NSStackView(views: [self.saveButton, self.removeButton])

        let grid = NSGridView(views: [
            [NSTextField(labelWithString: String(localized: "Claude API Key:")), self.keyField],
            [NSGridCell.emptyContentView, buttons],
            [NSGridCell.emptyContentView, self.storedKeyLabel],
            [NSGridCell.emptyContentView, self.messageLabel],
            [NSGridCell.emptyContentView, note]
        ])
        grid.column(at: 0).xPlacement = .trailing
        grid.column(at: 1).width = 320
        grid.rowSpacing = 10
        self.view = SettingsLayout.container(for: grid)
        self.refresh()
    }

    internal func refresh() -> Void {
        do {
            let key = try self.keychain.readKey()
            self.showStoredKey(key)
        }
        catch {
            self.storedKeyLabel.stringValue = String(localized: "Interdict could not read the keychain.")
            self.removeButton.isEnabled = false
        }
    }

    @objc internal func saveKey(_ sender: Any?) -> Void {
        let key = APIKeyFormat.normalized(self.keyField.stringValue)
        if key.isEmpty == true {
            self.messageLabel.stringValue = String(localized: "Enter a key first.")
            return
        }
        if APIKeyFormat.isSubscriptionToken(key) == true {
            self.messageLabel.stringValue = String(
                localized: "This is a Claude subscription token. Interdict needs an API key from the Claude Console.")
            return
        }
        do {
            try self.keychain.saveKey(key)
            self.keyField.stringValue = ""
            self.messageLabel.stringValue = String(localized: "The key is saved.")
        }
        catch {
            self.messageLabel.stringValue = String(localized: "Interdict could not save the key in the keychain.")
        }
        self.refresh()
    }

    @objc internal func removeKey(_ sender: Any?) -> Void {
        do {
            try self.keychain.removeKey()
            self.messageLabel.stringValue = String(localized: "The key is removed.")
        }
        catch {
            self.messageLabel.stringValue = String(localized: "Interdict could not remove the key from the keychain.")
        }
        self.refresh()
    }

    private func showStoredKey(_ key: String?) -> Void {
        guard let key = key else {
            self.storedKeyLabel.stringValue = String(localized: "No key is stored.")
            self.removeButton.isEnabled = false
            return
        }
        self.storedKeyLabel.stringValue = String(localized: "Stored key: \(APIKeyFormat.masked(key))")
        self.removeButton.isEnabled = true
    }
}
