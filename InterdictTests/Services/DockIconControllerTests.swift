import AppKit
import Testing

@testable import Interdict

@MainActor
struct DockIconControllerTests {
    let store = KeyValueStoreDouble()
    let application = ActivationPolicySpy(policy: .regular)

    var controller: DockIconController {
        return DockIconController(preferences: Preferences(store: self.store), application: self.application)
    }

    @Test(arguments: [(true, NSApplication.ActivationPolicy.regular), (false, .accessory)])
    func launchAppliesThePreferenceQuietly(showsDockIcon: Bool, policy: NSApplication.ActivationPolicy) {
        Preferences(store: self.store).showsDockIcon = showsDockIcon
        self.controller.applyPreference()
        #expect(self.application.requestedPolicies == [policy])
        #expect(self.application.activationCount == 0)
    }

    @Test func changingTheSettingSavesAppliesAndActivates() {
        let controller = self.controller
        controller.setShowsDockIcon(false)
        #expect(Preferences(store: self.store).showsDockIcon == false)
        #expect(controller.isDockIconVisible == false)
        #expect(self.application.activationCount == 1)
        controller.setShowsDockIcon(true)
        #expect(controller.isDockIconVisible == true)
    }

    @Test func refusedPolicyChangeShowsTheEffectiveState() {
        self.application.acceptsChanges = false
        let controller = self.controller
        controller.setShowsDockIcon(false)
        #expect(Preferences(store: self.store).showsDockIcon == false)
        #expect(controller.isDockIconVisible == true)
    }
}
