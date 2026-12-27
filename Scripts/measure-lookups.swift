// Times lookups against the real APIs, with the app's own requests and parsers. Run it through Scripts/measure-lookups.sh.
//
// Each sample is looked up with every variant in turn, so all variants see the same conditions. The first round is reported on its
// own, because it can include setting up the connection and compiling the answer schema.

import Foundation

struct Sample: Sendable {
    let name: String
    let text: String

    static let all = [
        Sample(name: "ambiguous term", text: "yield"),
        Sample(name: "plain term", text: "refrigerator"),
        Sample(name: "idiom", text: "the ball is in your court"),
        Sample(
            name: "passage",
            text: """
                The city council voted on Tuesday to close the old harbor road to cars for a trial period of six months. Supporters say \
                the change will make the waterfront safer for cyclists and give the cafés along the quay more room for tables. Several \
                shop owners disagree: they fear that customers from the suburbs will simply drive elsewhere. The council promised to \
                publish traffic counts every month and to reopen the road early if sales in the district fall by more than a tenth.
                """)
    ]
}

/// One way to ask: an API, a model, and JSON members to add to the body the app sends.
struct Variant: Sendable {
    let name: String
    let api: any ModelAPI
    let model: String
    let apiKey: String
    let addedMembers: String

    /// The app's own request. Added members go in front, so the rest of the body stays byte for byte what the app sends. An added
    /// effort takes the place of the app's.
    func request(for query: ProviderQuery) throws(LookupError) -> URLRequest {
        var request = try self.api.lookupRequest(for: query, model: self.model, apiKey: self.apiKey)
        if self.addedMembers.isEmpty == false {
            var body = String(decoding: request.httpBody ?? Data(), as: UTF8.self)
            if self.addedMembers.hasPrefix(#""reasoning":"#) == true {
                body = body.replacingOccurrences(of: #""reasoning":{"effort":"\#(OpenAIConfiguration.standard.effort)"},"#, with: "")
            }
            request.httpBody = Data("{\(self.addedMembers),\(body.dropFirst())".utf8)
        }
        return request
    }
}

struct Measurement: Sendable {
    let milliseconds: Int64
    let usage: TokenUsage?
    let result: Result<ProviderOutcome, LookupError>

    var isFailure: Bool {
        return (try? self.result.get()) == nil
    }
}

struct UsageEnvelope: Decodable {
    let usage: TokenUsage?
}

@main
struct MeasureLookups {
    /// Seconds after which a lookup counts as failed, so a stuck request cannot hold up the run.
    static let longestLookup: TimeInterval = 45
    /// A variant that failed this often on a sample is not asked again.
    static let toleratedFailures = 2

    static func main() async {
        let environment = ProcessInfo.processInfo.environment
        let rounds = CommandLine.arguments.dropFirst().first.flatMap { Int($0) } ?? 5
        let variants = Self.variants(from: environment)
        if variants.isEmpty == true || rounds < 1 {
            print("Set ANTHROPIC_API_KEY, or OPENAI_API_KEY together with OPENAI_MODEL. The optional argument is the number of rounds.")
            exit(1)
        }
        print("\(Sample.all.count * variants.count * (rounds + 1)) billed requests at most, \(rounds) timed rounds after the first one.\n")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForResource = Self.longestLookup
        let session = URLSession(configuration: configuration)
        // Samples run side by side to keep the whole run short. The variants of one sample never overlap.
        await withTaskGroup(of: String.self) { group in
            for sample in Sample.all {
                group.addTask {
                    return await Self.report(on: sample, variants: variants, rounds: rounds, session: session)
                }
            }
            // Each report appears as soon as its sample is done, so stopping the run early keeps the finished ones.
            for await report in group {
                print("\n\(report)")
            }
        }
    }

