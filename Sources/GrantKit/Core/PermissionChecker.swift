import ApplicationServices
import AVFoundation
import Contacts
import CoreBluetooth
import CoreGraphics
import CoreServices
import Darwin
import EventKit
import Foundation
import ServiceManagement
import UserNotifications

/// Public-API-only permission checker and prompt trigger.
/// Deliberately avoids any private TCC APIs so GrantKit stays App Store safe and maintainable.
public enum PermissionChecker {
    private static let restrictedMessage = "Restricted by system policy"

    private static var supportsUserNotificationCenter: Bool {
        // Non-.app processes (such as `xctest` or CLI tools with embedded Info.plist) can have a
        // non-nil `bundleIdentifier` yet lack an `LSBundleProxy`, causing `UNUserNotificationCenter.current()`
        // to raise an uncatchable `NSInternalInconsistencyException`.
        guard Bundle.main.bundleIdentifier != nil else { return false }
        guard Bundle.main.bundleURL.pathExtension == "app" else { return false }
        return (Bundle.main.object(forInfoDictionaryKey: "CFBundlePackageType") as? String) == "APPL"
    }

    public static func status(
        for permission: PermissionKind,
        protectionScope: GrantProtectionScope = .overrideSystemProtection,
        targetBundleIdentifiers: [String] = [],
        registry: PermissionRegistry = .shared
    ) async -> PermissionAuthorizationStatus {
        if let probe = registry.statusProbe(for: permission) {
            return await probe(permission)
        }

        switch permission {
        case .accessibility:
            return accessibilityStatus(
                protectionScope: protectionScope,
                targetBundleIdentifiers: targetBundleIdentifiers,
                prompt: false
            )

        case .fullDiskAccess:
            return hasFullDiskAccess() ? .granted : .notDetermined

        case .inputMonitoring:
            return CGPreflightListenEventAccess() ? .granted : .notDetermined

        case .screenRecording:
            return CGPreflightScreenCaptureAccess() ? .granted : .notDetermined

        case .loginItem:
            return mapSMStatus(SMAppService.mainApp.status)

        case .backgroundService, .finderExtension, .appManagement, .developerTools, .custom:
            return .unavailable("No public status probe")

        case .automation(let targetBundleID, _):
            // `AEDeterminePermissionToAutomateTarget` must NOT run on the main thread;
            // calling it on `@MainActor` can fail/block instead of presenting the prompt.
            return await Task.detached(priority: .userInitiated) {
                automationStatus(bundleIdentifier: targetBundleID, prompt: false)
            }.value

        case .notifications:
            guard supportsUserNotificationCenter else {
                return .unavailable("Notifications require a bundled .app process")
            }
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: return .granted
            case .denied: return .denied
            case .notDetermined: return .notDetermined
            @unknown default: return .unavailable("Unknown notification status")
            }

        case .camera:
            return mapAVStatus(AVCaptureDevice.authorizationStatus(for: .video))

        case .microphone:
            return mapAVStatus(AVCaptureDevice.authorizationStatus(for: .audio))

        case .bluetooth:
            return mapCBStatus(CBManager.authorization)

        case .calendars:
            return mapEKStatus(EKEventStore.authorizationStatus(for: .event))

        case .reminders:
            return mapEKStatus(EKEventStore.authorizationStatus(for: .reminder))

        case .contacts:
            switch CNContactStore.authorizationStatus(for: .contacts) {
            case .authorized: return .granted
            case .denied: return .denied
            case .restricted: return .unavailable(Self.restrictedMessage)
            case .notDetermined: return .notDetermined
            @unknown default: return .unavailable("Unknown Contacts status")
            }
        }
    }

    /// Triggers the official macOS prompt or registration probe so the app appears
    /// in System Settings (including macOS 27.3's "Recently Requested" menu).
    @MainActor
    public static func requestAccess(
        for permission: PermissionKind,
        protectionScope: GrantProtectionScope = .overrideSystemProtection,
        targetBundleIdentifiers: [String] = [],
        registry: PermissionRegistry = .shared
    ) async -> PermissionAuthorizationStatus {
        let nativeResult: PermissionAuthorizationStatus

        switch permission {
        case .accessibility:
            nativeResult = accessibilityStatus(
                protectionScope: protectionScope,
                targetBundleIdentifiers: targetBundleIdentifiers,
                prompt: true
            )

        case .inputMonitoring:
            nativeResult = CGRequestListenEventAccess() ? .granted : .notDetermined

        case .screenRecording:
            nativeResult = CGRequestScreenCaptureAccess() ? .granted : .notDetermined

        case .loginItem:
            let current = SMAppService.mainApp.status
            if current == .enabled || current == .requiresApproval {
                nativeResult = mapSMStatus(current)
            } else {
                do {
                    try SMAppService.mainApp.register()
                    nativeResult = mapSMStatus(SMAppService.mainApp.status)
                } catch let nsError as NSError {
                    if nsError.code == kSMErrorAlreadyRegistered {
                        nativeResult = mapSMStatus(SMAppService.mainApp.status)
                    } else if nsError.code == kSMErrorLaunchDeniedByUser {
                        nativeResult = .denied
                    } else {
                        nativeResult = .unavailable(nsError.localizedDescription)
                    }
                }
            }

        case .automation(let targetBundleID, _):
            nativeResult = await Task.detached(priority: .userInitiated) {
                automationStatus(bundleIdentifier: targetBundleID, prompt: true)
            }.value

        case .notifications:
            guard supportsUserNotificationCenter else {
                nativeResult = .unavailable("Notifications require a bundled .app process")
                break
            }
            do {
                let granted = try await UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound, .badge])
                nativeResult = granted ? .granted : .denied
            } catch {
                nativeResult = .unavailable(error.localizedDescription)
            }

        case .camera:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            nativeResult = granted ? .granted : .denied

        case .microphone:
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            nativeResult = granted ? .granted : .denied

        case .bluetooth:
            let current = CBManager.authorization
            if current != .notDetermined {
                nativeResult = mapCBStatus(current)
            } else {
                nativeResult = await BluetoothPermissionRequester.requestAuthorization()
            }

        case .calendars:
            if #available(macOS 14.0, *) {
                let store = EKEventStore()
                do {
                    nativeResult = try await store.requestFullAccessToEvents() ? .granted : .denied
                } catch {
                    let current = mapEKStatus(EKEventStore.authorizationStatus(for: .event))
                    if current == .denied {
                        nativeResult = .denied
                    } else if case .unavailable = current {
                        nativeResult = current
                    } else {
                        nativeResult = .unavailable(error.localizedDescription)
                    }
                }
            } else {
                let store = EKEventStore()
                do {
                    let granted = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
                        store.requestAccess(to: .event) { allowed, error in
                            if let error {
                                continuation.resume(throwing: error)
                            } else {
                                continuation.resume(returning: allowed)
                            }
                        }
                    }
                    nativeResult = granted ? .granted : .denied
                } catch {
                    let current = mapEKStatus(EKEventStore.authorizationStatus(for: .event))
                    if current == .denied {
                        nativeResult = .denied
                    } else if case .unavailable = current {
                        nativeResult = current
                    } else {
                        nativeResult = .unavailable(error.localizedDescription)
                    }
                }
            }

        case .reminders:
            if #available(macOS 14.0, *) {
                let store = EKEventStore()
                do {
                    nativeResult = try await store.requestFullAccessToReminders() ? .granted : .denied
                } catch {
                    let current = mapEKStatus(EKEventStore.authorizationStatus(for: .reminder))
                    if current == .denied {
                        nativeResult = .denied
                    } else if case .unavailable = current {
                        nativeResult = current
                    } else {
                        nativeResult = .unavailable(error.localizedDescription)
                    }
                }
            } else {
                let store = EKEventStore()
                do {
                    let granted = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
                        store.requestAccess(to: .reminder) { allowed, error in
                            if let error {
                                continuation.resume(throwing: error)
                            } else {
                                continuation.resume(returning: allowed)
                            }
                        }
                    }
                    nativeResult = granted ? .granted : .denied
                } catch {
                    let current = mapEKStatus(EKEventStore.authorizationStatus(for: .reminder))
                    if current == .denied {
                        nativeResult = .denied
                    } else if case .unavailable = current {
                        nativeResult = current
                    } else {
                        nativeResult = .unavailable(error.localizedDescription)
                    }
                }
            }

        case .contacts:
            let store = CNContactStore()
            do {
                nativeResult = try await store.requestAccess(for: .contacts) ? .granted : .denied
            } catch {
                let status = CNContactStore.authorizationStatus(for: .contacts)
                if status == .restricted {
                    nativeResult = .unavailable(Self.restrictedMessage)
                } else if status == .denied || (error as? CNError)?.code == .authorizationDenied {
                    nativeResult = .denied
                } else {
                    nativeResult = .unavailable(error.localizedDescription)
                }
            }

        case .fullDiskAccess, .backgroundService, .finderExtension, .appManagement, .developerTools, .custom:
            return await status(
                for: permission,
                protectionScope: protectionScope,
                targetBundleIdentifiers: targetBundleIdentifiers,
                registry: registry
            )
        }

        // Keep post-request verification consistent when a host supplies a custom status probe,
        // while preserving `.denied` so native prompt flows can still route to denied fallback.
        if let probe = registry.statusProbe(for: permission), nativeResult != .denied {
            return await probe(permission)
        }
        return nativeResult
    }

    private static func accessibilityStatus(
        protectionScope: GrantProtectionScope,
        targetBundleIdentifiers: [String],
        prompt: Bool
    ) -> PermissionAuthorizationStatus {
        // Per-app Accessibility scoping was introduced in macOS 27.3; earlier systems only expose
        // global Accessibility trust. Load the 27.3+ constants dynamically so source builds still
        // compile cleanly against older macOS SDKs (e.g. macOS 13–26.5).
        if #available(macOS 27.3, *),
           let targetKey = loadAXConstant("kAXTrustedCheckOptionTargetBundleIdentifier") as String?,
           let allAppsTarget = loadAXConstant("kAXTrustedCheckTargetAllApplications") as String? {
            var options: [String: Any] = ["AXTrustedCheckOptionPrompt": prompt]

            switch protectionScope {
            case .overrideSystemProtection:
                // On macOS 27.3+, AXIsProcessTrusted() returns true even if only a single app is allowed.
                options[targetKey] = allAppsTarget
            case .selectSpecificApps:
                let filtered = targetBundleIdentifiers
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                guard !filtered.isEmpty else {
                    return .unavailable("No target bundle identifiers specified")
                }
                options[targetKey] = filtered
            }
            return AXIsProcessTrustedWithOptions(options as CFDictionary) ? .granted : .notDetermined
        }

        if prompt {
            // Use the documented key string directly to avoid Swift 6's shared-var diagnostic
            // on the C global `kAXTrustedCheckOptionPrompt`.
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            return AXIsProcessTrustedWithOptions(options) ? .granted : .notDetermined
        }
        return AXIsProcessTrusted() ? .granted : .notDetermined
    }

    private static func loadAXConstant(_ symbolName: String) -> CFString? {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), symbolName) else {
            return nil
        }
        return symbol.assumingMemoryBound(to: CFString.self).pointee
    }

    private static func hasFullDiskAccess() -> Bool {
        // Probe only system TCC.db because macOS 27.3 allows folder-scoped grants that could
        // make user directories such as Mail or Messages appear readable without true FDA.
        isReadable(path: "/Library/Application Support/com.apple.TCC/TCC.db")
    }

    private static func isReadable(path: String) -> Bool {
        let fd = open(path, O_RDONLY)
        if fd >= 0 {
            close(fd)
            return true
        }
        return false
    }

    private static func automationStatus(bundleIdentifier: String, prompt: Bool) -> PermissionAuthorizationStatus {
        var target = AEAddressDesc()
        let createStatus = bundleIdentifier.withCString { cString in
            AECreateDesc(DescType(typeApplicationBundleID), cString, bundleIdentifier.utf8.count, &target)
        }
        guard createStatus == noErr else {
            return .unavailable("AECreateDesc failed (\(createStatus))")
        }
        defer { AEDisposeDesc(&target) }

        let status = AEDeterminePermissionToAutomateTarget(
            &target,
            AEEventClass(typeWildCard),
            AEEventID(typeWildCard),
            prompt
        )
        switch status {
        case noErr:
            return .granted
        case OSStatus(errAEEventNotPermitted):
            return .denied
        case OSStatus(errAEEventWouldRequireUserConsent):
            return .notDetermined
        case OSStatus(procNotFound):
            return .unavailable("Target application is not running (OSStatus -600)")
        default:
            return .unavailable("OSStatus \(status)")
        }
    }

    private static func mapSMStatus(_ status: SMAppService.Status) -> PermissionAuthorizationStatus {
        switch status {
        case .enabled: .granted
        case .requiresApproval: .requiresApproval
        case .notRegistered, .notFound: .notDetermined
        @unknown default: .unavailable("Unknown SMAppService status")
        }
    }

    private static func mapAVStatus(_ status: AVAuthorizationStatus) -> PermissionAuthorizationStatus {
        switch status {
        case .authorized: .granted
        case .denied: .denied
        case .restricted: .unavailable(Self.restrictedMessage)
        case .notDetermined: .notDetermined
        @unknown default: .unavailable("Unknown AV status")
        }
    }

    private static func mapCBStatus(_ status: CBManagerAuthorization) -> PermissionAuthorizationStatus {
        switch status {
        case .allowedAlways: return .granted
        case .denied: return .denied
        case .restricted: return .unavailable(Self.restrictedMessage)
        case .notDetermined: return .notDetermined
        @unknown default: return .unavailable("Unknown Bluetooth status")
        }
    }

    private static func mapEKStatus(_ status: EKAuthorizationStatus) -> PermissionAuthorizationStatus {
        switch status {
        case .authorized, .fullAccess: return .granted
        case .writeOnly: return .requiresApproval
        case .denied: return .denied
        case .restricted: return .unavailable(Self.restrictedMessage)
        case .notDetermined: return .notDetermined
        @unknown default: return .unavailable("Unknown EventKit status")
        }
    }
}

