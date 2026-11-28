import Testing

@testable import Interdict

struct TextKindTests {
    @Test(arguments: [
        ("yield", TextKind.term), ("the ball is in your court", .term), ("The bond yields 4%.", .term),
        ("one two three four five six seven eight", .term),
        ("one two three four five six seven eight nine", .passage), ("Erster Satz.\nZweiter Satz.", .passage)
    ])
    func textIsClassified(text: String, kind: TextKind) {
        #expect(TextKind(classifying: text) == kind)
    }
}
