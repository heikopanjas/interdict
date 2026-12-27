import Foundation

extension NSAttributedString {
    /// How many UTF-16 units at the start of both texts have the same characters and the same attributes. Never ends inside a character.
    internal func lengthOfCommonStart(with other: NSAttributedString) -> Int {
        let ownString = self.string as NSString
        let limit = ownString.commonPrefix(with: other.string, options: .literal).utf16.count
        var length = 0
        while length < limit {
            var ownRange = NSRange()
            var otherRange = NSRange()
            let ownAttributes = self.attributes(at: length, effectiveRange: &ownRange) as NSDictionary
            let otherAttributes = other.attributes(at: length, effectiveRange: &otherRange) as NSDictionary
            if ownAttributes.isEqual(to: otherAttributes) == false {
                break
            }
            length = min(ownRange.upperBound, otherRange.upperBound, limit)
        }
        if length < ownString.length {
            return ownString.rangeOfComposedCharacterSequence(at: length).location
        }
        return length
    }
}
