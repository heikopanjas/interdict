@testable import Interdict

/// Lists scripted models, or fails, for one provider.
struct ModelListingStub: ModelListing {
    let id: ProviderID
    let result: Result<[ModelInfo], LookupError>
    var defaultModel = ""

    func models() async throws(LookupError) -> [ModelInfo] {
        return try self.result.get()
    }
}
