/// How the app was launched.
internal enum LaunchContext: Equatable, Sendable {
    /// The user opened the app, for example from Finder, Spotlight, or the Dock.
    case explicit
    /// macOS opened the app as a login item.
    case loginItem
}
