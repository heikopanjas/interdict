/// Runs lookups: one request to the chosen model, whose section fills while the answer arrives.
///
/// A new lookup supersedes the previous one. Results that arrive for a superseded or cancelled lookup are dropped.
@MainActor
internal final class LookupCoordinator {
    internal var onChange: (LookupState) -> Void = { _ in }
    internal private(set) var state: LookupState?

    private let registry: ProviderRegistry
    /// The shortest time between two updates of a partial answer.
    private let updateInterval: Duration
    private var generation = 0
    private var task: Task<Void, Never>?

    internal init(registry: ProviderRegistry, updateInterval: Duration = .milliseconds(50)) {
        self.registry = registry
        self.updateInterval = updateInterval
    }

    /// Starts a lookup and returns its task, which finishes when the section has its final state.
    @discardableResult
    internal func start(_ request: LookupRequest) -> Task<Void, Never> {
        self.task?.cancel()
        self.generation += 1
        let generation = self.generation
        let job = LookupJob.job(for: request, registry: self.registry)
        self.publish(LookupState(request: request, sections: [LookupSection(provider: job.providerID, state: .loading)]))
        let task = Task { [weak self, updateInterval = self.updateInterval] in
            let start = ContinuousClock.now
            var shown: [Sense] = []
            for await progress in job.progress() {
                switch progress {
                    case .partial(let answer):
                        let senses = answer.senses
                        if senses.isEmpty == true || senses == shown {
                            continue
                        }
                        if shown.isEmpty == true {
                            let elapsed = start.duration(to: ContinuousClock.now).milliseconds
                            DiagnosticLog.providers.notice("First part of the answer shown after \(elapsed, privacy: .public) ms")
                        }
                        shown = senses
                        self?.apply(.streaming(senses), generation: generation)
                        // Whatever arrives meanwhile is read right after the pause, so the newest text never waits longer than this.
                        try? await Task.sleep(for: updateInterval)
                    case .finished(let sectionState):
                        self?.apply(sectionState, generation: generation)
                }
            }
        }
        self.task = task
        return task
    }

    /// Stops the current lookup. Its pending results are dropped.
    internal func cancel() -> Void {
        self.task?.cancel()
        self.task = nil
        self.generation += 1
    }

    private func apply(_ sectionState: SectionState, generation: Int) -> Void {
        guard generation == self.generation else {
            return
        }
        // Cancelling or superseding a lookup changes the generation, so this check also drops results of cancelled lookups.
        self.state?.sections[0].state = sectionState
        if let state = self.state {
            self.publish(state)
        }
    }

    private func publish(_ state: LookupState) -> Void {
        self.state = state
        self.onChange(state)
    }
}
