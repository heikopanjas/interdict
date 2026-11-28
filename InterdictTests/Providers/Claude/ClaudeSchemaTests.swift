import Foundation
import Testing

@testable import Interdict

struct ClaudeSchemaTests {
    func senseSchema(for tasks: Set<LookupTask>) throws -> [String: Any] {
        let schema = try #require(try JSONSerialization.jsonObject(with: ClaudeSchema.schema(for: tasks).data()) as? [String: Any])
        let properties = try #require(schema["properties"] as? [String: Any])
        let senses = try #require(properties["senses"] as? [String: Any])
        return try #require(senses["items"] as? [String: Any])
    }

    static let taskCases: [(Set<LookupTask>, [String])] = [
        ([.translate, .define], ["sense", "translation", "explanation"]), ([.translate], ["sense", "translation"]),
        ([.define], ["sense", "explanation"])
    ]

    @Test(arguments: Self.taskCases)
    func senseCarriesOnlyTheRequestedFields(tasks: Set<LookupTask>, required: [String]) throws {
        let sense = try self.senseSchema(for: tasks)
        #expect(sense["required"] as? [String] == required)
        #expect(Set((sense["properties"] as? [String: Any])?.keys.map { $0 } ?? []) == Set(required))
        #expect(sense["additionalProperties"] as? Bool == false)
    }

    @Test func answerDeclaresResultUncertaintyAndSenses() throws {
        let schema = try #require(try JSONSerialization.jsonObject(with: ClaudeSchema.schema(for: [.translate]).data()) as? [String: Any])
        #expect(schema["required"] as? [String] == ["result", "uncertain", "senses"])
        #expect(schema["additionalProperties"] as? Bool == false)
        let result = try #require((schema["properties"] as? [String: Any])?["result"] as? [String: Any])
        #expect(result["enum"] as? [String] == ["found", "no_match"])
    }
}
