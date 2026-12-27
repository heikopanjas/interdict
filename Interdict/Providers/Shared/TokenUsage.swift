/// The output tokens of one answer, as Claude and OpenAI report them. Every field is optional, so a missing count never fails a lookup.
internal struct TokenUsage: Decodable, Equatable, Sendable {
    internal struct Details: Decodable, Equatable, Sendable {
        /// Claude's name for the tokens spent on thinking.
        internal let thinkingTokens: Int?
        /// OpenAI's name for them.
        internal let reasoningTokens: Int?
    }

    /// Every generated token, thinking included.
    internal let outputTokens: Int?
    internal let outputTokensDetails: Details?

    /// The part of the output tokens spent on thinking.
    internal var thinkingTokens: Int? {
        return self.outputTokensDetails?.thinkingTokens ?? self.outputTokensDetails?.reasoningTokens
    }

    /// The token counts, for diagnostics.
    internal static func diagnosticSummary(of usage: TokenUsage?) -> String {
        return "output tokens \(Self.text(for: usage?.outputTokens)), thinking tokens \(Self.text(for: usage?.thinkingTokens))"
    }

    private static func text(for count: Int?) -> String {
        guard let count = count else {
            return "unknown"
        }
        return String(count)
    }
}
