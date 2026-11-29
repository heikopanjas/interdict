import AppKit

/// "ANY LANGUAGE → GERMAN" in the title bar: two pull-down buttons set like the block labels and their Copy links, which choose
/// the source language and the translation language, and the arrow between them, which swaps a specific source language with the
/// translation language. A change is saved right away, like the same settings in the Lookup tab.
@MainActor
internal final class LanguageSelector: NSObject {
    internal static let arrow = "\u{2192}"

    internal let sourcePopUp = NSPopUpButton(frame: .zero, pullsDown: true)
    internal let translationPopUp = NSPopUpButton(frame: .zero, pullsDown: true)
    internal let arrowButton = NSButton(title: "", target: nil, action: nil)
    /// Called after a change, when the titles may have changed their width and a shown lookup may need the new languages.
    internal var onChange: () -> Void = {}

    private let preferences: Preferences
    private var typography: Typography

    internal init(preferences: Preferences, typography: Typography) {
        self.preferences = preferences
        self.typography = typography
        super.init()
        self.arrowButton.isBordered = false
        self.arrowButton.target = self
        self.arrowButton.action = #selector(self.swapLanguages(_:))
        self.arrowButton.toolTip = String(localized: "Swap Languages")
        self.arrowButton.setAccessibilityLabel(String(localized: "Swap Languages"))
        let popUps: [(NSPopUpButton, Selector, String)] = [
            (self.sourcePopUp, #selector(self.sourceLanguageChosen(_:)), String(localized: "Source Language")),
            (self.translationPopUp, #selector(self.translationLanguageChosen(_:)), String(localized: "Translate Into"))
        ]
        for (popUp, action, label) in popUps {
            popUp.isBordered = false
            popUp.autoenablesItems = false
            (popUp.cell as? NSPopUpButtonCell)?.arrowPosition = .noArrow
            popUp.target = self
            popUp.action = action
            popUp.setAccessibilityLabel(label)
        }
        self.refresh()
    }

    /// The selector's views from leading to trailing.
    internal var views: [NSView] {
        return [self.sourcePopUp, self.arrowButton, self.translationPopUp]
    }

    /// Takes new typography, such as a larger text size.
    internal func apply(_ typography: Typography) -> Void {
        self.typography = typography
        self.refresh()
    }

    /// Shows the stored languages, which Settings may have changed.
    internal func refresh() -> Void {
        let source = self.preferences.sourceLanguage
        self.fill(
            self.sourcePopUp, title: source.displayName, languages: SourceLanguage.allCases.map { ($0.displayName, $0.rawValue) },
            selected: source.rawValue)
        let translation = self.preferences.translationLanguage
        self.fill(
            self.translationPopUp, title: translation.displayName, languages: Language.allCases.map { ($0.displayName, $0.rawValue) },
            selected: translation.rawValue)
        // Any Language cannot become a translation language, so the arrow swaps only a specific source language. It takes the
        // link color while it can swap and the label color while it cannot.
        let canSwap = source.language != nil
        self.arrowButton.isEnabled = canSwap
        self.arrowButton.attributedTitle = NSAttributedString(
            string: Self.arrow, attributes: self.typography.attributes(for: (canSwap == true) ? .labelAction : .sectionLabel))
        self.arrowButton.sizeToFit()
    }

    /// Swaps the source and translation languages, so "GERMAN → ENGLISH" becomes "ENGLISH → GERMAN".
    @objc internal func swapLanguages(_ sender: Any?) -> Void {
        if let source = self.preferences.sourceLanguage.language {
            self.preferences.sourceLanguage = .specific(self.preferences.translationLanguage)
            self.preferences.translationLanguage = source
        }
        self.refresh()
        self.onChange()
    }

    @objc internal func sourceLanguageChosen(_ sender: NSPopUpButton) -> Void {
        if let language = (sender.selectedItem?.representedObject as? String).flatMap(SourceLanguage.init(rawValue:)) {
            self.preferences.sourceLanguage = language
        }
        self.refresh()
        self.onChange()
    }

    @objc internal func translationLanguageChosen(_ sender: NSPopUpButton) -> Void {
        if let language = (sender.selectedItem?.representedObject as? String).flatMap(Language.init(rawValue:)) {
            self.preferences.translationLanguage = language
        }
        self.refresh()
        self.onChange()
    }

    /// A pull-down menu shows its first item as the button title. That item carries the label style; the languages below it keep
    /// the menu font, with the current one checked.
    private func fill(_ popUp: NSPopUpButton, title: String, languages: [(name: String, value: String)], selected: String) -> Void {
        let menu = NSMenu()
        let titleItem = NSMenuItem()
        titleItem.attributedTitle = NSAttributedString(
            string: title.uppercased(with: .current), attributes: self.typography.attributes(for: .labelAction))
        menu.addItem(titleItem)
        for language in languages {
            let item = NSMenuItem(title: language.name, action: nil, keyEquivalent: "")
            item.representedObject = language.value
            item.state = (language.value == selected) ? .on : .off
            menu.addItem(item)
        }
        popUp.menu = menu
        popUp.sizeToFit()
    }
}
