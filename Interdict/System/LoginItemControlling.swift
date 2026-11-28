import ServiceManagement

/// Registers the app as a login item. `SMAppService.mainApp` is the live service.
@MainActor
internal protocol LoginItemControlling: AnyObject {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}
