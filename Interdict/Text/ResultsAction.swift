import Foundation

/// An action offered as a link inside the results text.
internal enum ResultsAction: Equatable, Sendable {
    /// Copies the plain text of one part of the section at this index.
    case copy(section: Int, part: SectionPart)
    /// Runs the visible input again.
    case retry
    case openSettings
    case openAccessibilitySettings

    internal static let scheme = "interdict-action"

    /// The link value stored in the attributed string.
    internal var link: String {
        switch self {
            case .copy(let section, let part):
                return "\(Self.scheme)://copy?section=\(section)&part=\(part.rawValue)"
            case .retry:
                return "\(Self.scheme)://retry"
            case .openSettings:
                return "\(Self.scheme)://open-settings"
            case .openAccessibilitySettings:
                return "\(Self.scheme)://open-accessibility-settings"
        }
    }

    internal var title: String {
        switch self {
            case .copy:
                return String(localized: "Copy")
            case .retry:
                return String(localized: "Try Again")
            case .openSettings:
                return String(localized: "Open Settings")
            case .openAccessibilitySettings:
                return String(localized: "Open Accessibility Settings")
        }
    }

    /// Reads an action from a clicked link. Links of other kinds are not actions.
    internal init?(link: Any) {
        guard let text = Self.text(of: link) else {
            return nil
        }
        guard let components = URLComponents(string: text) else {
            return nil
        }
        guard components.scheme == Self.scheme else {
            return nil
        }
        switch components.host {
            case "copy":
                let section = components.queryItems?.first { $0.name == "section" }?.value
                guard let index = section.flatMap({ Int($0) }) else {
                    return nil
                }
                let partName = components.queryItems?.first { $0.name == "part" }?.value
                guard let part = partName.flatMap({ SectionPart(rawValue: $0) }) else {
                    return nil
                }
                self = .copy(section: index, part: part)
            case "retry":
                self = .retry
            case "open-settings":
                self = .openSettings
            case "open-accessibility-settings":
                self = .openAccessibilitySettings
            default:
                return nil
        }
    }

    private static func text(of link: Any) -> String? {
        if let url = link as? URL {
            return url.absoluteString
        }
        return link as? String
    }
}
