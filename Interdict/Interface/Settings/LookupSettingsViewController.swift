import AppKit

/// The Lookup tab: providers and languages. Every change is saved right away.
@MainActor
internal final class LookupSettingsViewController: NSViewController, SettingsPane {
    internal let translationProviderPopUp = NSPopUpButton()
    internal let definitionProviderPopUp = NSPopUpButton()
    internal let dictionaryNote = NSTextField(
        wrappingLabelWithString: String(
            localized:
                "macOS Dictionary uses the active system dictionaries in their own language and looks up the term without the context sentence."))
    internal let sourceLanguagePopUp = NSPopUpButton()
    internal let translationLanguagePopUp = NSPopUpButton()
    internal let explanationLanguagePopUp = NSPopUpButton()

    private let preferences: Preferences

    internal init(preferences: Preferences) {
        self.preferences = preferences
        super.init(nibName: nil, bundle: nil)
    }

    internal required init?(coder: NSCoder) {
        return nil
    }

    internal var paneTitle: String {
        return String(localized: "Lookup")
    }

    internal var paneSymbolName: String {
        return "text.magnifyingglass"
    }

    override internal func loadView() {
        Self.fill(self.translationProviderPopUp, with: ProviderID.translationProviders.map(\.settingsName))
        Self.fill(self.definitionProviderPopUp, with: ProviderID.definitionProviders.map(\.settingsName))
        Self.fill(self.sourceLanguagePopUp, with: SourceLanguage.allCases.map(\.displayName))
        Self.fill(self.translationLanguagePopUp, with: Language.allCases.map(\.displayName))
        Self.fill(self.explanationLanguagePopUp, with: Language.allCases.map(\.displayName))
        let actions: [(NSPopUpButton, Selector)] = [
            (self.translationProviderPopUp, #selector(self.translationProviderChanged(_:))),
            (self.definitionProviderPopUp, #selector(self.definitionProviderChanged(_:))),
            (self.sourceLanguagePopUp, #selector(self.sourceLanguageChanged(_:))),
            (self.translationLanguagePopUp, #selector(self.translationLanguageChanged(_:))),
            (self.explanationLanguagePopUp, #selector(self.explanationLanguageChanged(_:)))
        ]
        for (popUp, action) in actions {
            popUp.target = self
            popUp.action = action
        }
        self.dictionaryNote.textColor = .secondaryLabelColor
        self.dictionaryNote.preferredMaxLayoutWidth = 320

        let grid = NSGridView(views: [
            [NSTextField(labelWithString: String(localized: "Translation Provider:")), self.translationProviderPopUp],
            [NSTextField(labelWithString: String(localized: "Definition Provider:")), self.definitionProviderPopUp],
            [NSGridCell.emptyContentView, self.dictionaryNote],
            [NSTextField(labelWithString: String(localized: "Source Language:")), self.sourceLanguagePopUp],
            [NSTextField(labelWithString: String(localized: "Translate Into:")), self.translationLanguagePopUp],
            [NSTextField(labelWithString: String(localized: "Explain In:")), self.explanationLanguagePopUp]
        ])
        grid.column(at: 0).xPlacement = .trailing
        grid.rowSpacing = 10
        self.view = SettingsLayout.container(for: grid)
        self.refresh()
    }

    internal func refresh() -> Void {
        self.translationProviderPopUp.selectItem(at: Self.index(of: self.preferences.translationProvider, in: ProviderID.translationProviders))
        self.definitionProviderPopUp.selectItem(at: Self.index(of: self.preferences.definitionProvider, in: ProviderID.definitionProviders))
        self.sourceLanguagePopUp.selectItem(at: Self.index(of: self.preferences.sourceLanguage, in: SourceLanguage.allCases))
        self.translationLanguagePopUp.selectItem(at: Self.index(of: self.preferences.translationLanguage, in: Language.allCases))
        self.explanationLanguagePopUp.selectItem(at: Self.index(of: self.preferences.explanationLanguage, in: Language.allCases))
        self.dictionaryNote.isHidden = self.preferences.definitionProvider != .macOSDictionary
    }

    @objc internal func translationProviderChanged(_ sender: NSPopUpButton) -> Void {
        if let provider = Self.item(at: sender.indexOfSelectedItem, in: ProviderID.translationProviders) {
            self.preferences.translationProvider = provider
        }
        self.refresh()
    }

    @objc internal func definitionProviderChanged(_ sender: NSPopUpButton) -> Void {
        if let provider = Self.item(at: sender.indexOfSelectedItem, in: ProviderID.definitionProviders) {
            self.preferences.definitionProvider = provider
        }
        self.refresh()
    }

    @objc internal func sourceLanguageChanged(_ sender: NSPopUpButton) -> Void {
        if let language = Self.item(at: sender.indexOfSelectedItem, in: SourceLanguage.allCases) {
            self.preferences.sourceLanguage = language
        }
        self.refresh()
    }

    @objc internal func translationLanguageChanged(_ sender: NSPopUpButton) -> Void {
        if let language = Self.item(at: sender.indexOfSelectedItem, in: Language.allCases) {
            self.preferences.translationLanguage = language
        }
        self.refresh()
    }

    @objc internal func explanationLanguageChanged(_ sender: NSPopUpButton) -> Void {
        if let language = Self.item(at: sender.indexOfSelectedItem, in: Language.allCases) {
            self.preferences.explanationLanguage = language
        }
        self.refresh()
    }

    private static func fill(_ popUp: NSPopUpButton, with titles: [String]) -> Void {
        popUp.removeAllItems()
        popUp.addItems(withTitles: titles)
    }

    /// The position of a value. Preferences only return listed values, so a missing one selects nothing.
    private static func index<Value: Equatable>(of value: Value, in values: [Value]) -> Int {
        for (index, candidate) in values.enumerated() where candidate == value {
            return index
        }
        return -1
    }

    private static func item<Value>(at index: Int, in values: [Value]) -> Value? {
        guard values.indices.contains(index) == true else {
            return nil
        }
        return values[index]
    }
}
