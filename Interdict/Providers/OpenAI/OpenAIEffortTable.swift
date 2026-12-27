import Foundation

/// The efforts of the OpenAI models, by family. OpenAI's model list does not report them, so a new family is added here once its
/// model page has been checked. A level that a model rejects would fail every lookup.
internal enum OpenAIEffortTable {
    private static let optionalDate = "(-[0-9]{4}-[0-9]{2}-[0-9]{2})?$"
    /// These do not reason on their own, so any effort would slow them down.
    private static let reasonsOnlyWhenAsked = "^gpt-5\\.[124](-mini|-nano)?\(Self.optionalDate)"
    /// These reason at medium effort on their own, and can also be told not to.
    private static let canTurnOff = "^(gpt-5\\.5|gpt-5\\.6(-sol|-luna|-terra)?|gpt-6-(sol|luna)|gpt-6\\.1-terra)\(Self.optionalDate)"
    /// These reason at medium effort on their own, and may reject "none".
    private static let alwaysReasons = "^(o[134]|gpt-5\\.[56]|gpt-6)(?![0-9])|^gpt-5(-mini|-nano)?\(Self.optionalDate)"

    internal static func support(for id: String) -> EffortSupport {
        if id.contains("chat") == true {
            return .unknown
        }
        if Self.matches(id, Self.reasonsOnlyWhenAsked) == true {
            return EffortSupport(levels: ReasoningEffort.allCases, recommended: .off)
        }
        if Self.matches(id, Self.canTurnOff) == true {
            return EffortSupport(levels: ReasoningEffort.allCases, recommended: .low)
        }
        if Self.matches(id, Self.alwaysReasons) == true {
            return EffortSupport(levels: [.low, .medium, .high], recommended: .low)
        }
        return .unknown
    }

    private static func matches(_ id: String, _ pattern: String) -> Bool {
        return id.range(of: pattern, options: .regularExpression) != nil
    }
}
