/// What asked the running app to reopen.
internal enum ReopenSource: Equatable, Sendable {
    /// The user clicked the Dock icon.
    case dock
    /// The user opened the app again, for example from Finder or Spotlight.
    case other
}
