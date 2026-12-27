import AppKit

/// The lookup window: term and context input, the results, and a way to Settings.
@MainActor
internal final class LookupWindowController: NSObject, NSWindowDelegate, InputTextViewDelegate {
    internal let window: LookupWindow
    internal let termView: InputTextView
    internal let resultsView: ResultsTextView
    internal let settingsButton: NSButton
    internal let coordinator: LookupCoordinator
    internal var openSettings: () -> Void = {}
    internal var openAccessibilitySettings: () -> Void = {}
    internal let languageSelector: LanguageSelector
    /// The title bar accessory with the language selector and the Settings button.
    internal let titlebarAccessory = NSTitlebarAccessoryViewController()
    /// Whether the results of a lookup show, rather than a hint.
    internal private(set) var showsResults = false

    private let preferences: Preferences
    private let screens: any ScreenLocating
    private let application: any ActivationPolicyControlling
    private let pasteboard: any PasteboardWriting
    /// The styling for the saved Typography settings.
    internal private(set) var typography: Typography
    private var resultsFormatter: ResultsFormatter
    private var hintFormatter: HintFormatter
    /// The hint on screen, so new typography can draw it again.
    private var shownHint: LookupHint?
    /// Keeps the input view exactly as high as its visible lines, which grow with the text size.
    private var termHeight: NSLayoutConstraint?

    internal init(
        registry: ProviderRegistry, preferences: Preferences, screens: any ScreenLocating,
        application: any ActivationPolicyControlling, pasteboard: any PasteboardWriting
    ) {
        self.preferences = preferences
        self.screens = screens
        self.application = application
        self.pasteboard = pasteboard
        let typography = Typography(settings: preferences.typographySettings)
        self.typography = typography
        self.resultsFormatter = ResultsFormatter(typography: typography)
        self.hintFormatter = HintFormatter(typography: typography)
        self.coordinator = LookupCoordinator(registry: registry)
        self.termView = InputTextView.make(role: .input, placeholder: preferences.sourceLanguage.wordOrPhrase, typography: typography)
        self.resultsView = ResultsTextView.make()
        self.settingsButton = NSButton()
        self.languageSelector = LanguageSelector(preferences: preferences, typography: typography)
        self.window = LookupWindow(
            contentRect: NSRect(origin: .zero, size: WindowPlacement.minimumSize),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: true)
        super.init()
        self.configureWindow()
        self.coordinator.onChange = { [weak self] state in
            self?.showResults(for: state)
        }
    }

    /// Opens the window empty, with a hint that explains why it waits for input.
    internal func showManualEntry(_ hint: LookupHint) -> Void {
        self.coordinator.cancel()
        self.termView.setText("")
        self.show(hint)
        self.present(placing: true)
    }

    /// Brings an open window to the front, or opens it for manual entry.
    internal func reveal() -> Void {
        if self.window.isVisible == true {
            self.present(placing: false)
        }
        else {
            self.showManualEntry(.manualEntry)
        }
    }

    /// Shows the text in the term view and looks it up. The returned task finishes with the lookup.
    @discardableResult
    internal func lookUp(_ text: String) -> Task<Void, Never>? {
        self.termView.setText(text)
        self.present(placing: true)
        return self.submit()
    }

    /// Looks up the visible term, or explains that it is missing. The returned task finishes with the lookup.
    @discardableResult
    internal func submit() -> Task<Void, Never>? {
        guard let input = LookupInput(text: self.termView.text) else {
            self.show(.emptyInput)
            return nil
        }
        // Long text shows as whole words with an ellipsis. Focus leaves the view so that version stays visible until a click.
        self.window.contentView?.layoutSubtreeIfNeeded()
        if self.termView.showShortenedText() == true {
            self.window.makeFirstResponder(nil)
        }
        return self.coordinator.start(LookupRequest.snapshot(of: input, preferences: self.preferences))
    }

    internal func perform(_ action: ResultsAction) -> Void {
        switch action {
            case .copy(let section, let part):
                self.copy(part, ofSectionAt: section)
            case .retry:
                self.submit()
            case .openSettings:
                self.openSettings()
            case .openAccessibilitySettings:
                self.openAccessibilitySettings()
        }
    }

    internal func inputTextViewDidSubmit(_ view: InputTextView) -> Void {
        self.submit()
    }

    internal func inputTextViewDidCancel(_ view: InputTextView) -> Void {
        self.window.close()
    }

    internal func windowWillClose(_ notification: Notification) -> Void {
        self.coordinator.cancel()
    }

    @objc internal func settingsButtonClicked(_ sender: Any?) -> Void {
        self.openSettings()
    }

    private func present(placing: Bool) -> Void {
        if placing == true {
            if let visibleFrame = self.screens.visibleFrameUnderPointer() {
                self.window.setFrame(WindowPlacement.frame(in: visibleFrame), display: true)
            }
        }
        // Settings may have changed the languages while the window was hidden.
        self.languageSelector.refresh()
        self.showPlaceholder()
        self.fitTitlebarAccessory()
        self.application.activate()
        self.window.makeKeyAndOrderFront(nil)
        self.window.makeFirstResponder(self.termView)
    }

