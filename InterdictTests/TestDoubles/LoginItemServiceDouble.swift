import ServiceManagement

@testable import Interdict

/// A login item service whose status and failures the test controls.
@MainActor
final class LoginItemServiceDouble: LoginItemControlling {
    var status: SMAppService.Status
    var registerError: (any Error)?
    var unregisterError: (any Error)?
    var statusAfterRegister: SMAppService.Status = .enabled
    private(set) var registerCount = 0
    private(set) var unregisterCount = 0

    init(status: SMAppService.Status = .notRegistered) {
        self.status = status
    }

    func register() throws {
        self.registerCount += 1
        if let registerError = self.registerError {
            throw registerError
        }
        self.status = self.statusAfterRegister
    }

    func unregister() throws {
        self.unregisterCount += 1
        if let unregisterError = self.unregisterError {
            throw unregisterError
        }
        self.status = .notRegistered
    }
}
