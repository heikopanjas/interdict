import AppKit

/// Resolves the font for each text role. A bundled typeface only needs another implementation of this protocol.
@MainActor
internal protocol FontProviding {
    func font(for role: TextRole) -> NSFont
}
