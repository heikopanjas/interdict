/// A provider that lists the models it offers for the stored API key.
internal protocol ModelListing: Sendable {
    var id: ProviderID { get }
    /// The model chosen when the user picks this provider and its list does not offer it. Empty when the list decides.
    var defaultModel: String { get }

    func models() async throws(LookupError) -> [ModelInfo]
}
