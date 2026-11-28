import Testing

@testable import Interdict

@MainActor
struct LookupCoordinatorTests {
    static let senses = ProviderOutcome.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], uncertain: false)

    @Test func combinedLookupSendsOneQueryAndFillsOneSection() async {
        let claude = StubProvider(id: .claude, capabilities: .everything, result: .success(Self.senses))
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [claude]))
        var states: [LookupState] = []
        coordinator.onChange = { states.append($0) }

        await coordinator.start(.testing()).value

        #expect(claude.queries.count == 1)
        #expect(states.first?.sections == [LookupSection(kind: .combined, provider: .claude, state: .loading)])
        #expect(coordinator.state?.sections == [LookupSection(kind: .combined, provider: .claude, state: .loaded(Self.senses))])
    }

    @Test func oneFailingSectionLeavesTheOtherToFinish() async {
        let claude = StubProvider(id: .claude, capabilities: .everything, result: .failure(.rejectedAPIKey))
        let dictionary = StubProvider(id: .macOSDictionary, capabilities: .definitionsOnly, result: .success(.entry("yield: produce")))
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [claude, dictionary]))

        await coordinator.start(.testing(definition: .macOSDictionary)).value

        #expect(
            coordinator.state?.sections == [
                LookupSection(kind: .translation, provider: .claude, state: .failed(.rejectedAPIKey)),
                LookupSection(kind: .definition, provider: .macOSDictionary, state: .loaded(.entry("yield: produce")))
            ])
    }

    @Test func sectionsFinishIndependently() async {
        let claude = GatedProvider(id: .claude, capabilities: .everything, outcome: Self.senses)
        let dictionary = StubProvider(id: .macOSDictionary, capabilities: .definitionsOnly, result: .success(.noMatch))
        let coordinator = LookupCoordinator(registry: ProviderRegistry(providers: [claude, dictionary]))
        var states: [LookupState] = []
        coordinator.onChange = { states.append($0) }

        let task = coordinator.start(.testing(definition: .macOSDictionary))
        claude.open()
        await task.value

        #expect(states.count == 3)
        #expect(states.last?.sections.map(\.state) == [.loaded(Self.senses), .loaded(.noMatch)])
    }

    @Test func lateResultOfASupersededLookupIsDropped() async {
        let slow = GatedProvider(id: .claude, capabilities: .everything, outcome: Self.senses)
        let fast = StubProvider(id: .claude, capabilities: .everything, result: .success(.noMatch))
        let router = TextRoutingProvider(id: .claude, capabilities: .everything, routes: ["yield": slow, "bond": fast])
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
        let claude = GatedProvider(id: .claude, capabilities: .everything, outcome: Self.senses)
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
