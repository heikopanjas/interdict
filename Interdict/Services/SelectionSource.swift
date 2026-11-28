/// Reads the text the user selected in the active app.
internal protocol SelectionSource: Sendable {
    func captureSelection() async -> SelectionResult
}
