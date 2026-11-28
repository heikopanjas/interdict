import CoreServices
import Foundation
import Testing

@testable import Interdict

struct DictionaryServicesAPITests {
    @Test func definitionPassesTheWholeTermAsUTF16Range() {
        let recorder = RangeRecorder()
        let api = DictionaryServicesAPI { _, text, range in
            recorder.record(text: text as String, range: range)
            return Unmanaged.passRetained("entry" as CFString)
        }
        let term = "Grüße 👋"
        #expect(api.definition(of: term) == "entry")
        #expect(recorder.text == term)
        #expect(recorder.range?.location == 0)
        #expect(recorder.range?.length == (term as NSString).length)
    }

    @Test func definitionIsNilWithoutEntry() {
        let api = DictionaryServicesAPI { _, _, _ in
            return nil
        }
        #expect(api.definition(of: "xyzzy") == nil)
    }

    @Test func liveDictionaryAnswersWithoutSideEffects() {
        // Dictionary Services only reads local dictionaries, so the live call is safe to run.
        _ = DictionaryServicesAPI.live.definition(of: "house")
    }
}

/// Collects the arguments of a fake Dictionary Services call.
private final class RangeRecorder: @unchecked Sendable {
    private(set) var text: String?
    private(set) var range: CFRange?

    func record(text: String, range: CFRange) {
        self.text = text
        self.range = range
    }
}
