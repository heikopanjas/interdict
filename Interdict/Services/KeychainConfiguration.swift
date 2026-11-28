/// Identifies the keychain item that holds the Claude API key. These values appear nowhere else.
internal struct KeychainConfiguration: Equatable, Sendable {
    internal static let claudeAPIKey = KeychainConfiguration(
        service: "com.panjas.interdict", account: "claude-api-key", label: "Interdict Claude API Key",
        accessGroup: "8J2G689FCZ.com.panjas.interdict")

    internal let service: String
    internal let account: String
    internal let label: String
    internal let accessGroup: String
}
