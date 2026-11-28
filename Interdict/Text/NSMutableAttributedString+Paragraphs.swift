import AppKit

extension NSMutableAttributedString {
    /// Appends the runs as one paragraph. The closing line break takes the attributes of the last run.
    internal func appendParagraph(_ runs: [TextRun]) -> Void {
        var lastAttributes: [NSAttributedString.Key: Any] = [:]
        for run in runs {
            self.append(NSAttributedString(string: run.text, attributes: run.attributes))
            lastAttributes = run.attributes
        }
        self.append(NSAttributedString(string: "\n", attributes: lastAttributes))
    }
}
