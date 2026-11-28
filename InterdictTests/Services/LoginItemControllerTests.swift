import Foundation
import ServiceManagement
import Testing

@testable import Interdict

@MainActor
struct LoginItemControllerTests {
    let service = LoginItemServiceDouble()

    var controller: LoginItemController {
        return LoginItemController(service: self.service, settingsOpener: LoginItemSettingsOpenerSpy.self)
    }

    @Test(arguments: [
        (SMAppService.Status.enabled, LoginItemStatus.enabled), (.notRegistered, .disabled), (.requiresApproval, .requiresApproval),
        (.notFound, .notFound)
    ])
    func statusComesFromMacOS(status: SMAppService.Status, expected: LoginItemStatus) {
        self.service.status = status
        #expect(self.controller.status == expected)
    }

    @Test func unknownStatusReadsAsDisabled() throws {
        let unknown = try #require(SMAppService.Status(rawValue: 99))
        #expect(LoginItemController.status(for: unknown) == .disabled)
    }

    @Test func enablingRegistersAndDisablingUnregisters() {
        let controller = self.controller
        controller.setEnabled(true)
        #expect(controller.status == .enabled)
        controller.setEnabled(false)
        #expect(controller.status == .disabled)
        #expect(self.service.registerCount == 1)
        #expect(self.service.unregisterCount == 1)
        #expect(controller.lastError == nil)
    }

    @Test func failureIsKeptUntilTheNextSuccess() {
        let controller = self.controller
        self.service.registerError = NSError(domain: "Test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Operation not permitted"])
        controller.setEnabled(true)
        #expect(controller.lastError == "Operation not permitted")
        #expect(controller.status == .disabled)
        self.service.unregisterError = nil
        controller.setEnabled(false)
        #expect(controller.lastError == nil)
    }

    @Test func approvalOpensTheLoginItemsSettings() {
        let before = LoginItemSettingsOpenerSpy.openCount
        self.controller.openLoginItemsSettings()
        #expect(LoginItemSettingsOpenerSpy.openCount == before + 1)
    }
}
