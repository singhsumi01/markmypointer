import ServiceManagement

/// Launch at login via SMAppService (macOS 13+).
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ on: Bool) throws {
        if on {
            if !isEnabled { try SMAppService.mainApp.register() }
        } else if isEnabled {
            try SMAppService.mainApp.unregister()
        }
    }
}
