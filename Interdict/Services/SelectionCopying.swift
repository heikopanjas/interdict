/// Copies the selection of the active app as a last resort.
@MainActor
internal protocol SelectionCopying {
    /// The copied text, or `nil` when the app copied nothing.
    func copySelection() async -> String?
}
