import AppKit
import KeyboardShortcuts

/// The General tab: lookup shortcut, Dock icon, launch at login, and a way to quit.
@MainActor
internal final class GeneralSettingsViewController: NSViewController, SettingsPane {
    internal let shortcutRecorder = KeyboardShortcuts.RecorderCocoa(for: .lookup)
    internal let dockIconCheckbox = NSButton(checkboxWithTitle: String(localized: "Show Dock Icon"), target: nil, action: nil)
    internal let launchAtLoginCheckbox = NSButton(checkboxWithTitle: String(localized: "Launch at Login"), target: nil, action: nil)
    internal let loginStatusLabel = NSTextField(wrappingLabelWithString: "")
    internal let loginItemsButton = NSButton(title: String(localized: "Open Login Items Settings"), target: nil, action: nil)
    internal let accessibilityStatusLabel = NSTextField(labelWithString: "")
    internal let accessibilityButton = NSButton(title: String(localized: "Open Accessibility Settings"), target: nil, action: nil)
    internal let clipboardCheckbox = NSButton(
        checkboxWithTitle: String(localized: "Look up the clipboard when no selection can be read"), target: nil, action: nil)
    internal let copySelectionCheckbox = NSButton(
        checkboxWithTitle: String(localized: "Copy the selection when an app hides it"), target: nil, action: nil)
    internal let quitButton = NSButton(title: String(localized: "Quit Interdict"), target: nil, action: nil)

    private let preferences: Preferences
    private let dockIcon: DockIconController
    private let loginItem: LoginItemController
    private let accessibility: AccessibilityAccess
    private let terminator: any ApplicationTerminating

    internal init(
        preferences: Preferences, dockIcon: DockIconController, loginItem: LoginItemController, accessibility: AccessibilityAccess,
        terminator: any ApplicationTerminating
    ) {
        self.preferences = preferences
        self.dockIcon = dockIcon
        self.loginItem = loginItem
        self.accessibility = accessibility
        self.terminator = terminator
        super.init(nibName: nil, bundle: nil)
    }

    internal required init?(coder: NSCoder) {
        return nil
    }

    internal var paneTitle: String {
        return String(localized: "General")
    }

    internal var paneSymbolName: String {
        return "gearshape"
    }

    override internal func loadView() {
        self.dockIconCheckbox.target = self
        self.dockIconCheckbox.action = #selector(self.dockIconToggled(_:))
        self.launchAtLoginCheckbox.target = self
        self.launchAtLoginCheckbox.action = #selector(self.launchAtLoginToggled(_:))
        self.loginItemsButton.target = self
        self.loginItemsButton.action = #selector(self.openLoginItemsSettings(_:))
        self.clipboardCheckbox.target = self
        self.clipboardCheckbox.action = #selector(self.clipboardToggled(_:))
        self.copySelectionCheckbox.target = self
        self.copySelectionCheckbox.action = #selector(self.copySelectionToggled(_:))
        self.accessibilityButton.target = self
        self.accessibilityButton.action = #selector(self.openAccessibilitySettings(_:))
        self.quitButton.target = self
        self.quitButton.action = #selector(self.quit(_:))
        self.loginStatusLabel.textColor = .secondaryLabelColor
        self.loginStatusLabel.preferredMaxLayoutWidth = 320

        let copySelectionNote = NSTextField(
            wrappingLabelWithString: String(
                localized:
                    "For apps that do not share their selection, such as some terminals, Interdict presses ⌘C and puts your clipboard back right afterwards."
            ))
        copySelectionNote.textColor = .secondaryLabelColor
        copySelectionNote.preferredMaxLayoutWidth = 320
        let grid = NSGridView(views: [
            [NSTextField(labelWithString: String(localized: "Lookup Shortcut:")), self.shortcutRecorder],
            [NSGridCell.emptyContentView, self.dockIconCheckbox],
            [NSGridCell.emptyContentView, self.launchAtLoginCheckbox],
            [NSGridCell.emptyContentView, self.loginStatusLabel],
            [NSGridCell.emptyContentView, self.loginItemsButton],
            [NSTextField(labelWithString: String(localized: "Accessibility:")), self.accessibilityStatusLabel],
            [NSGridCell.emptyContentView, self.accessibilityButton],
            [NSGridCell.emptyContentView, self.copySelectionCheckbox],
            [NSGridCell.emptyContentView, copySelectionNote],
            [NSGridCell.emptyContentView, self.clipboardCheckbox],
            [NSGridCell.emptyContentView, self.quitButton]
        ])
        grid.column(at: 0).xPlacement = .trailing
        grid.rowSpacing = 10
        self.view = SettingsLayout.container(for: grid)
        self.refresh()
    }

    internal func refresh() -> Void {
        // Refreshing an unloaded pane would only query macOS for nothing. loadView refreshes once the pane is shown.
        if self.isViewLoaded == false {
            return
        }
        self.dockIconCheckbox.state = (self.dockIcon.isDockIconVisible == true) ? .on : .off
        let status = self.loginItem.status
        self.launchAtLoginCheckbox.state = (status == .enabled || status == .requiresApproval) ? .on : .off
        self.loginStatusLabel.stringValue = Self.statusText(for: status, error: self.loginItem.lastError)
        self.loginStatusLabel.isHidden = self.loginStatusLabel.stringValue.isEmpty
        self.loginItemsButton.isHidden = status != .requiresApproval
        let isTrusted = self.accessibility.isTrusted
        self.accessibilityStatusLabel.stringValue =
            (isTrusted == true)
            ? String(localized: "Allowed to read selected text") : String(localized: "Not allowed. Interdict cannot read selected text.")
        self.accessibilityButton.isHidden = isTrusted
        self.copySelectionCheckbox.state = (self.preferences.copiesSelectionAsFallback == true) ? .on : .off
        self.clipboardCheckbox.state = (self.preferences.usesClipboardAsFallback == true) ? .on : .off
    }

    @objc internal func dockIconToggled(_ sender: NSButton) -> Void {
        self.dockIcon.setShowsDockIcon(sender.state == .on)
        self.refresh()
    }

    @objc internal func launchAtLoginToggled(_ sender: NSButton) -> Void {
        self.loginItem.setEnabled(sender.state == .on)
        self.refresh()
    }

    @objc internal func openLoginItemsSettings(_ sender: Any?) -> Void {
        self.loginItem.openLoginItemsSettings()
    }

    @objc internal func copySelectionToggled(_ sender: NSButton) -> Void {
        self.preferences.copiesSelectionAsFallback = sender.state == .on
        self.refresh()
    }

    @objc internal func clipboardToggled(_ sender: NSButton) -> Void {
        self.preferences.usesClipboardAsFallback = sender.state == .on
        self.refresh()
    }

    @objc internal func openAccessibilitySettings(_ sender: Any?) -> Void {
        self.accessibility.requestAccess()
    }

    @objc internal func quit(_ sender: Any?) -> Void {
        self.terminator.terminate(sender)
    }

    internal static func statusText(for status: LoginItemStatus, error: String?) -> String {
        if let error = error {
            return error
        }
        switch status {
            case .enabled:
                return ""
            case .disabled:
                return ""
            case .requiresApproval:
                return String(localized: "Approval Required. Allow Interdict in the Login Items settings.")
            case .notFound:
                return String(localized: "macOS cannot find this copy of Interdict. Move it to the Applications folder.")
        }
    }
}
