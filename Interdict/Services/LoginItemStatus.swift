/// The login item status as Settings shows it.
internal enum LoginItemStatus: Equatable, Sendable {
    case enabled
    case disabled
    /// Registered, but the user still has to allow it in System Settings.
    case requiresApproval
    /// macOS cannot find this copy of the app, for example when it runs from a disk image.
    case notFound
}
