import Foundation

@testable import Interdict

/// Records opened URLs instead of opening them.
@MainActor
final class URLOpenerSpy: URLOpening {
    private(set) var openedURLs: [URL] = []
    var result = true

    func open(_ url: URL) -> Bool {
        self.openedURLs.append(url)
        return self.result
    }
}
