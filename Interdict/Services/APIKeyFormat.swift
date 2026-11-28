import Foundation

/// Checks and masks Claude API keys without ever logging them.
internal enum APIKeyFormat {
    private static let subscriptionTokenPrefix = "sk-ant-oat"
    private static let mask = "••••"

    /// Removes surrounding whitespace and newlines, which pasted keys often carry.
    internal static func normalized(_ key: String) -> String {
        return key.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Claude subscription tokens look like API keys, but the Messages API refuses them.
    internal static func isSubscriptionToken(_ key: String) -> Bool {
        return key.hasPrefix(Self.subscriptionTokenPrefix)
    }

    /// Shows at most the last four characters of the key.
    internal static func masked(_ key: String) -> String {
        if key.count <= 4 {
            return Self.mask
        }
        return "\(Self.mask) \(key.suffix(4))"
    }
}
