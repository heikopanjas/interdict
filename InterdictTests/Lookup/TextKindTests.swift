import Testing

@testable import Interdict

struct TextKindTests {
    @Test(arguments: [
        ("yield", TextKind.term), ("the ball is in your court", .term), ("The bond yields 4%.", .term),
        ("one two three four five six seven eight", .term),
        ("one two three four five six seven eight nine", .passage), ("Erster Satz.\nZweiter Satz.", .passage),
        ("塞翁失马", .term), ("勉強", .term), ("我们明天早上一起去公园散步然后在湖边的咖啡馆喝咖啡聊天", .passage),
        ("昨日の夜、友達と一緒に駅の近くの新しいレストランで美味しい晩ご飯を食べました。", .passage)
    ])
    func textIsClassified(text: String, kind: TextKind) {
        #expect(TextKind(classifying: text) == kind)
    }
}
