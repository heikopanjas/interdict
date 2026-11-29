import AppKit

/// One provider's API key in the API Keys tab: entry, save, remove, and the masked stored key.
@MainActor
internal final class APIKeyRow: NSObject {
    internal let provider: ProviderID
    internal let keyField = NSSecureTextField()
    internal let saveButton = NSButton(title: String(localized: "Save"), target: nil, action: nil)
    internal let removeButton = NSButton(title: String(localized: "Remove"), target: nil, action: nil)
    internal let statusLabel = SettingsLayout.note("")
    /// Called after the stored key changed, so model lists can reload.
    internal var onChange: () -> Void = {}

    private let keychain: KeychainStore

    internal init(provider: ProviderID, keychain: KeychainStore) {
        self.provider = provider
        self.keychain = keychain
        super.init()
        self.keyField.placeholderString = String(localized: "\(provider.displayName) API key")
        self.keyField.setAccessibilityLabel(String(localized: "\(provider.displayName) API Key"))
        self.saveButton.target = self
        self.saveButton.action = #selector(self.saveKey(_:))
        self.removeButton.target = self
        self.removeButton.action = #selector(self.removeKey(_:))
    }

    /// The key field and its buttons on one line.
    internal var controls: NSStackView {
        let stack = NSStackView(views: [self.keyField, self.saveButton, self.removeButton])
        stack.spacing = 8
        self.keyField.widthAnchor.constraint(equalToConstant: 240).isActive = true
        return stack
    }

    internal func refresh() -> Void {
        do {
            self.showStoredKey(try self.keychain.readKey())
        }
        catch {
            self.statusLabel.stringValue = String(localized: "Interdict could not read the keychain.")
            self.removeButton.isEnabled = false
        }
    }

    @objc internal func saveKey(_ sender: Any?) -> Void {
        let key = APIKeyFormat.normalized(self.keyField.stringValue)
        if key.isEmpty == true {
            self.statusLabel.stringValue = String(localized: "Enter a key first.")
            return
        }
        if self.provider == .claude {
            if APIKeyFormat.isSubscriptionToken(key) == true {
                self.statusLabel.stringValue = String(
                    localized: "This is a Claude subscription token. Interdict needs an API key from the Claude Console.")
                return
            }
        }
        do {
            try self.keychain.saveKey(key)
            self.keyField.stringValue = ""
            self.refresh()
            self.onChange()
        }
        catch {
            self.statusLabel.stringValue = String(localized: "Interdict could not save the key in the keychain.")
        }
    }

    @objc internal func removeKey(_ sender: Any?) -> Void {
        do {
            try self.keychain.removeKey()
            self.refresh()
            self.onChange()
        }
        catch {
            self.statusLabel.stringValue = String(localized: "Interdict could not remove the key from the keychain.")
        }
    }

    private func showStoredKey(_ key: String?) -> Void {
        guard let key = key else {
            self.statusLabel.stringValue = String(localized: "No key is stored.")
            self.removeButton.isEnabled = false
            return
        }
        self.statusLabel.stringValue = String(localized: "Stored key: \(APIKeyFormat.masked(key))")
        self.removeButton.isEnabled = true
    }
}
