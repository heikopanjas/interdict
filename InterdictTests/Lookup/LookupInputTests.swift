import Testing

@testable import Interdict

struct LookupInputTests {
    @Test func trimsSurroundingWhitespaceAndKeepsTheRest() throws {
        let input = try #require(LookupInput(text: "  \n Bond  Yield, Inc.\t", context: "  The bond yields 4%.  "))
        #expect(input.text == "Bond  Yield, Inc.")
        #expect(input.context == "The bond yields 4%.")
    }

    @Test(arguments: ["", "   ", "\n\t "])
    func emptyTextIsRejected(text: String) {
        #expect(LookupInput(text: text) == nil)
    }

    @Test(arguments: [nil, "", "  \n"] as [String?])
    func emptyContextMeansNoContext(context: String?) throws {
        let input = try #require(LookupInput(text: "yield", context: context))
        #expect(input.context == nil)
    }
}
