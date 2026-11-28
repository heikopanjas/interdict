import Foundation

/// A language that Interdict translates into or explains in.
internal enum Language: String, CaseIterable, Sendable {
    case german = "de"
    case english = "en"

    internal var displayName: String {
        switch self {
            case .german:
                return String(localized: "German")
            case .english:
                return String(localized: "English")
        }
    }
}
