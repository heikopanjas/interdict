import Testing

@testable import Interdict

struct DurationMillisecondsTests {
    static let cases: [(Duration, Int64)] = [
        (.zero, 0), (.microseconds(1_999), 1), (.milliseconds(250), 250), (.seconds(3) + .milliseconds(7), 3_007)
    ]

    @Test(arguments: Self.cases)
    func durationsReadAsWholeMilliseconds(duration: Duration, milliseconds: Int64) {
        #expect(duration.milliseconds == milliseconds)
    }
}
