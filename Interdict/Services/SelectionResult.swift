/// What the shortcut found in the active app.
internal enum SelectionResult: Equatable, Sendable {
    case text(String)
    /// Interdict may not read other apps through Accessibility.
    case permissionDenied
    case noSelection
    /// The app does not expose its selection, or did not answer in time.
    case unreadable
    /// The app does not expose its selection, and copying it with ⌘C copied nothing either.
    case copyFailed

    /// The kind of result, for diagnostics. It never contains the selected text.
    internal var diagnosticName: String {
        switch self {
            case .text:
                return "text"
            case .permissionDenied:
                return "permissionDenied"
            case .noSelection:
                return "noSelection"
            case .unreadable:
                return "unreadable"
            case .copyFailed:
                return "copyFailed"
        }
    }
}
