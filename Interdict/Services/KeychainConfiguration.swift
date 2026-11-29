/// Identifies the keychain item that holds a provider's API key. These values appear nowhere else.
internal struct KeychainConfiguration: Equatable, Sendable {
    internal static let claudeAPIKey = KeychainConfiguration(
        service: "com.panjas.interdict", account: "claude-api-key", label: "Interdict Claude API Key",
        accessGroup: "8J2G689FCZ.com.panjas.interdict")

    internal static let openAIAPIKey = KeychainConfiguration(
        service: "com.panjas.interdict", account: "openai-api-key", label: "Interdict OpenAI API Key",
        accessGroup: "8J2G689FCZ.com.panjas.interdict")
    internal static let mistralAPIKey = KeychainConfiguration(
        service: "com.panjas.interdict", account: "mistral-api-key", label: "Interdict Mistral API Key",
        accessGroup: "8J2G689FCZ.com.panjas.interdict")

    internal let service: String
    internal let account: String
    internal let label: String
    internal let accessGroup: String
}
