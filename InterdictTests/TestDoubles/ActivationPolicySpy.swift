import AppKit

@testable import Interdict

/// Records activation policy changes and activations instead of applying them to the test host.
@MainActor
final class ActivationPolicySpy: ActivationPolicyControlling {
    var policy: NSApplication.ActivationPolicy
    var acceptsChanges = true
    private(set) var requestedPolicies: [NSApplication.ActivationPolicy] = []
    private(set) var activationCount = 0

    init(policy: NSApplication.ActivationPolicy = .regular) {
        self.policy = policy
    }

    func activationPolicy() -> NSApplication.ActivationPolicy {
        return self.policy
    }

    func setActivationPolicy(_ activationPolicy: NSApplication.ActivationPolicy) -> Bool {
        self.requestedPolicies.append(activationPolicy)
        if self.acceptsChanges == true {
            self.policy = activationPolicy
        }
        return self.acceptsChanges
    }

    func activate() {
        self.activationCount += 1
    }
}
