import AppKit

/// The read-only, selectable TextKit 2 view that shows lookup results. Clicked action links go to `actionHandler`.
@MainActor
internal final class ResultsTextView: NSTextView {
    internal var actionHandler: (ResultsAction) -> Void = { _ in }

    /// Creates a results view that uses TextKit 2.
    internal static func make() -> ResultsTextView {
        let view = ResultsTextView(usingTextLayoutManager: true)
        view.isEditable = false
        view.isSelectable = true
        view.drawsBackground = false
        view.textContainerInset = Typography.contentInsets
        view.linkTextAttributes = [.foregroundColor: NSColor.controlAccentColor, .cursor: NSCursor.pointingHand]
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.textContainer?.widthTracksTextView = true
        view.setAccessibilityLabel(String(localized: "Results"))
        return view
    }

    /// Replaces the results and returns to their start, so new results never open scrolled to their end.
    internal func show(_ text: NSAttributedString) -> Void {
        self.textStorage?.setAttributedString(text)
        self.layOutEverything()
        self.setSelectedRange(NSRange(location: 0, length: 0))
        self.scroll(.zero)
    }

    /// Brings the results up to date while an answer arrives. Only the part that differs is replaced, and the scroll position and the
    /// selection stay, so the user can already read and select.
    internal func update(_ text: NSAttributedString) -> Void {
        let origin = self.visibleRect.origin
        let selection = self.selectedRange()
        let current = self.attributedString()
        let selectedText = (current.string as NSString).substring(with: selection)
        let unchanged = current.lengthOfCommonStart(with: text)
        self.textStorage?.replaceCharacters(
            in: NSRange(location: unchanged, length: current.length - unchanged),
            with: text.attributedSubstring(from: NSRange(location: unchanged, length: text.length - unchanged)))
        self.layOutEverything()
        // Sense labels and Copy links appear before text that is already there, so the selection follows its text further down.
        let start = min(selection.location, text.length)
        let selected = (text.string as NSString).range(
            of: selectedText, options: .literal, range: NSRange(location: start, length: text.length - start))
        self.setSelectedRange((selected.location == NSNotFound) ? NSRange(location: 0, length: 0) : selected)
        self.scroll(origin)
    }

    /// TextKit 2 lays out lazily and corrects the scroll position as it measures more text. Laying out everything before scrolling keeps
    /// the results where they should be.
    private func layOutEverything() -> Void {
        if let textLayoutManager = self.textLayoutManager {
            textLayoutManager.ensureLayout(for: textLayoutManager.documentRange)
        }
    }

    /// A read-only text view would otherwise swallow Escape, so it closes the window like the input views do.
    override internal func cancelOperation(_ sender: Any?) {
        self.window?.close()
    }

    override internal func clicked(onLink link: Any, at charIndex: Int) {
        // Only Interdict's own actions are links in the results. Anything else is ignored rather than opened.
        if let action = ResultsAction(link: link) {
            self.actionHandler(action)
        }
    }
}
