import AppKit

/// The API Keys tab: one row per model provider. Keys stay in the keychain and are never shown again, only their last four characters.
@MainActor
internal final class APIKeysViewController: NSViewController, SettingsPane {
    internal let rows: [APIKeyRow]

    internal init(rows: [APIKeyRow]) {
        self.rows = rows
        super.init(nibName: nil, bundle: nil)
    }

    internal required init?(coder: NSCoder) {
        return nil
    }

    internal var paneTitle: String {
        return String(localized: "API Keys")
    }

    internal var paneSymbolName: String {
        return "key"
    }

    override internal func loadView() {
        var gridRows: [[NSView]] = []
        var groupStarts: [Int] = []
        for row in self.rows {
            groupStarts.append(gridRows.count)
            gridRows.append([SettingsLayout.label("\(row.provider.displayName):"), row.controls])
            gridRows.append([NSGridCell.emptyContentView, row.statusLabel])
        }
        gridRows.append([
            NSGridCell.emptyContentView,
            SettingsLayout.note(
                String(
                    localized:
                        "Interdict keeps your API keys in the keychain and sends each key only to its own provider."
                ))
        ])
        let grid = SettingsLayout.grid(gridRows)
        for start in groupStarts.dropFirst() {
            SettingsLayout.startGroup(at: start, in: grid)
        }
        SettingsLayout.startGroup(at: gridRows.count - 1, in: grid)
        self.view = SettingsLayout.container(for: grid)
        self.refresh()
    }

    internal func refresh() -> Void {
        for row in self.rows {
            row.refresh()
        }
    }
}