    /// A lookup that starts shows from the top. Everything after that updates the text in place.
    private func showResults(for state: LookupState) -> Void {
        self.showsResults = true
        let text = self.resultsFormatter.format(state)
        if state.sections.contains(where: { $0.state == .loading }) == true {
            self.resultsView.show(text)
        }
        else {
            self.resultsView.update(text)
        }
    }

    private func show(_ hint: LookupHint) -> Void {
        self.showsResults = false
        self.shownHint = hint
        self.resultsView.show(self.hintFormatter.format(hint))
    }

    /// Takes the saved Typography settings: the input, the language selector, and whatever the results show change at once.
    internal func applyTypography() -> Void {
        self.typography = Typography(settings: self.preferences.typographySettings)
        self.resultsFormatter = ResultsFormatter(typography: self.typography)
        self.hintFormatter = HintFormatter(typography: self.typography)
        self.termView.apply(self.typography, role: .input)
        self.termHeight?.constant = self.termView.heightForVisibleLines
        self.languageSelector.apply(self.typography)
        self.fitTitlebarAccessory()
        if self.showsResults == true {
            if let state = self.coordinator.state {
                self.showResults(for: state)
            }
        }
        else if let hint = self.shownHint {
            self.show(hint)
        }
    }

    /// Fits the title bar to the new language names. Shown results are looked up again, so they follow the new languages.
    private func languagesChanged() -> Void {
        self.showPlaceholder()
        self.fitTitlebarAccessory()
        if self.showsResults == true {
            self.submit()
        }
    }

    /// The placeholder says "Word or phrase" in the source language.
    private func showPlaceholder() -> Void {
        self.termView.setPlaceholder(self.preferences.sourceLanguage.wordOrPhrase)
    }

    private func copy(_ part: SectionPart, ofSectionAt index: Int) -> Void {
        guard let state = self.coordinator.state else {
            return
        }
        guard state.sections.indices.contains(index) == true else {
            return
        }
        self.pasteboard.clearContents()
        self.pasteboard.setString(self.resultsFormatter.plainText(of: state.sections[index], part: part), forType: .string)
    }

    private func configureWindow() -> Void {
        self.window.title = String(localized: "Interdict")
        self.window.titleVisibility = .hidden
        self.window.titlebarAppearsTransparent = true
        self.window.isReleasedWhenClosed = false
        self.window.contentMinSize = WindowPlacement.minimumSize
        self.window.delegate = self

        self.termView.inputDelegate = self
        self.termView.setAccessibilityLabel(String(localized: "Word or phrase"))
        self.resultsView.actionHandler = { [weak self] action in
            self?.perform(action)
        }

        self.settingsButton.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: String(localized: "Settings…"))
        self.settingsButton.isBordered = false
        self.settingsButton.toolTip = String(localized: "Settings…")
        self.settingsButton.setAccessibilityLabel(String(localized: "Settings…"))
        self.settingsButton.target = self
        self.settingsButton.action = #selector(self.settingsButtonClicked(_:))
        self.configureTitlebarAccessory()

        let content = NSView()
        // The term view is the only place the looked-up text appears. It shows exactly two lines and scrolls while editing longer text.
        let termScroll = Self.scrollView(containing: self.termView, showsScroller: true)
        let resultsScroll = Self.scrollView(containing: self.resultsView, showsScroller: true)
        for view in [termScroll, resultsScroll] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        let termHeight = termScroll.heightAnchor.constraint(equalToConstant: self.termView.heightForVisibleLines)
        self.termHeight = termHeight
        NSLayoutConstraint.activate([
            termScroll.topAnchor.constraint(equalTo: content.topAnchor, constant: 28),
            termScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            termScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            termHeight,
            resultsScroll.topAnchor.constraint(equalTo: termScroll.bottomAnchor),
            resultsScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            resultsScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            resultsScroll.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])
        self.window.contentView = content
        self.window.initialFirstResponder = self.termView
    }

    /// The language selector and the Settings button at the trailing end of the title bar, across from the window buttons.
    private func configureTitlebarAccessory() -> Void {
        let stack = NSStackView(views: self.languageSelector.views + [self.settingsButton])
        stack.spacing = 6
        stack.setCustomSpacing(14, after: self.languageSelector.translationPopUp)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let holder = NSView(frame: NSRect(x: 0, y: 0, width: 40, height: Self.titlebarHeight))
        holder.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -Self.titlebarMargin),
            stack.centerYAnchor.constraint(equalTo: holder.centerYAnchor)
        ])
        self.titlebarAccessory.view = holder
        self.titlebarAccessory.layoutAttribute = .trailing
        self.window.addTitlebarAccessoryViewController(self.titlebarAccessory)
        self.languageSelector.onChange = { [weak self] in
            self?.languagesChanged()
        }
        self.fitTitlebarAccessory()
    }

    private static let titlebarHeight: CGFloat = 28
    private static let titlebarMargin: CGFloat = 14

    /// Sizes the accessory to its content, which grows or shrinks with the language names.
    private func fitTitlebarAccessory() -> Void {
        let content = self.titlebarAccessory.view.subviews[0].fittingSize
        self.titlebarAccessory.view.setFrameSize(NSSize(width: content.width + 2 * Self.titlebarMargin, height: Self.titlebarHeight))
    }

    private static func scrollView(containing textView: NSTextView, showsScroller: Bool) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = showsScroller
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        textView.minSize = .zero
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        scrollView.documentView = textView
        return scrollView
    }
}