/// Short-lived helper that instantiates `CBCentralManager` solely to trigger macOS's
/// native Bluetooth authorization prompt when `CBManager.authorization == .notDetermined`.
@MainActor
private final class BluetoothPermissionRequester: NSObject, CBCentralManagerDelegate {
    private var manager: CBCentralManager?
    private var continuation: CheckedContinuation<PermissionAuthorizationStatus, Never>?
    private var pollTask: Task<Void, Never>?

    static func requestAuthorization() async -> PermissionAuthorizationStatus {
        let requester = BluetoothPermissionRequester()
        return await requester.start()
    }

    private func start() async -> PermissionAuthorizationStatus {
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                self.continuation = continuation
                self.manager = CBCentralManager(
                    delegate: self,
                    queue: .main,
                    options: [CBCentralManagerOptionShowPowerAlertKey: false]
                )
                self.pollTask = Task { @MainActor [weak self] in
                    for _ in 0..<50 {
                        do {
                            try await Task.sleep(for: .milliseconds(500))
                        } catch {
                            return
                        }
                        guard !Task.isCancelled, let self, self.continuation != nil else { return }
                        let current = CBManager.authorization
                        if current != .notDetermined {
                            self.finish(with: current)
                            return
                        }
                    }
                    self?.finish(with: CBManager.authorization)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                self?.finish(with: CBManager.authorization)
            }
        }
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let auth = CBManager.authorization
        let state = central.state
        if auth != .notDetermined {
            Task { @MainActor [weak self] in
                self?.finish(with: auth)
            }
        } else if state == .unsupported {
            Task { @MainActor [weak self] in
                self?.finish(with: .unavailable("Bluetooth is unsupported on this Mac"))
            }
        }
    }

    private func finish(with auth: CBManagerAuthorization) {
        let status: PermissionAuthorizationStatus
        switch auth {
        case .allowedAlways: status = .granted
        case .denied: status = .denied
        case .restricted: status = .unavailable("Restricted by system policy")
        case .notDetermined: status = .notDetermined
        @unknown default: status = .unavailable("Unknown Bluetooth status")
        }
        finish(with: status)
    }

    private func finish(with status: PermissionAuthorizationStatus) {
        pollTask?.cancel()
        pollTask = nil
        manager?.delegate = nil
        manager = nil
        continuation?.resume(returning: status)
        continuation = nil
    }
}
