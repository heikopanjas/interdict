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

    private let preferences: Preferences
    private let screens: any ScreenLocating
    private let application: any ActivationPolicyControlling
    private let pasteboard: any PasteboardWriting
    private let resultsFormatter: ResultsFormatter
    private let hintFormatter: HintFormatter

    internal init(
        registry: ProviderRegistry, preferences: Preferences, typography: Typography, screens: any ScreenLocating,
        application: any ActivationPolicyControlling, pasteboard: any PasteboardWriting
    ) {
        self.preferences = preferences
        self.screens = screens
        self.application = application
        self.pasteboard = pasteboard
        self.resultsFormatter = ResultsFormatter(typography: typography)
        self.hintFormatter = HintFormatter(typography: typography)
        self.coordinator = LookupCoordinator(registry: registry)
        self.termView = InputTextView.make(role: .input, placeholder: String(localized: "Word or phrase"), typography: typography)
        self.resultsView = ResultsTextView.make()
        self.settingsButton = NSButton()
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
        self.resultsView.show(self.hintFormatter.format(hint))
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
            self.resultsView.show(self.hintFormatter.format(.emptyInput))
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
        self.application.activate()
        self.window.makeKeyAndOrderFront(nil)
        self.window.makeFirstResponder(self.termView)
    }

    private func showResults(for state: LookupState) -> Void {
        self.resultsView.show(self.resultsFormatter.format(state))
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
        self.window.addTitlebarAccessoryViewController(Self.titlebarAccessory(containing: self.settingsButton))

        let content = NSView()
        // The term view is the only place the looked-up text appears. It shows exactly two lines and scrolls while editing longer text.
        let termScroll = Self.scrollView(containing: self.termView, showsScroller: true)
        let resultsScroll = Self.scrollView(containing: self.resultsView, showsScroller: true)
        for view in [termScroll, resultsScroll] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            termScroll.topAnchor.constraint(equalTo: content.topAnchor, constant: 28),
            termScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            termScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            termScroll.heightAnchor.constraint(equalToConstant: self.termView.heightForVisibleLines),
            resultsScroll.topAnchor.constraint(equalTo: termScroll.bottomAnchor),
            resultsScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            resultsScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            resultsScroll.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        ])
        self.window.contentView = content
        self.window.initialFirstResponder = self.termView
    }

    /// The Settings button at the trailing end of the title bar, across from the window buttons, so the content needs no bottom bar.
    private static func titlebarAccessory(containing button: NSButton) -> NSTitlebarAccessoryViewController {
        let holder = NSView(frame: NSRect(x: 0, y: 0, width: 40, height: 28))
        button.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(button)
        NSLayoutConstraint.activate([
            button.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -14),
            button.centerYAnchor.constraint(equalTo: holder.centerYAnchor)
        ])
        let accessory = NSTitlebarAccessoryViewController()
        accessory.view = holder
        accessory.layoutAttribute = .trailing
        return accessory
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
