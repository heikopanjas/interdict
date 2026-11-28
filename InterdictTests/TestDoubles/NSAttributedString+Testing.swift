import AppKit

@testable import Interdict

extension NSAttributedString {
    /// The actions linked anywhere in the text, in order.
    var linkedActions: [ResultsAction] {
        var actions: [ResultsAction] = []
        self.enumerateAttribute(.link, in: NSRange(location: 0, length: self.length)) { value, _, _ in
            if let value = value, let action = ResultsAction(link: value) {
                actions.append(action)
            }
        }
        return actions
    }

    /// The attributes at the first occurrence of the text.
    func attributes(of text: String) -> [NSAttributedString.Key: Any]? {
        let range = (self.string as NSString).range(of: text)
        guard range.location != NSNotFound else {
            return nil
        }
        return self.attributes(at: range.location, effectiveRange: nil)
    }
}