    static func variants(from environment: [String: String]) -> [Variant] {
        var variants: [Variant] = []
        if let key = environment["ANTHROPIC_API_KEY"], key.isEmpty == false {
            let model = environment["CLAUDE_MODEL"] ?? ClaudeConfiguration.standard.model
            let api = ClaudeAPI(configuration: .standard)
            variants.append(Variant(name: "\(model), as in the app", api: api, model: model, apiKey: key, addedMembers: ""))
            variants.append(
                Variant(name: "\(model), no thinking", api: api, model: model, apiKey: key, addedMembers: #""thinking":{"type":"disabled"}"#))
        }
        if let key = environment["OPENAI_API_KEY"], key.isEmpty == false, let model = environment["OPENAI_MODEL"], model.isEmpty == false {
            let api = OpenAIAPI(configuration: .standard)
            variants.append(Variant(name: "\(model), as in the app", api: api, model: model, apiKey: key, addedMembers: ""))
            variants.append(
                Variant(name: "\(model), medium effort", api: api, model: model, apiKey: key, addedMembers: #""reasoning":{"effort":"medium"}"#))
        }
        return variants
    }

    static func report(on sample: Sample, variants: [Variant], rounds: Int, session: URLSession) async -> String {
        let query = ProviderQuery(
            tasks: [.translate, .define], text: sample.text, context: nil, sourceLanguage: .automatic, translationLanguage: .german,
            explanationLanguage: .german)
        var measurements = Array(repeating: [Measurement](), count: variants.count)
        for round in 0 ... rounds {
            // Every other round runs backwards, so no variant always goes first.
            let order = (round.isMultiple(of: 2) == true) ? Array(variants.indices) : variants.indices.reversed()
            for index in order where measurements[index].filter({ $0.isFailure == true }).count < Self.toleratedFailures {
                let measurement = await Self.measure(variants[index], query: query, session: session)
                measurements[index].append(measurement)
                let outcome = (measurement.isFailure == true) ? "failed after" : "answered in"
                Self.showProgress(
                    "\(sample.name), round \(round + 1) of \(rounds + 1), \(variants[index].name): \(outcome) \(measurement.milliseconds) ms")
            }
        }
        var lines = ["== \(sample.name) (\(sample.text.count) characters)"]
        for (variant, all) in zip(variants, measurements) {
            lines.append("\(variant.name)")
            lines.append("  \(Self.summary(of: Array(all.dropFirst()))); first \(all[0].milliseconds) ms")
        }
        for (variant, all) in zip(variants, measurements) {
            lines.append("-- last answer of \(variant.name)")
            lines.append(Self.text(of: all[all.count - 1].result))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Progress goes to standard error, so the reports can be redirected on their own.
    static func showProgress(_ line: String) -> Void {
        FileHandle.standardError.write(Data("  \(line)\n".utf8))
    }

    static func measure(_ variant: Variant, query: ProviderQuery, session: URLSession) async -> Measurement {
        let start = ContinuousClock.now
        var body = Data()
        var result: Result<ProviderOutcome, LookupError>
        do {
            let request = try variant.request(for: query)
            let (data, response) = try await session.data(for: request)
            body = data
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200 {
                result = .success(try variant.api.outcome(from: data, query: query))
            }
            else {
                result = .failure(variant.api.error(status: status, body: data, retryAfter: nil))
            }
        }
        catch {
            result = .failure((error as? LookupError) ?? .networkUnavailable)
        }
        let elapsed = start.duration(to: ContinuousClock.now).milliseconds
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return Measurement(milliseconds: elapsed, usage: (try? decoder.decode(UsageEnvelope.self, from: body))?.usage, result: result)
    }

    /// Times and tokens of the successful lookups only: a rejected request is quick and would look like a gain.
    static func summary(of measurements: [Measurement]) -> String {
        let answered = measurements.filter { $0.isFailure == false }
        let times = answered.map(\.milliseconds).sorted()
        guard let fastest = times.first, let slowest = times.last else {
            return "no answers, \(measurements.count) failed"
        }
        let output = Self.median(answered.compactMap { $0.usage?.outputTokens }.map(Int64.init))
        let thinking = Self.median(answered.compactMap { $0.usage?.thinkingTokens }.map(Int64.init))
        return "median \(Self.median(times)) ms (\(fastest) to \(slowest)), output tokens \(output), of them thinking \(thinking), "
            + "\(measurements.count - answered.count) failed"
    }

    static func median(_ values: [Int64]) -> String {
        let sorted = values.sorted()
        if sorted.isEmpty == true {
            return "unknown"
        }
        return String((sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2)
    }

    static func text(of result: Result<ProviderOutcome, LookupError>) -> String {
        switch result {
            case .success(.senses(let senses, let reliability)):
                let lines = senses.map { "  [\($0.label)] \($0.translation ?? "") | \($0.explanation ?? "")" }
                return (lines + ["  reliability \(reliability)"]).joined(separator: "\n")
            case .success(.noMatch):
                return "  no match"
            case .failure(let error):
                return "  failed: \(error)"
        }
    }
}
