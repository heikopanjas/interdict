import Foundation

/// How much a model reasons before it answers. The raw value is the vendors' name for the level, as sent and as stored in the
/// preferences. Their higher levels are left out, because the extra reasoning could exceed the output limit or the timeout.
internal enum ReasoningEffort: String, CaseIterable, Sendable {
    /// No reasoning. The case is not called `none`, which an optional effort would read as `nil`.
    case off = "none"
    case low
    case medium
    case high

    internal var displayName: String {
        switch self {
            case .off:
                return String(localized: "None")
            case .low:
                return String(localized: "Low")
            case .medium:
                return String(localized: "Medium")
            case .high:
                return String(localized: "High")
        }
    }
}
