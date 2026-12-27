import Foundation

/// The part of an answer that has arrived so far. It is only for display: the final result always comes from the complete text
/// through `AnswerParser`.
internal struct PartialAnswer: Equatable, Sendable {
    private struct Answer: Decodable {
        struct AnswerSense: Decodable {
            let sense: String?
            let translation: String?
            let definition: String?
            let summary: String?
        }

        let result: String?
        let senses: [AnswerSense]?
    }

    internal let text: String
    internal let maximumSenses: Int

    /// The senses that have something to show. The last one may break off in the middle of a word.
    internal var senses: [Sense] {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: PartialJSON.closed(self.text)) else {
            return []
        }
        guard answer.result == "found" else {
            return []
        }
        let senses = (answer.senses ?? []).prefix(self.maximumSenses).map { sense in
            return Sense(
                label: sense.sense ?? "", translation: Self.shown(sense.translation), explanation: Self.shown(sense.definition ?? sense.summary))
        }
        return senses.filter { $0.translation != nil || $0.explanation != nil }
    }

    /// A field that has only just started is empty and shows nothing yet.
    private static func shown(_ text: String?) -> String? {
        return (text?.isEmpty == true) ? nil : text
    }
}
