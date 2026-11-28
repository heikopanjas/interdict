/// Receives the keyboard actions of an input view.
@MainActor
internal protocol InputTextViewDelegate: AnyObject {
    /// Return was pressed.
    func inputTextViewDidSubmit(_ view: InputTextView) -> Void
    /// Escape was pressed.
    func inputTextViewDidCancel(_ view: InputTextView) -> Void
}
