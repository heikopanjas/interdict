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

    static let partial = PartialAnswer(text: #"{"result":"found","senses":[{"sense":"finance","translation":"Ren"#, maximumSenses: 3)
    static let partialSenses = [Sense(label: "finance", translation: "Ren", explanation: nil)]

    /// Starts a lookup whose partial answer shows while the outcome waits at the gate.
    func streaming(_ provider: any LookupProvider) async -> (LookupCoordinator, Task<Void, Never>) {
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [provider]), updateInterval: .zero)
        let (changes, continuation) = AsyncStream.makeStream(of: LookupState.self)
        coordinator.onChange = { continuation.yield($0) }
        let task = coordinator.start(.testing())
        for await state in changes where state.sections.first?.state == .streaming(Self.partialSenses) {
            break
        }
        return (coordinator, task)
    }

    @Test func partialAnswersShowBeforeTheFinalState() async {
        let claude = GatedProvider(id: .claude, outcome: Self.senses, partial: Self.partial)
        let (coordinator, task) = await self.streaming(claude)
        #expect(coordinator.state?.sections.first?.state == .streaming(Self.partialSenses))
        claude.open()
        await task.value
        #expect(coordinator.state?.sections.first?.state == .loaded(Self.senses))
    }

    @Test func aNewLookupReplacesAPartialAnswer() async {
        let claude = GatedProvider(id: .claude, outcome: Self.senses, partial: Self.partial)
        let (coordinator, task) = await self.streaming(claude)
        coordinator.start(.testing(text: "bond"))
        #expect(coordinator.state?.sections.first?.state == .loading)
        coordinator.cancel()
        claude.open()
        await task.value
        #expect(coordinator.state?.request == .testing(text: "bond"))
        #expect(coordinator.state?.sections.first?.state == .loading)
    }

    @Test func partialAnswersWithNothingNewAreSkipped() async {
        let empty = PartialAnswer(text: #"{"result":"#, maximumSenses: 3)
        let coordinator = LookupCoordinator(
            registry: ProviderRegistry(providers: [StubProvider(id: .claude, result: .success(Self.senses), partials: [empty])]))
        var states: [SectionState?] = []
        coordinator.onChange = { states.append($0.sections.first?.state) }
        await coordinator.start(.testing()).value
        #expect(states == [.loading, .loaded(Self.senses)])
    }
}
