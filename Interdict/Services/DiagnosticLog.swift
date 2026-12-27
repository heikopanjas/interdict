import OSLog

/// Logs the steps of selection capture for troubleshooting. Entries carry error codes and outcomes, never the selected text.
internal enum DiagnosticLog {
    internal static let selection = Logger(subsystem: "com.panjas.interdict", category: "selection")
    /// Model provider requests and responses: model, text length, duration, stop reason, and token counts, never the content.
    internal static let providers = Logger(subsystem: "com.panjas.interdict", category: "providers")
}
