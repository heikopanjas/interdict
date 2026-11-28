/// What the shortcut found in the active app.
internal enum SelectionResult: Equatable, Sendable {
    case text(String)
    /// Interdict may not read other apps through Accessibility.
    case permissionDenied
    case noSelection
    /// The app does not expose its selection, or did not answer in time.
    case unreadable
}
