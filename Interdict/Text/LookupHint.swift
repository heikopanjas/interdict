/// Why the lookup window waits for manual input.
internal enum LookupHint: Equatable, Sendable {
    /// The user opened the window without a selection.
    case manualEntry
    /// The shortcut found no selected text.
    case noSelection
    /// Interdict may not read other apps' selections.
    case permissionDenied
    /// The active app does not expose its selection.
    case unreadableSelection
    /// The active app neither exposes its selection nor copies it.
    case copyFailed
    /// The user pressed Return with nothing typed.
    case emptyInput
}
