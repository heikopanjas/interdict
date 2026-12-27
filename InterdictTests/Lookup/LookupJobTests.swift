import Testing

@testable import Interdict

struct LookupJobTests {
    static let senses = ProviderOutcome.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], reliability: 90)

    @Test func lookupAsksTheChosenModelForBothTasksInOneJob() {
        let openAI = StubProvider(id: .openAI, result: .success(Self.senses))
        let request = LookupRequest.testing(
            context: "The bond yields 4%.", model: ModelChoice(provider: .openAI, model: "gpt-test", effort: .high))
        let job = LookupJob.job(for: request, registry: ProviderRegistry(providers: [openAI]))
        #expect(job.providerID == .openAI)
        #expect(job.provider?.id == .openAI)
        #expect(job.query.tasks == [.translate, .define])
        #expect(job.query.model == "gpt-test")
        #expect(job.query.effort == .high)
        #expect(job.query.context == "The bond yields 4%.")
    }

    @Test func queriesCarryTheRequestLanguages() {
        let claude = StubProvider(id: .claude, result: .success(Self.senses))
        let request = LookupRequest(
            input: LookupRequest.testing().input, sourceLanguage: .english, translationLanguage: .german, explanationLanguage: .english,
            model: .standard)
        let query = LookupJob.job(for: request, registry: ProviderRegistry(providers: [claude])).query
        #expect(query.text == "yield")
        #expect(query.sourceLanguage == .english)
        #expect(query.translationLanguage == .german)
        #expect(query.explanationLanguage == .english)
        #expect(query.model == "claude-haiku-5-5")
    }

    @Test func missingProviderFailsTheLookup() async {
        let job = LookupJob.job(for: .testing(), registry: ProviderRegistry(providers: []))
        #expect(job.provider == nil)
        #expect(await job.run() == .failed(.requestFailed))
    }

    @Test(arguments: [Result<ProviderOutcome, LookupError>.success(.noMatch), .failure(.refused)])
    func runReportsTheProviderResult(result: Result<ProviderOutcome, LookupError>) async {
        let provider = StubProvider(id: .claude, result: result)
        let job = LookupJob.job(for: .testing(), registry: ProviderRegistry(providers: [provider]))
        switch result {
            case .success(let outcome):
                #expect(await job.run() == .loaded(outcome))
            case .failure(let error):
                #expect(await job.run() == .failed(error))
        }
    }
}
