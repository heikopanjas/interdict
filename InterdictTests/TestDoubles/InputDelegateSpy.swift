@testable import Interdict

/// Records submit and cancel actions of input views.
@MainActor
final class InputDelegateSpy: InputTextViewDelegate {
    private(set) var submittedViews: [InputTextView] = []
    private(set) var cancelledViews: [InputTextView] = []

    func inputTextViewDidSubmit(_ view: InputTextView) {
        self.submittedViews.append(view)
    }

    func inputTextViewDidCancel(_ view: InputTextView) {
        self.cancelledViews.append(view)
    }
}
