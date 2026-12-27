import Foundation
import Testing

@testable import Interdict

struct ServerSentEventTests {
    @Test(arguments: [("data: {}", " {}"), ("data:{}", "{}"), ("data:", "")])
    func dataLinesCarryTheEvent(line: String, json: String) {
        #expect(ServerSentEvent.json(in: Data(line.utf8)) == Data(json.utf8))
    }

    @Test(arguments: ["", "event: ping", ": comment", "id: 7", "dat"])
    func otherLinesCarryNothing(line: String) {
        #expect(ServerSentEvent.json(in: Data(line.utf8)) == nil)
    }
}
