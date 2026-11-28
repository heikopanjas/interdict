import Foundation

/// What sets one model vendor's API apart: its requests, its response envelope, its errors, and its model list.
internal protocol ModelAPI: Sendable {
    var providerID: ProviderID { get }
    /// The model used when the query names none. Empty when the user must choose one.
    var defaultModel: String { get }
    /// Longer text is not sent.
    var maximumTextLength: Int { get }

    /// A problem with a stored key that makes sending pointless, such as a Claude subscription token.
    func keyProblem(for key: String) -> LookupError?
    func lookupRequest(for query: ProviderQuery, model: String, apiKey: String) throws(LookupError) -> URLRequest
    func outcome(from data: Data, query: ProviderQuery) throws(LookupError) -> ProviderOutcome
    func error(status: Int, body: Data, retryAfter: String?) -> LookupError
    func modelsRequest(apiKey: String) throws(LookupError) -> URLRequest
    func models(from data: Data) throws(LookupError) -> [ModelInfo]
}
