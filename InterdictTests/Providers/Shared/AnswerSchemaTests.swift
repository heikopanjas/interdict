import Foundation
import Testing

@testable import Interdict

struct AnswerSchemaTests {
    func senseSchema(for tasks: Set<LookupTask>, textKind: TextKind = .term) throws -> [String: Any] {
        let schema = try #require(
            try JSONSerialization.jsonObject(with: AnswerSchema.schema(for: tasks, textKind: textKind).data()) as? [String: Any])
        let properties = try #require(schema["properties"] as? [String: Any])
        let senses = try #require(properties["senses"] as? [String: Any])
        return try #require(senses["items"] as? [String: Any])
    }

    static let taskCases: [(Set<LookupTask>, [String])] = [
        ([.translate, .define], ["sense", "translation", "definition"]), ([.translate], ["sense", "translation"]),
        ([.define], ["sense", "definition"])
    ]

    @Test(arguments: Self.taskCases)
    func senseCarriesOnlyTheRequestedFields(tasks: Set<LookupTask>, required: [String]) throws {
        let sense = try self.senseSchema(for: tasks)
        #expect(sense["required"] as? [String] == required)
        #expect(Set((sense["properties"] as? [String: Any])?.keys.map { $0 } ?? []) == Set(required))
        #expect(sense["additionalProperties"] as? Bool == false)
    }

    @Test func passagesAskForASummaryField() throws {
        let sense = try self.senseSchema(for: [.translate, .define], textKind: .passage)
        #expect(sense["required"] as? [String] == ["sense", "summary", "translation"])
        #expect(AnswerSchema.definitionField(for: .term) == "definition")
    }

    static let orders: [(TextKind, [String])] = [
        (.term, ["result", "senses", "sense", "translation", "definition", "reliability"]),
        (.passage, ["result", "senses", "sense", "summary", "translation", "reliability"])
    ]

    /// Checked on the encoded text, because a decoded object no longer knows the order of its members.
    @Test(arguments: Self.orders)
    func encodedPropertiesFollowTheOrderOfTheWindow(textKind: TextKind, fields: [String]) throws {
        let schema = String(decoding: try AnswerSchema.schema(for: [.translate, .define], textKind: textKind).data(), as: UTF8.self)
        let positions = fields.compactMap { schema.range(of: "\"\($0)\":{")?.lowerBound }
        #expect(positions.count == fields.count)
        #expect(positions == positions.sorted())
    }

    @Test func answerDeclaresResultUncertaintyAndSenses() throws {
        let schema = try #require(
            try JSONSerialization.jsonObject(with: AnswerSchema.schema(for: [.translate], textKind: .term).data()) as? [String: Any])
        #expect(schema["required"] as? [String] == ["result", "senses", "reliability"])
        #expect(schema["additionalProperties"] as? Bool == false)
        let result = try #require((schema["properties"] as? [String: Any])?["result"] as? [String: Any])
        #expect(result["enum"] as? [String] == ["found", "no_match"])
    }
}
