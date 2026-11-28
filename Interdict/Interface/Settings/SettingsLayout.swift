import AppKit

/// Shared layout for Settings panes.
@MainActor
internal enum SettingsLayout {
    internal static let margin: CGFloat = 20

    /// Wraps the content in a view with the standard margins.
    internal static func container(for content: NSView) -> NSView {
        let container = NSView()
        content.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: container.topAnchor, constant: Self.margin),
            content.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -Self.margin),
            content.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: Self.margin),
            content.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -Self.margin)
        ])
        return container
    }
}
