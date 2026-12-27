import Testing

@testable import Interdict

struct OpenAIEffortTableTests {
    @Test(arguments: ["gpt-5.1", "gpt-5.2", "gpt-5.2-2025-12-11", "gpt-5.4", "gpt-5.4-mini", "gpt-5.4-nano"])
    func modelsThatReasonOnlyWhenAskedAreRecommendedNone(id: String) {
        #expect(OpenAIEffortTable.support(for: id) == EffortSupport(levels: [.off, .low, .medium, .high], recommended: .off))
    }

    @Test(arguments: ["gpt-5.5", "gpt-5.5-2026-04-23", "gpt-5.6", "gpt-5.6-sol", "gpt-6-luna", "gpt-6-sol", "gpt-6.1-terra"])
    func modelsThatCanTurnReasoningOffOfferNone(id: String) {
        #expect(OpenAIEffortTable.support(for: id) == EffortSupport(levels: [.off, .low, .medium, .high], recommended: .low))
    }

    @Test(arguments: [
        "o1", "o3", "o3-mini", "o4-mini", "o4-mini-2025-04-16", "gpt-5", "gpt-5-mini", "gpt-5-nano", "gpt-5-2025-08-07",
        "gpt-5-mini-2025-08-07", "gpt-6-astra", "gpt-6.1-sol", "gpt-6.2-sol", "gpt-6.3-astra"
    ])
    func modelsThatAlwaysReasonDoNotOfferNone(id: String) {
        #expect(OpenAIEffortTable.support(for: id) == EffortSupport(levels: [.low, .medium, .high], recommended: .low))
    }

    @Test(arguments: [
        "gpt-4o", "gpt-4.1-mini", "gpt-5-codex", "gpt-5-chat-latest", "gpt-5.1-codex", "gpt-5.3-codex", "gpt-6-chat-latest", "gpt-5.50",
        "gpt-7", "gpt-60", "o10"
    ])
    func otherModelsGetNoEffort(id: String) {
        #expect(OpenAIEffortTable.support(for: id) == .unknown)
    }
}
