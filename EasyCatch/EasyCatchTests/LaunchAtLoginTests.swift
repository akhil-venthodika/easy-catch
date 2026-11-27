//
//  LaunchAtLoginTests.swift
//  EasyCatchTests
//
//  The rules behind Settings → General → Launch at login. A fake stands in for the system's login item, so no test
//  touches the Mac's real login items. What macOS does with an ad-hoc signed build is checked by hand (TESTING §2.7).
//

import Foundation
import Testing

@testable import EasyCatch

@MainActor
final class FakeLoginItem: LoginItemService {
    var status: LoginItemStatus = .notRegistered
    /// What `register()` leaves behind when it works: `.enabled`, or `.requiresApproval` on a first run.
    var statusAfterRegister: LoginItemStatus = .enabled
    var registerError: (any Error)?
    var unregisterError: (any Error)?
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0
    private(set) var openedSettings = 0

    func register() throws {
        registerCalls += 1
        if let registerError { throw registerError }
        status = statusAfterRegister
    }

    func unregister() throws {
        unregisterCalls += 1
        if let unregisterError { throw unregisterError }
        status = .notRegistered
    }

    func openSystemSettings() { openedSettings += 1 }
}

private struct SystemSaidNo: LocalizedError {
    var errorDescription: String? { "The app isn't signed." }
}

@MainActor
struct LaunchAtLoginTests {
    let fake = FakeLoginItem()
    private var login: LaunchAtLogin { LaunchAtLogin(service: fake) }

    @Test func startsOffWhenNothingIsRegistered() {
        #expect(!login.isOn)
        #expect(login.problem == nil)
    }

    @Test func startsOnWhenAlreadyRegistered() {
        fake.status = .enabled
        #expect(login.isOn)
    }

    @Test func turningOnRegistersAndShowsOn() {
        let login = login
        login.set(true)
        #expect(fake.registerCalls == 1)
        #expect(login.isOn)
        #expect(login.problem == nil)
    }

    @Test func turningOffUnregisters() {
        fake.status = .enabled
        let login = login
        login.set(false)
        #expect(fake.unregisterCalls == 1)
        #expect(!login.isOn)
    }

    @Test func turningOnWhenAlreadyOnDoesNotRegisterTwice() {
        fake.status = .enabled
        login.set(true)
        #expect(fake.registerCalls == 0)
    }

    @Test func turningOffWhenNotRegisteredDoesNotUnregister() {
        login.set(false)
        #expect(fake.unregisterCalls == 0)
    }

    @Test func aChangeMadeInSystemSettingsIsPickedUpOnRefresh() {
        let login = login
        #expect(!login.isOn)
        fake.status = .enabled  // The user switched it on in System Settings.
        login.refresh()
        #expect(login.isOn)
    }

    @Test func setReadsTheStatusFirst() {
        // The switch still shows "off", but the user already turned it on in System Settings.
        let login = login
        fake.status = .enabled
        login.set(true)
        #expect(fake.registerCalls == 0)
        #expect(login.isOn)
    }

    // MARK: Needs approval

    @Test func waitingForApprovalShowsOnAndAsksForApproval() {
        fake.statusAfterRegister = .requiresApproval
        let login = login
        login.set(true)
        #expect(login.isOn)
        #expect(login.needsApproval)
    }

    @Test func turningOffWhileWaitingForApprovalUnregisters() {
        fake.status = .requiresApproval
        let login = login
        login.set(false)
        #expect(fake.unregisterCalls == 1)
        #expect(!login.isOn)
        #expect(!login.needsApproval)
    }

    @Test func openingSystemSettingsIsPassedOn() {
        login.openSystemSettings()
        #expect(fake.openedSettings == 1)
    }

    // MARK: When the system says no

    @Test func aFailedRegisterStaysOffAndSaysWhy() {
        fake.registerError = SystemSaidNo()
        let login = login
        login.set(true)
        #expect(!login.isOn)
        #expect(login.problem == "Couldn't turn on launch at login. The app isn't signed.")
    }

    @Test func aFailedUnregisterStaysOnAndSaysWhy() {
        fake.status = .enabled
        fake.unregisterError = SystemSaidNo()
        let login = login
        login.set(false)
        #expect(login.isOn)
        #expect(login.problem == "Couldn't turn off launch at login. The app isn't signed.")
    }

    @Test func theMessageGoesAwayOnTheNextSuccess() {
        fake.registerError = SystemSaidNo()
        let login = login
        login.set(true)
        #expect(login.problem != nil)
        fake.registerError = nil
        login.set(true)
        #expect(login.problem == nil)
        #expect(login.isOn)
    }

    @Test func aServiceThatCantBeFoundShowsOff() {
        fake.status = .notFound
        #expect(!login.isOn)
        #expect(!login.needsApproval)
    }
}
