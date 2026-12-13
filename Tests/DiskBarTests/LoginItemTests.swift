import ServiceManagement
import Testing
@testable import DiskBar

private final class TestLoginItem: LoginItemService {
    enum Failure: Error { case denied }

    var status: SMAppService.Status = .notRegistered
    var registrationStatus: SMAppService.Status = .enabled
    var failChanges = false
    var changes = 0

    func register() throws {
        changes += 1
        if failChanges { throw Failure.denied }
        status = registrationStatus
    }

    func unregister() throws {
        changes += 1
        if failChanges { throw Failure.denied }
        status = .notRegistered
    }
}

@Test func togglesLoginItemAndReflectsSystemSettings() {
    let item = TestLoginItem()
    #expect(!item.opensAtLogin)
    #expect(item.changes == 0)
    #expect(item.toggleOpenAtLogin() == .updated)
    #expect(item.opensAtLogin)
    #expect(item.toggleOpenAtLogin() == .updated)
    #expect(!item.opensAtLogin)

    item.status = .enabled
    #expect(item.opensAtLogin)
    item.status = .requiresApproval
    #expect(!item.opensAtLogin)
    #expect(item.changes == 2)
}

@Test func requestsApprovalWithoutRegisteringAgain() {
    let item = TestLoginItem()
    item.registrationStatus = .requiresApproval
    #expect(item.toggleOpenAtLogin() == .requiresApproval)
    #expect(!item.opensAtLogin)
    #expect(item.toggleOpenAtLogin() == .requiresApproval)
    #expect(item.changes == 1)
}

@Test func failedChangesKeepTheSystemState() {
    let item = TestLoginItem()
    item.failChanges = true
    #expect(item.toggleOpenAtLogin() == .failed)
    #expect(!item.opensAtLogin)
    item.status = .enabled
    #expect(item.toggleOpenAtLogin() == .failed)
    #expect(item.opensAtLogin)
    item.status = .notFound
    #expect(item.toggleOpenAtLogin() == .failed)
    #expect(!item.opensAtLogin)
    #expect(item.changes == 2)
}
