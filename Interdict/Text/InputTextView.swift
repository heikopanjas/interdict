import AppKit

/// A TextKit 2 input view for plain text that submits on Return, moves focus on Tab, and shows a placeholder while empty.
@MainActor
internal final class InputTextView: NSTextView {
    internal weak var inputDelegate: (any InputTextViewDelegate)?
    internal let placeholderLabel = NSTextField(labelWithString: "")
    /// How many lines the view shows. Longer text is shortened to whole words while the view is not being edited.
    internal var visibleLines = 2
    /// The full text while the view shows a shortened version, otherwise `nil`.
    internal private(set) var fullText: String?
    /// The font used to measure how much text fits.
    internal private(set) var displayFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)

    /// Creates an input view for a text role that uses TextKit 2.
    internal static func make(role: TextRole, placeholder: String, typography: Typography) -> InputTextView {
        let view = InputTextView(usingTextLayoutManager: true)
        view.isRichText = false
        view.importsGraphics = false
        view.allowsUndo = true
        view.drawsBackground = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.textContainerInset = NSSize(width: Typography.contentInsets.width, height: Typography.paragraphSpacing)
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = [.width]
        view.textContainer?.widthTracksTextView = true
        view.installPlaceholder(placeholder)
        view.apply(typography, role: role)
        return view
    }

    /// Takes new typography: for new typing, the text already there, the placeholder, and the measurements for whole lines.
    internal func apply(_ typography: Typography, role: TextRole) -> Void {
        let font = typography.fonts.font(for: role)
        self.font = font
        self.displayFont = font
        self.typingAttributes = typography.attributes(for: role)
        if let storage = self.textStorage {
            storage.setAttributes(self.typingAttributes, range: NSRange(location: 0, length: storage.length))
        }
        self.placeholderLabel.font = font
        // A shortened text was measured in the old font, so it is shortened again in the new one.
        if self.fullText != nil {
            self.showShortenedText()
        }
    }

    /// Shows a new placeholder, such as the same words in another language.
    internal func setPlaceholder(_ placeholder: String) -> Void {
        self.placeholderLabel.stringValue = placeholder
        self.setAccessibilityPlaceholderValue(placeholder)
    }

    /// Only plain text can be pasted or dropped in, whatever the pasteboard also offers.
    override internal var readablePasteboardTypes: [NSPasteboard.PasteboardType] {
        return [.string]
    }

    /// The text to look up: the full text, even while the view shows a shortened version.
    internal var text: String {
        if let fullText = self.fullText {
            return fullText
        }
        return self.string
    }

    /// The height that shows exactly `visibleLines` lines, so no line is ever cut off.
    internal var heightForVisibleLines: CGFloat {
        return CGFloat(self.visibleLines) * TextTruncation.lineHeight(of: self.displayFont) + self.textContainerInset.height * 2
    }

    /// Replaces the text, for example with a captured selection.
    internal func setText(_ text: String) -> Void {
        self.fullText = nil
        self.string = text
        self.updatePlaceholder()
    }

    /// Shows only the whole words that fit, followed by an ellipsis, and tells whether the text had to be shortened.
    @discardableResult
    internal func showShortenedText() -> Bool {
        let text = self.text
        let width = self.textWidth
        if width <= 0 {
            return false
        }
        let shortened = TextTruncation.truncated(text, font: self.displayFont, width: width, lines: self.visibleLines)
        if shortened == text {
            self.fullText = nil
            return false
        }
        self.fullText = text
        self.string = shortened
        return true
    }

    /// Editing starts from the full text.
    override internal func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        if let fullText = self.fullText {
            self.fullText = nil
            self.string = fullText
            self.setSelectedRange(NSRange(location: (fullText as NSString).length, length: 0))
        }
        return accepted
    }

    /// A shortened text is shortened again when the view gets wider or narrower.
    override internal func setFrameSize(_ newSize: NSSize) {
        let widthChanged = newSize.width != self.frame.width
        super.setFrameSize(newSize)
        if widthChanged == true {
            if self.fullText != nil {
                self.showShortenedText()
            }
        }
    }

    override internal func didChangeText() {
        super.didChangeText()
        self.updatePlaceholder()
    }

    override internal func insertNewline(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertLineBreak(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertNewlineIgnoringFieldEditor(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidSubmit(self)
    }

    override internal func insertTab(_ sender: Any?) {
        self.window?.selectNextKeyView(self)
    }

    override internal func insertBacktab(_ sender: Any?) {
        self.window?.selectPreviousKeyView(self)
    }

    override internal func cancelOperation(_ sender: Any?) {
        self.inputDelegate?.inputTextViewDidCancel(self)
    }

    private func installPlaceholder(_ placeholder: String) -> Void {
        self.setPlaceholder(placeholder)
        self.placeholderLabel.textColor = .placeholderTextColor
        self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        self.placeholderLabel.setAccessibilityElement(false)
        self.addSubview(self.placeholderLabel)
        var padding: CGFloat = 0
        if let textContainer = self.textContainer {
            padding = textContainer.lineFragmentPadding
        }
        NSLayoutConstraint.activate([
            self.placeholderLabel.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: self.textContainerInset.width + padding),
            self.placeholderLabel.topAnchor.constraint(equalTo: self.topAnchor, constant: self.textContainerInset.height)
        ])
        self.updatePlaceholder()
    }

    /// The width available to the text inside the insets and line fragment padding.
    private var textWidth: CGFloat {
        var padding: CGFloat = 0
        if let textContainer = self.textContainer {
            padding = textContainer.lineFragmentPadding
        }
        return self.bounds.width - (self.textContainerInset.width + padding) * 2
    }

    private func updatePlaceholder() -> Void {
        self.placeholderLabel.isHidden = self.string.isEmpty == false
    }
}
