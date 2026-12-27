import AppKit

/// The Lookup tab: the model for terms, the model for passages, and the languages. Every change is saved right away.
@MainActor
internal final class LookupSettingsViewController: NSViewController, SettingsPane {
    internal let termPicker: ModelPicker
    internal let passagePicker: ModelPicker
    internal let sourceLanguagePopUp = NSPopUpButton()
    internal let translationLanguagePopUp = NSPopUpButton()
    internal let explanationLanguagePopUp = NSPopUpButton()

    private let preferences: Preferences
    private let catalog: ModelCatalog

    internal init(preferences: Preferences, catalog: ModelCatalog) {
        self.preferences = preferences
        self.catalog = catalog
        self.termPicker = ModelPicker(catalog: catalog, read: { preferences.termModel }, write: { preferences.termModel = $0 })
        self.passagePicker = ModelPicker(catalog: catalog, read: { preferences.passageModel }, write: { preferences.passageModel = $0 })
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
        Self.fill(self.sourceLanguagePopUp, with: SourceLanguage.allCases.map(\.displayName))
        Self.fill(self.translationLanguagePopUp, with: Language.allCases.map(\.displayName))
        Self.fill(self.explanationLanguagePopUp, with: ExplanationLanguage.allCases.map(\.displayName))
        let actions: [(NSPopUpButton, Selector)] = [
            (self.sourceLanguagePopUp, #selector(self.sourceLanguageChanged(_:))),
            (self.translationLanguagePopUp, #selector(self.translationLanguageChanged(_:))),
            (self.explanationLanguagePopUp, #selector(self.explanationLanguageChanged(_:)))
        ]
        for (popUp, action) in actions {
            popUp.target = self
            popUp.action = action
            popUp.autoenablesItems = false
            popUp.widthAnchor.constraint(equalToConstant: ModelPicker.width).isActive = true
        }
        let grid = SettingsLayout.grid([
            [SettingsLayout.label(String(localized: "Terms:")), self.termPicker.controls],
            [SettingsLayout.label(String(localized: "Reasoning:")), self.termPicker.effortPopUp],
            [NSGridCell.emptyContentView, SettingsLayout.note(String(localized: "Translates a word or phrase and defines each sense."))],
            [SettingsLayout.label(String(localized: "Passages:")), self.passagePicker.controls],
            [SettingsLayout.label(String(localized: "Reasoning:")), self.passagePicker.effortPopUp],
            [NSGridCell.emptyContentView, SettingsLayout.note(String(localized: "Summarizes longer text and translates it."))],
            [
                NSGridCell.emptyContentView,
                SettingsLayout.note(
                    String(
                        localized: "A provider needs a saved API key. More reasoning takes longer and may help with difficult text."))
            ],
            [SettingsLayout.label(String(localized: "Source Language:")), self.sourceLanguagePopUp],
            [SettingsLayout.label(String(localized: "Translate Into:")), self.translationLanguagePopUp],
            [SettingsLayout.label(String(localized: "Explain In:")), self.explanationLanguagePopUp]
        ])
        SettingsLayout.startGroup(at: 3, in: grid)
        SettingsLayout.startGroup(at: 7, in: grid)
        self.view = SettingsLayout.container(for: grid)
        self.refresh()
        self.reloadModels()
    }

    /// Loads the providers' model lists and shows them. The returned task finishes once the menus show the loaded models.
    @discardableResult
    internal func reloadModels() -> Task<Void, Never> {
        let catalog = self.catalog
        return Task { [weak self] in
            await catalog.load()
            self?.adoptCatalog()
        }
    }

    /// Saves what the loaded lists imply, such as the provider of the only stored key, then shows it. This also runs while the
    /// tab is not shown, because a saved or removed key reloads the lists.
    internal func adoptCatalog() -> Void {
        self.termPicker.adopt()
        self.passagePicker.adopt()
        self.refresh()
    }

    internal func refresh() -> Void {
        if self.isViewLoaded == false {
            return
        }
        self.termPicker.refresh()
        self.passagePicker.refresh()
        self.sourceLanguagePopUp.selectItem(at: Self.index(of: self.preferences.sourceLanguage, in: SourceLanguage.allCases))
        self.translationLanguagePopUp.selectItem(at: Self.index(of: self.preferences.translationLanguage, in: Language.allCases))
        self.explanationLanguagePopUp.selectItem(at: Self.index(of: self.preferences.explanationLanguage, in: ExplanationLanguage.allCases))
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
        if let language = Self.item(at: sender.indexOfSelectedItem, in: ExplanationLanguage.allCases) {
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
