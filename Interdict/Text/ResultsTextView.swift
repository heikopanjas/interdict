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

    internal func show(_ text: NSAttributedString) -> Void {
        self.textStorage?.setAttributedString(text)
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
