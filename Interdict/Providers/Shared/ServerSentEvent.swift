import Foundation

/// Reads server-sent events line by line. Claude and OpenAI send each event's JSON on one `data:` line and repeat the event's name in
/// it, so the other lines carry nothing new.
internal enum ServerSentEvent {
    private static let prefix = Data("data:".utf8)

    /// The JSON of a `data:` line, or `nil` for any other line.
    internal static func json(in line: Data) -> Data? {
        guard line.starts(with: Self.prefix) == true else {
            return nil
        }
        return Data(line.dropFirst(Self.prefix.count))
    }
}
