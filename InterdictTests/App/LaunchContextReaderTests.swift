import CoreServices
import Foundation
import Testing

@testable import Interdict

@MainActor
struct LaunchContextReaderTests {
    @Test func missingEventMeansExplicitLaunch() {
        #expect(LaunchContextReader.launchContext(of: nil) == .explicit)
    }

    @Test func openEventWithoutPropertyMeansExplicitLaunch() {
        #expect(LaunchContextReader.launchContext(of: Self.event(id: kAEOpenApplication, launchProperty: nil)) == .explicit)
    }

    @Test func openEventMarkedAsLoginItemMeansLoginItemLaunch() {
        let event = Self.event(id: kAEOpenApplication, launchProperty: keyAELaunchedAsLogInItem)
        #expect(LaunchContextReader.launchContext(of: event) == .loginItem)
    }

    @Test func openEventWithOtherPropertyMeansExplicitLaunch() {
        let event = Self.event(id: kAEOpenApplication, launchProperty: keyAELaunchedAsServiceItem)
        #expect(LaunchContextReader.launchContext(of: event) == .explicit)
    }

    @Test func reopenEventMeansExplicitLaunch() {
        let event = Self.event(id: kAEReopenApplication, launchProperty: keyAELaunchedAsLogInItem)
        #expect(LaunchContextReader.launchContext(of: event) == .explicit)
    }

    @Test func readerUsesTheCurrentEvent() {
        let provider = AppleEventProviderStub(event: Self.event(id: kAEOpenApplication, launchProperty: keyAELaunchedAsLogInItem))
        #expect(LaunchContextReader(events: provider).read() == .loginItem)
    }

    private static func event(id: AEEventID, launchProperty: OSType?) -> NSAppleEventDescriptor {
        let event = NSAppleEventDescriptor(
            eventClass: AEEventClass(kCoreEventClass), eventID: id, targetDescriptor: nil, returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID))
        if let launchProperty = launchProperty {
            event.setParam(NSAppleEventDescriptor(enumCode: launchProperty), forKeyword: keyAEPropData)
        }
        return event
    }
}
