import Testing

@testable import Interdict

struct ModelChoiceTests {
    @Test func storageValueRoundTrips() {
        let choice = ModelChoice(provider: .mistral, model: "mistral-small:latest")
        #expect(choice.storageValue == "mistral:mistral-small:latest")
        #expect(ModelChoice(storageValue: choice.storageValue) == choice)
    }

    @Test(arguments: ["claude", "unknown:model"])
    func malformedStorageValuesReadAsNothing(storageValue: String) {
        #expect(ModelChoice(storageValue: storageValue) == nil)
    }

    @Test func standardChoiceIsHaiku() {
        #expect(ModelChoice.standard == ModelChoice(provider: .claude, model: "claude-haiku-5-5"))
    }
}
