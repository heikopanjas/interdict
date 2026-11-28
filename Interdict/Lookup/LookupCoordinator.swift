/// Runs lookups: one request to the chosen model, whose section updates when the answer arrives.
///
/// A new lookup supersedes the previous one. Results that arrive for a superseded or cancelled lookup are dropped.
@MainActor
internal final class LookupCoordinator {
    internal var onChange: (LookupState) -> Void = { _ in }
    internal private(set) var state: LookupState?

    private let registry: ProviderRegistry
    private var generation = 0
    private var task: Task<Void, Never>?

    internal init(registry: ProviderRegistry) {
        self.registry = registry
    }

    /// Starts a lookup and returns its task, which finishes when every section has its final state.
    @discardableResult
    internal func start(_ request: LookupRequest) -> Task<Void, Never> {
        self.task?.cancel()
        self.generation += 1
        let generation = self.generation
        let jobs = [LookupJob.job(for: request, registry: self.registry)]
        self.publish(LookupState(request: request, sections: jobs.map { LookupSection(provider: $0.providerID, state: .loading) }))
        let task = Task { [weak self] in
            await withTaskGroup(of: (Int, SectionState).self) { group in
                for (index, job) in jobs.enumerated() {
                    group.addTask {
                        return (index, await job.run())
                    }
                }
                for await (index, sectionState) in group {
                    self?.apply(sectionState, toSection: index, generation: generation)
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

    private func apply(_ sectionState: SectionState, toSection index: Int, generation: Int) -> Void {
        guard generation == self.generation else {
            return
        }
        // Cancelling or superseding a lookup changes the generation, so this check also drops results of cancelled lookups.
        self.state?.sections[index].state = sectionState
        if let state = self.state {
            self.publish(state)
        }
    }

    private func publish(_ state: LookupState) -> Void {
        self.state = state
        self.onChange(state)
    }
}
