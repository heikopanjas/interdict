import AppKit

/// A Typography setting with a name for its menu.
internal protocol TypographyChoice: CaseIterable, Equatable where AllCases == [Self] {
    var displayName: String { get }
}

extension ReadingFont: TypographyChoice {}
extension TranslationWeight: TypographyChoice {}
extension TextSize: TypographyChoice {}
extension NumberStyle: TypographyChoice {}
extension LineSpacing: TypographyChoice {}
extension ParagraphSpacingLevel: TypographyChoice {}
extension CharacterSpacing: TypographyChoice {}
extension ReadingAlignment: TypographyChoice {}

/// The Typography tab: every font and spacing choice of the lookup window, with a live preview. Every change is saved right away
/// and restyles the lookup window.
@MainActor
internal final class TypographySettingsViewController: NSViewController, SettingsPane {
    internal static let popUpWidth: CGFloat = 170
    internal static let previewSize = NSSize(width: 250, height: 380)
    internal static let sampleTerm = "yield"
    internal static let sampleSenses = [
        Sense(
            label: "finance", translation: "Rendite",
            explanation: "Der Ertrag, den eine Geldanlage in einem Jahr abwirft, etwa 4\u{00A0}% auf eine Anleihe."),
        Sense(label: "agriculture", translation: "Ernte", explanation: "Die Menge, die ein Feld in einer Saison hervorbringt.")
    ]

    internal let readingFontPopUp = NSPopUpButton()
    internal let translationWeightPopUp = NSPopUpButton()
    internal let textSizePopUp = NSPopUpButton()
    internal let numberStylePopUp = NSPopUpButton()
    internal let lineSpacingPopUp = NSPopUpButton()
    internal let paragraphSpacingPopUp = NSPopUpButton()
    internal let characterSpacingPopUp = NSPopUpButton()
    internal let alignmentPopUp = NSPopUpButton()
    internal let hyphenationCheckbox = NSButton(
        checkboxWithTitle: String(localized: "Hyphenation"), target: nil, action: nil)
    internal let ligaturesCheckbox = NSButton(checkboxWithTitle: String(localized: "Ligatures"), target: nil, action: nil)
    internal let restoreDefaultsButton = NSButton(title: String(localized: "Restore Defaults"), target: nil, action: nil)
    internal let previewView = ResultsTextView.make()
    /// Called after a change, so the lookup window can take the new typography.
    internal var onChange: () -> Void = {}

    private let preferences: Preferences

    internal init(preferences: Preferences) {
        self.preferences = preferences
        super.init(nibName: nil, bundle: nil)
    }

    internal required init?(coder: NSCoder) {
        return nil
    }

    internal var paneTitle: String {
        return String(localized: "Typography")
    }

    internal var paneSymbolName: String {
        return "textformat"
    }

