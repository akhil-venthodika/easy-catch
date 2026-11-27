//
//  LaunchAtLogin.swift
//  EasyCatch
//
//  Settings → General → Launch at login (BRIEF, ARCHITECTURE §1). The rules live in `LaunchAtLogin`; the system's
//  login item sits behind `LoginItemService`, so they can be unit-tested without touching the Mac's real login items.
//
//  `SMAppService.mainApp` (macOS 13+) registers the app itself to open at login. Apple's header says apps that use it
//  must be code signed, and that an app that isn't properly signed gets `kSMErrorInvalidSignature`. Easy Catch's
//  local builds are signed ad hoc (`codesign`: Signature=adhoc, no team): whether that counts is **unverified**
//  until the switch is tried on such a build. Whatever macOS answers is shown, never swallowed.
//

import Foundation
import Observation
import ServiceManagement

enum LoginItemStatus: Equatable {
    case notRegistered
    case enabled
    /// Registered, but the user has to allow it in System Settings (or switched it off there).
    case requiresApproval
    case notFound
}

@MainActor
protocol LoginItemService {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

/// The real thing: this app as a login item.
struct SystemLoginItem: LoginItemService {
    private var service: SMAppService { .mainApp }

    var status: LoginItemStatus {
        switch service.status {
        case .notRegistered: .notRegistered
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        @unknown default: .notFound
        }
    }

    func register() throws { try service.register() }
    func unregister() throws { try service.unregister() }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}

@MainActor @Observable
final class LaunchAtLogin {
    private(set) var status: LoginItemStatus
    /// What went wrong the last time the switch was used. `nil` when it worked.
    private(set) var problem: String?

    @ObservationIgnored private let service: any LoginItemService

    init(service: any LoginItemService = SystemLoginItem()) {
        self.service = service
        status = service.status
    }

    /// What the switch shows: on once registered, also while macOS waits for the user's approval.
    var isOn: Bool { status == .enabled || status == .requiresApproval }

    var needsApproval: Bool { status == .requiresApproval }

    /// Reads the status again: the user can change it in System Settings while the app is running.
    func refresh() { status = service.status }

    /// Turns launch at login on or off. Reads the status first, so it never registers twice or unregisters
    /// something that isn't registered (the system answers both with an error).
    func set(_ on: Bool) {
        problem = nil
        refresh()
        guard on != isOn else { return }
        do {
            if on { try service.register() } else { try service.unregister() }
        } catch {
            problem = Self.message(for: error, turningOn: on)
        }
        refresh()
    }

    func openSystemSettings() { service.openSystemSettings() }

    static func message(for error: Error, turningOn: Bool) -> String {
        let reason = error.localizedDescription
        return turningOn
            ? String(localized: "Couldn't turn on launch at login. \(reason)")
            : String(localized: "Couldn't turn off launch at login. \(reason)")
    }
}
