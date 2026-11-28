import OSLog

/// Logs the steps of selection capture for troubleshooting. Entries carry error codes and outcomes, never the selected text.
internal enum DiagnosticLog {
    internal static let selection = Logger(subsystem: "com.panjas.interdict", category: "selection")
    /// Claude responses: stop reason and token count, never the content.
    internal static let claude = Logger(subsystem: "com.panjas.interdict", category: "claude")
}
