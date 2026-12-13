import ServiceManagement

protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginItemService {}

enum LoginItemChange {
    case updated, requiresApproval, failed
}

extension LoginItemService {
    var opensAtLogin: Bool { status == .enabled }

    func toggleOpenAtLogin() -> LoginItemChange {
        do {
            switch status {
            case .enabled:
                try unregister()
            case .notRegistered:
                try register()
            case .requiresApproval:
                return .requiresApproval
            case .notFound:
                return .failed
            @unknown default:
                return .failed
            }
        } catch {
            return status == .requiresApproval ? .requiresApproval : .failed
        }
        return status == .requiresApproval ? .requiresApproval : .updated
    }
}
