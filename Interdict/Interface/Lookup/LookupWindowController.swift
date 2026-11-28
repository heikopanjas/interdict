import AppKit

/// The lookup window: term and context input, the results, and a way to Settings.
@MainActor
internal final class LookupWindowController: NSObject, NSWindowDelegate, InputTextViewDelegate {
    internal let window: LookupWindow
    internal let termView: InputTextView
    internal let contextView: InputTextView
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
        self.contextView = InputTextView.make(
            role: .context, placeholder: String(localized: "Context sentence (optional)"), typography: typography)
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
        self.contextView.setText("")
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
        self.contextView.setText("")
        self.present(placing: true)
        return self.submit()
    }

    /// Looks up the visible term and context, or explains that the term is missing. The returned task finishes with the lookup.
    @discardableResult
    internal func submit() -> Task<Void, Never>? {
        guard let input = LookupInput(text: self.termView.string, context: self.contextView.string) else {
            self.resultsView.show(self.hintFormatter.format(.emptyInput))
            return nil
        }
        return self.coordinator.start(LookupRequest.snapshot(of: input, preferences: self.preferences))
    }

    internal func perform(_ action: ResultsAction) -> Void {
        switch action {
            case .copy(let section):
                self.copySection(at: section)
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

    private func copySection(at index: Int) -> Void {
        guard let state = self.coordinator.state else {
            return
        }
        guard state.sections.indices.contains(index) == true else {
            return
        }
        self.pasteboard.clearContents()
        self.pasteboard.setString(self.resultsFormatter.plainText(of: state.sections[index]), forType: .string)
    }

    private func configureWindow() -> Void {
        self.window.title = String(localized: "Interdict")
        self.window.titleVisibility = .hidden
        self.window.titlebarAppearsTransparent = true
        self.window.isReleasedWhenClosed = false
        self.window.contentMinSize = WindowPlacement.minimumSize
        self.window.delegate = self

        self.termView.inputDelegate = self
        self.contextView.inputDelegate = self
        self.termView.setAccessibilityLabel(String(localized: "Word or phrase"))
        self.contextView.setAccessibilityLabel(String(localized: "Context sentence"))
        self.termView.nextKeyView = self.contextView
        self.contextView.nextKeyView = self.termView
        self.resultsView.actionHandler = { [weak self] action in
            self?.perform(action)
        }

        self.settingsButton.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: String(localized: "Settings…"))
        self.settingsButton.isBordered = false
        self.settingsButton.toolTip = String(localized: "Settings…")
        self.settingsButton.setAccessibilityLabel(String(localized: "Settings…"))
        self.settingsButton.target = self
        self.settingsButton.action = #selector(self.settingsButtonClicked(_:))

        let content = NSView()
        let termScroll = Self.scrollView(containing: self.termView, showsScroller: false)
        let contextScroll = Self.scrollView(containing: self.contextView, showsScroller: false)
        let resultsScroll = Self.scrollView(containing: self.resultsView, showsScroller: true)
        for view in [termScroll, contextScroll, resultsScroll, self.settingsButton] {
            view.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(view)
        }
        NSLayoutConstraint.activate([
            termScroll.topAnchor.constraint(equalTo: content.topAnchor, constant: 28),
            termScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            termScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            termScroll.heightAnchor.constraint(equalToConstant: 40),
            contextScroll.topAnchor.constraint(equalTo: termScroll.bottomAnchor),
            contextScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            contextScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            contextScroll.heightAnchor.constraint(equalToConstant: 30),
            resultsScroll.topAnchor.constraint(equalTo: contextScroll.bottomAnchor),
            resultsScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            resultsScroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            resultsScroll.bottomAnchor.constraint(equalTo: self.settingsButton.topAnchor, constant: -6),
            self.settingsButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -16),
            self.settingsButton.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -12)
        ])
        self.window.contentView = content
        self.window.initialFirstResponder = self.termView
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
