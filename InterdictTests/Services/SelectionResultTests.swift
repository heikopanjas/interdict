import Testing

@testable import Interdict

struct SelectionResultTests {
    @Test(arguments: [
        (SelectionResult.text("secret text"), "text"), (.permissionDenied, "permissionDenied"), (.noSelection, "noSelection"),
        (.unreadable, "unreadable"),
        (.copyFailed, "copyFailed")
    ])
    func diagnosticNameNeverContainsTheText(result: SelectionResult, name: String) {
        #expect(result.diagnosticName == name)
    }
}