    override internal func loadView() {
        Self.fill(self.readingFontPopUp, with: ReadingFont.self)
        Self.fill(self.translationWeightPopUp, with: TranslationWeight.self)
        Self.fill(self.textSizePopUp, with: TextSize.self)
        Self.fill(self.numberStylePopUp, with: NumberStyle.self)
        Self.fill(self.lineSpacingPopUp, with: LineSpacing.self)
        Self.fill(self.paragraphSpacingPopUp, with: ParagraphSpacingLevel.self)
        Self.fill(self.characterSpacingPopUp, with: CharacterSpacing.self)
        Self.fill(self.alignmentPopUp, with: ReadingAlignment.self)
        // Each typeface shows its name in itself.
        for (item, font) in zip(self.readingFontPopUp.itemArray, ReadingFont.allCases) {
            var settings = TypographySettings()
            settings.readingFont = font
            let sample = SystemFontProvider(settings: settings).font(for: .explanation).withSize(NSFont.systemFontSize)
            item.attributedTitle = NSAttributedString(string: font.displayName, attributes: [.font: sample])
        }
        for popUp in self.popUps {
            popUp.target = self
            popUp.action = #selector(self.settingChanged(_:))
            popUp.widthAnchor.constraint(equalToConstant: Self.popUpWidth).isActive = true
        }
        for checkbox in [self.hyphenationCheckbox, self.ligaturesCheckbox] {
            checkbox.target = self
            checkbox.action = #selector(self.settingChanged(_:))
        }
        self.restoreDefaultsButton.target = self
        self.restoreDefaultsButton.action = #selector(self.restoreDefaults(_:))

        let grid = SettingsLayout.grid([
            [SettingsLayout.label(String(localized: "Reading Font:")), self.readingFontPopUp],
            [SettingsLayout.label(String(localized: "Translation Weight:")), self.translationWeightPopUp],
            [SettingsLayout.label(String(localized: "Text Size:")), self.textSizePopUp],
            [SettingsLayout.label(String(localized: "Figures:")), self.numberStylePopUp],
            [SettingsLayout.label(String(localized: "Line Spacing:")), self.lineSpacingPopUp],
            [SettingsLayout.label(String(localized: "Paragraph Spacing:")), self.paragraphSpacingPopUp],
            [SettingsLayout.label(String(localized: "Character Spacing:")), self.characterSpacingPopUp],
            [SettingsLayout.label(String(localized: "Alignment:")), self.alignmentPopUp],
            [NSGridCell.emptyContentView, self.hyphenationCheckbox],
            [NSGridCell.emptyContentView, self.ligaturesCheckbox],
            [NSGridCell.emptyContentView, self.restoreDefaultsButton]
        ])
        grid.column(at: 1).width = Self.popUpWidth
        // The labels keep their full width; the preview beside the grid has a fixed width instead.
        grid.setContentCompressionResistancePriority(.required, for: .horizontal)
        for row in 0 ..< grid.numberOfRows {
            grid.cell(atColumnIndex: 0, rowIndex: row).contentView?.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        for groupStart in [4, 7, 10] {
            SettingsLayout.startGroup(at: groupStart, in: grid)
        }

        let previewScroll = NSScrollView()
        previewScroll.documentView = self.previewView
        previewScroll.hasVerticalScroller = true
        previewScroll.borderType = .lineBorder
        previewScroll.drawsBackground = true
        previewScroll.backgroundColor = .textBackgroundColor
        self.previewView.autoresizingMask = [.width]
        previewScroll.setAccessibilityLabel(String(localized: "Preview"))
        NSLayoutConstraint.activate([
            previewScroll.widthAnchor.constraint(equalToConstant: Self.previewSize.width),
            previewScroll.heightAnchor.constraint(equalToConstant: Self.previewSize.height)
        ])

        let columns = NSStackView(views: [grid, previewScroll])
        columns.alignment = .top
        columns.spacing = 20
        self.view = SettingsLayout.container(for: columns)
        self.refresh()
    }

    /// The menus in the order of the grid.
    internal var popUps: [NSPopUpButton] {
        return [
            self.readingFontPopUp, self.translationWeightPopUp, self.textSizePopUp, self.numberStylePopUp, self.lineSpacingPopUp,
            self.paragraphSpacingPopUp, self.characterSpacingPopUp, self.alignmentPopUp
        ]
    }

    internal func refresh() -> Void {
        if self.isViewLoaded == false {
            return
        }
        let settings = self.preferences.typographySettings
        Self.select(settings.readingFont, in: self.readingFontPopUp)
        Self.select(settings.translationWeight, in: self.translationWeightPopUp)
        Self.select(settings.textSize, in: self.textSizePopUp)
        Self.select(settings.numberStyle, in: self.numberStylePopUp)
        Self.select(settings.lineSpacing, in: self.lineSpacingPopUp)
        Self.select(settings.paragraphSpacing, in: self.paragraphSpacingPopUp)
        Self.select(settings.characterSpacing, in: self.characterSpacingPopUp)
        Self.select(settings.alignment, in: self.alignmentPopUp)
        self.hyphenationCheckbox.state = (settings.hyphenation == true) ? .on : .off
        self.ligaturesCheckbox.state = (settings.ligatures == true) ? .on : .off
        self.restoreDefaultsButton.isEnabled = settings != .standard
        self.previewView.show(Self.preview(in: Typography(settings: settings)))
    }

    /// Saves what the controls show. A menu without a selection keeps its saved choice.
    @objc internal func settingChanged(_ sender: Any?) -> Void {
        let saved = self.preferences.typographySettings
        var settings = TypographySettings()
        settings.readingFont = Self.choice(in: self.readingFontPopUp, saved: saved.readingFont)
        settings.translationWeight = Self.choice(in: self.translationWeightPopUp, saved: saved.translationWeight)
        settings.textSize = Self.choice(in: self.textSizePopUp, saved: saved.textSize)
        settings.numberStyle = Self.choice(in: self.numberStylePopUp, saved: saved.numberStyle)
        settings.lineSpacing = Self.choice(in: self.lineSpacingPopUp, saved: saved.lineSpacing)
        settings.paragraphSpacing = Self.choice(in: self.paragraphSpacingPopUp, saved: saved.paragraphSpacing)
        settings.characterSpacing = Self.choice(in: self.characterSpacingPopUp, saved: saved.characterSpacing)
        settings.alignment = Self.choice(in: self.alignmentPopUp, saved: saved.alignment)
        settings.hyphenation = self.hyphenationCheckbox.state == .on
        settings.ligatures = self.ligaturesCheckbox.state == .on
        self.save(settings)
    }

    @objc internal func restoreDefaults(_ sender: Any?) -> Void {
        self.save(.standard)
    }

    /// The sample in the preview: the term as the input shows it, then its translations and definitions as the results show them.
    internal static func preview(in typography: Typography) -> NSAttributedString {
        let text = NSMutableAttributedString()
        text.appendParagraph([
            TextRun(
                text: Self.sampleTerm,
                attributes: typography.attributes(for: .input, spacing: ParagraphSpacing(before: 0, after: Typography.sectionSpacing)))
        ])
        if let input = LookupInput(text: Self.sampleTerm) {
            let request = LookupRequest(
                input: input, sourceLanguage: .specific(.english), translationLanguage: .german, explanationLanguage: .german, model: .standard)
            let section = LookupSection(provider: .claude, state: .loaded(.senses(Self.sampleSenses, reliability: 90)))
            text.append(ResultsFormatter(typography: typography).format(LookupState(request: request, sections: [section])))
        }
        return text
    }

    private func save(_ settings: TypographySettings) -> Void {
        self.preferences.typographySettings = settings
        self.refresh()
        self.onChange()
    }

    private static func fill<Choice: TypographyChoice>(_ popUp: NSPopUpButton, with choice: Choice.Type) -> Void {
        popUp.removeAllItems()
        popUp.addItems(withTitles: Choice.allCases.map(\.displayName))
    }

    private static func select<Choice: TypographyChoice>(_ choice: Choice, in popUp: NSPopUpButton) -> Void {
        for (index, candidate) in Choice.allCases.enumerated() where candidate == choice {
            popUp.selectItem(at: index)
        }
    }

    private static func choice<Choice: TypographyChoice>(in popUp: NSPopUpButton, saved: Choice) -> Choice {
        let choices = Choice.allCases
        guard choices.indices.contains(popUp.indexOfSelectedItem) == true else {
            return saved
        }
        return choices[popUp.indexOfSelectedItem]
    }
}
