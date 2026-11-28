/// Opens the Login Items pane of System Settings. `SMAppService` is the live opener.
@MainActor
internal protocol LoginItemSettingsOpening {
    static func openSystemSettingsLoginItems()
}
