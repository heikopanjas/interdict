import CoreServices
import Foundation

/// Apple Dictionary Services, replaceable in tests.
internal struct DictionaryServicesAPI: Sendable {
    internal static let live = DictionaryServicesAPI(copyTextDefinition: DCSCopyTextDefinition)

    internal let copyTextDefinition: @Sendable (DCSDictionary?, CFString, CFRange) -> Unmanaged<CFString>?

    /// Returns the first entry that the active system dictionaries hold for the whole term, or `nil` without one.
    internal func definition(of term: String) -> String? {
        // CFRange counts UTF-16 code units, so the length must come from NSString, not from String.count.
        let range = CFRange(location: 0, length: (term as NSString).length)
        guard let entry = self.copyTextDefinition(nil, term as CFString, range) else {
            return nil
        }
        return entry.takeRetainedValue() as String
    }
}
