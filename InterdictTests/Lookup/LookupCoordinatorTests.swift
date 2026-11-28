import Testing

@testable import Interdict

@MainActor
struct LookupCoordinatorTests {
    static let senses = ProviderOutcome.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], reliability: 90)

    @Test func combinedLookupSendsOneQueryAndFillsOneSection() async {
        let claude = StubProvider(id: .claude, result: .success(Self.senses))
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [claude]))
        var states: [LookupState] = []
        coordinator.onChange = { states.append($0) }

        await coordinator.start(.testing()).value

        #expect(claude.queries.count == 1)
        #expect(states.first?.sections == [LookupSection(provider: .claude, state: .loading)])
        #expect(coordinator.state?.sections == [LookupSection(provider: .claude, state: .loaded(Self.senses))])
    }

    @Test func failureFillsTheSection() async {
        let openAI = StubProvider(id: .openAI, result: .failure(.rejectedAPIKey))
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [openAI]))

        await coordinator.start(.testing(model: ModelChoice(provider: .openAI, model: "gpt-test"))).value

        #expect(coordinator.state?.sections == [LookupSection(provider: .openAI, state: .failed(.rejectedAPIKey))])
    }

    @Test func lateResultOfASupersededLookupIsDropped() async {
        let slow = GatedProvider(id: .claude, outcome: Self.senses)
        let fast = StubProvider(id: .claude, result: .success(.noMatch))
        let router = TextRoutingProvider(id: .claude, routes: ["yield": slow, "bond": fast])
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [router]))
        var states: [LookupState] = []
        coordinator.onChange = { states.append($0) }

        let firstTask = coordinator.start(.testing(text: "yield"))
        await coordinator.start(.testing(text: "bond")).value
        slow.open()
        await firstTask.value

        #expect(coordinator.state?.request == .testing(text: "bond"))
        #expect(coordinator.state?.sections.first?.state == .loaded(.noMatch))
        #expect(states.allSatisfy { $0.sections.first?.state != .loaded(Self.senses) })
    }

    @Test func cancelDropsPendingResults() async {
        let claude = GatedProvider(id: .claude, outcome: Self.senses)
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [claude]))
        var changes = 0
        coordinator.onChange = { _ in changes += 1 }

        let task = coordinator.start(.testing())
        coordinator.cancel()
        claude.open()
        await task.value

        #expect(changes == 1)
        #expect(coordinator.state?.sections.first?.state == .loading)
    }
}
