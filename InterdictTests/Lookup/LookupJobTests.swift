import Testing

@testable import Interdict

struct LookupJobTests {
    static let senses = ProviderOutcome.senses([Sense(label: "finance", translation: "Rendite", explanation: "Ertrag")], uncertain: false)

    @Test func oneProviderWithCombinedSupportMakesOneCombinedJob() {
        let claude = StubProvider(id: .claude, capabilities: .everything, result: .success(Self.senses))
        let jobs = LookupJob.jobs(for: .testing(context: "The bond yields 4%."), registry: ProviderRegistry(providers: [claude]))
        #expect(jobs.map(\.kind) == [.combined])
        #expect(jobs.first?.query.tasks == [.translate, .define])
        #expect(jobs.first?.query.context == "The bond yields 4%.")
    }

    @Test func differentProvidersMakeOneJobEach() {
        let claude = StubProvider(id: .claude, capabilities: .everything, result: .success(Self.senses))
        let dictionary = StubProvider(id: .macOSDictionary, capabilities: .definitionsOnly, result: .success(.entry("yield")))
        let request = LookupRequest.testing(context: "The bond yields 4%.", definition: .macOSDictionary)
        let jobs = LookupJob.jobs(for: request, registry: ProviderRegistry(providers: [claude, dictionary]))
        #expect(jobs.map(\.kind) == [.translation, .definition])
        #expect(jobs.map(\.providerID) == [.claude, .macOSDictionary])
        #expect(jobs.map(\.query.tasks) == [[.translate], [.define]])
        #expect(jobs.map(\.query.context) == ["The bond yields 4%.", nil])
    }

    @Test func oneProviderWithoutCombinedSupportMakesTwoJobs() {
        let provider = StubProvider(id: .claude, capabilities: .separateTasks, result: .success(Self.senses))
        let jobs = LookupJob.jobs(for: .testing(context: "context"), registry: ProviderRegistry(providers: [provider]))
        #expect(jobs.map(\.kind) == [.translation, .definition])
        #expect(jobs.map(\.query.context) == [nil, nil])
    }

    @Test func queriesCarryTheRequestLanguages() {
        let claude = StubProvider(id: .claude, capabilities: .everything, result: .success(Self.senses))
        let request = LookupRequest(
            input: LookupRequest.testing().input, sourceLanguage: .english, translationLanguage: .german, explanationLanguage: .english,
            translationProvider: .claude, definitionProvider: .claude)
        let query = LookupJob.jobs(for: request, registry: ProviderRegistry(providers: [claude])).first?.query
        #expect(query?.text == "yield")
        #expect(query?.sourceLanguage == .english)
        #expect(query?.translationLanguage == .german)
        #expect(query?.explanationLanguage == .english)
    }

    @Test func missingProviderFailsItsSection() async {
        let jobs = LookupJob.jobs(for: .testing(), registry: ProviderRegistry(providers: []))
        #expect(jobs.map(\.kind) == [.translation, .definition])
        for job in jobs {
            #expect(await job.run() == .failed(.requestFailed))
        }
    }

    @Test(arguments: [Result<ProviderOutcome, LookupError>.success(.noMatch), .failure(.refused)])
    func runReportsTheProviderResult(result: Result<ProviderOutcome, LookupError>) async {
        let provider = StubProvider(id: .claude, capabilities: .everything, result: result)
        let job = LookupJob.jobs(for: .testing(), registry: ProviderRegistry(providers: [provider]))[0]
        switch result {
            case .success(let outcome):
                #expect(await job.run() == .loaded(outcome))
            case .failure(let error):
                #expect(await job.run() == .failed(error))
        }
    }
}
