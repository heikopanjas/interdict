import AppKit
import Testing

@testable import Interdict

@MainActor
struct ReopenSourceReaderTests {
    nonisolated static let dockProcess: pid_t = 605
    nonisolated static let finderProcess: pid_t = 4_620
    static let applications = RunningApplicationLocatorStub(bundleIdentifiers: [
        Self.dockProcess: ReopenSourceReader.dockBundleIdentifier, Self.finderProcess: "com.apple.finder"
    ])

    func read(sender: pid_t?) -> ReopenSource {
        return ReopenSourceReader(events: AppleEventSenderStub(sender: sender), applications: Self.applications).read()
    }

    @Test func eventFromTheDockIsADockClick() {
        #expect(self.read(sender: Self.dockProcess) == .dock)
    }

    @Test(arguments: [Self.finderProcess, 4_547])
    func eventFromAnotherProcessIsNoDockClick(sender: pid_t) {
        #expect(self.read(sender: sender) == .other)
    }

    @Test func eventWithoutASenderIsNoDockClick() {
        #expect(self.read(sender: nil) == .other)
    }

    @Test func liveProviderHasNoSenderOutsideAnEvent() {
        #expect(NSAppleEventManager.shared().currentAppleEventSender == nil)
    }

    @Test func liveLocatorFindsThisProcess() {
        let identifier = SystemRunningApplicationLocator().bundleIdentifier(ofProcess: ProcessInfo.processInfo.processIdentifier)
        #expect(identifier == Bundle.main.bundleIdentifier)
    }
}
