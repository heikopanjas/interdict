/// The models API answer: the models the key may use, with what each supports.
internal struct ClaudeModelsResponse: Decodable, Sendable {
    internal struct Support: Decodable, Sendable {
        internal let supported: Bool
    }

    internal struct Effort: Decodable, Sendable {
        internal let low: Support?
        internal let medium: Support?
        internal let high: Support?

        internal var levels: [ReasoningEffort] {
            let levels: [(ReasoningEffort, Support?)] = [(.low, self.low), (.medium, self.medium), (.high, self.high)]
            return levels.filter { $0.1?.supported == true }.map(\.0)
        }
    }

    internal struct Capabilities: Decodable, Sendable {
        internal let structuredOutputs: Support?
        internal let effort: Effort?
    }

    internal struct Model: Decodable, Sendable {
        internal let id: String
        internal let displayName: String
        internal let capabilities: Capabilities?

        /// Interdict asks for structured output at low effort, so a model must support both.
        internal var isSuitable: Bool {
            return self.effortLevels.contains(.low) == true && self.capabilities?.structuredOutputs?.supported == true
        }

        internal var effortLevels: [ReasoningEffort] {
            return self.capabilities?.effort?.levels ?? []
        }
    }

    internal let data: [Model]
}
