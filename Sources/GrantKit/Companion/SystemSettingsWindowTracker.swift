import AppKit
import CoreGraphics
import Foundation

/// Snapshot of visible System Settings windows, sheets, and standalone permission alerts
/// observed via public CoreGraphics APIs (no privacy permissions required).
public struct SettingsFlowSnapshot: Equatable, Sendable {
    public let mainWindowFrame: CGRect?
    public let sheetFrame: CGRect?
    public let permissionAlertFrame: CGRect?
    public let authDialogVisible: Bool

    public init(
        mainWindowFrame: CGRect?,
        sheetFrame: CGRect?,
        permissionAlertFrame: CGRect? = nil,
        authDialogVisible: Bool
    ) {
        self.mainWindowFrame = mainWindowFrame
        self.sheetFrame = sheetFrame
        self.permissionAlertFrame = permissionAlertFrame
        self.authDialogVisible = authDialogVisible
    }

    /// Maps the observed macOS 27.3 System & App Protection Override window stack to a step index:
    /// 0: main pane (`+` → Recently Requested), 1: scope sheet, 2: 5-row warning sheet, 3: Touch ID/password dialog.
    public var inferredProtectionOverrideStepIndex: Int? {
        guard mainWindowFrame != nil else { return nil }
        if authDialogVisible {
            return 3
        }
        if let sheetFrame {
            return sheetFrame.height >= 520 ? 2 : 1
        }
        return 0
    }

    /// Infers the active step index from observable System Settings window states (no privacy permissions required).
    /// Returns `nil` when the current archetype has no unambiguous window-level signal for the observed state.
    public func inferredStepIndex(for plan: GuidancePlan) -> Int? {
        guard mainWindowFrame != nil, !plan.steps.isEmpty else { return nil }
        let maxIndex = plan.steps.count - 1
        switch plan.archetype {
        case .protectionOverride273:
            return inferredProtectionOverrideStepIndex.map { min($0, maxIndex) }
        case .fullDiskAccess(let supportsDrag):
            if plan.osProfile == .macOS27_3Plus && !supportsDrag {
                if authDialogVisible {
                    return min(2, maxIndex)
                }
                if sheetFrame != nil {
                    return min(1, maxIndex)
                }
                return 0
            }
            if authDialogVisible && plan.steps.count >= 3 {
                return maxIndex
            }
            return nil
        case .legacyListAdd:
            if authDialogVisible && plan.steps.count >= 3 {
                return maxIndex
            }
            return nil
        default:
            return nil
        }
    }
}

/// Vertical anchor used when docking the companion panel beside a target window.
public enum VerticalDockAlignment: Sendable {
    /// Align top edges (best for tall windows like System Settings).
    case top
    /// Vertically center beside the target (best for short system permission alerts).
    case center
}

/// Locates System Settings windows and macOS system permission alerts using `CGWindowListCopyWindowInfo`.
public enum SystemSettingsWindowTracker {
    public static let settingsBundleIdentifiers: Set<String> = [
        "com.apple.systempreferences",
        "com.apple.SystemSettings"
    ]

    // Verified live on macOS 27.3: Screen Recording & Input Monitoring alerts are hosted by
    // `universalAccessAuthWarn` (`com.apple.accessibility.universalAccessAuthWarn`) on layer 0.
    private static let permissionAlertOwnerKeywords: [String] = [
        "universalaccessauthwarn",
        "usernotificationcenter",
        "coreservicesuiagent",
        "authorizationpromptservice",
        "com.apple.tcc",
        "tccd"
    ]

    private static let authDialogOwnerKeywords: [String] = [
        "securityagent",
        "coreautha",
        "localauthentication",
        "localauthenticationremoteservice"
    ]

    /// Returns on-screen window numbers currently belonging to permission alert owners,
    /// allowing new guidance sessions to ignore pre-existing unrelated alerts.
    public static func currentAlertWindowNumbers() -> Set<Int> {
        let alertPIDs = classifyRunningPIDs().alertPIDs
        guard let list = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return []
        }

        var numbers = Set<Int>()
        for info in list {
            let alpha = (info[kCGWindowAlpha as String] as? Double) ?? 1.0
            guard alpha > 0,
                  let windowNumber = info[kCGWindowNumber as String] as? Int,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let cgRect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  cgRect.width >= 200, cgRect.height >= 120, cgRect.height <= 600 else {
                continue
            }
            let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t
            let lowerOwner = ((info[kCGWindowOwnerName as String] as? String) ?? "").lowercased()
            let isAlertOwner = ownerPID.map { alertPIDs.contains($0) } == true
                || permissionAlertOwnerKeywords.contains { lowerOwner.contains($0) }
            if isAlertOwner {
                numbers.insert(windowNumber)
            }
        }
        return numbers
    }

    public static func inspectSettingsFlow(ignoringAlertWindowNumbers: Set<Int> = []) -> SettingsFlowSnapshot {
        let pids = classifyRunningPIDs()
        let settingsPIDs = pids.settingsPIDs
        let settingsRelatedPIDs = pids.settingsRelatedPIDs
        let alertPIDs = pids.alertPIDs
        let authPIDs = pids.authPIDs

        guard let list = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else {
            return SettingsFlowSnapshot(
                mainWindowFrame: nil,
                sheetFrame: nil,
                permissionAlertFrame: nil,
                authDialogVisible: false
            )
        }

        let primaryHeight = primaryScreenHeight()
        var mainCandidates: [(pid: pid_t, frame: CGRect, isMainApp: Bool)] = []
        var alertCandidates: [CGRect] = []
        var authDialogVisible = false

        for info in list {
            let alpha = (info[kCGWindowAlpha as String] as? Double) ?? 1.0
            guard alpha > 0 else { continue }
            guard let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let cgRect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else {
                continue
            }

            let ownerPID = info[kCGWindowOwnerPID as String] as? pid_t
            let ownerName = (info[kCGWindowOwnerName as String] as? String) ?? ""
            let layer = (info[kCGWindowLayer as String] as? Int) ?? 0

            let appKitFrame = CGRect(
                x: cgRect.origin.x,
                y: primaryHeight - cgRect.origin.y - cgRect.height,
                width: cgRect.width,
                height: cgRect.height
            )

            let lowerOwner = ownerName.lowercased()
            let isAlertOwner = ownerPID.map { alertPIDs.contains($0) } == true
                || permissionAlertOwnerKeywords.contains { lowerOwner.contains($0) }
            let isAuthOwner = ownerPID.map { authPIDs.contains($0) } == true
                || authDialogOwnerKeywords.contains { lowerOwner.contains($0) }

            if (isAlertOwner || isAuthOwner) && cgRect.width >= 200 && cgRect.height >= 120 && cgRect.height <= 600 {
                if isAuthOwner {
                    authDialogVisible = true
                }
                if isAlertOwner {
                    let windowNumber = info[kCGWindowNumber as String] as? Int
                    if let windowNumber, ignoringAlertWindowNumbers.contains(windowNumber) {
                        continue
                    }
                    alertCandidates.append(appKitFrame)
                }
                continue
            }

            guard layer == 0, cgRect.width >= 260, cgRect.height >= 140 else {
                continue
            }

            let knownSettingsOwnerNames: Set<String> = [
                "System Settings",
                "系统设置",
                "系統設定",
                "システム設定",
                "시스템 설정",
                "Systemeinstellungen",
                "Réglages Système",
                "Ajustes del Sistema",
                "System Preferences"
            ]
            let normalizedOwnerName = ownerName
                .replacingOccurrences(of: "\u{00AD}", with: "")
                .replacingOccurrences(of: "\u{00A0}", with: " ")
                .replacingOccurrences(of: "\u{202F}", with: " ")
            let isMainApp = ownerPID.map { settingsPIDs.contains($0) } == true
                || knownSettingsOwnerNames.contains(normalizedOwnerName)
            let isRelated = isMainApp || ownerPID.map { settingsRelatedPIDs.contains($0) } == true
            guard isRelated else { continue }

            mainCandidates.append((ownerPID ?? 0, appKitFrame, isMainApp))
        }

        let mainEntry = mainCandidates
            .filter { $0.isMainApp && $0.frame.width >= 420 && $0.frame.height >= 360 }
            .max { ($0.frame.width * $0.frame.height) < ($1.frame.width * $1.frame.height) }

        let topAlertFrame = alertCandidates.max { ($0.width * $0.height) < ($1.width * $1.height) }

        guard let mainFrame = mainEntry?.frame else {
            return SettingsFlowSnapshot(
                mainWindowFrame: nil,
                sheetFrame: nil,
                permissionAlertFrame: topAlertFrame,
                authDialogVisible: authDialogVisible
            )
        }

        // Embedded confirmation sheets are narrower than the System Settings window.
        // Sandboxed NSOpenPanel runs in `com.apple.appkit.xpc.openAndSavePanelService`
        // and is already excluded by `settingsRelatedPIDs`.
        let sheetCandidates = mainCandidates.filter { candidate in
            let sameFrame = abs(candidate.frame.origin.x - mainFrame.origin.x) < 4
                && abs(candidate.frame.origin.y - mainFrame.origin.y) < 4
                && abs(candidate.frame.width - mainFrame.width) < 4
                && abs(candidate.frame.height - mainFrame.height) < 4
            guard !sameFrame, candidate.frame.width < mainFrame.width else { return false }
            return candidate.frame.intersects(mainFrame)
        }

        let topSheetFrame = sheetCandidates
            .max { ($0.frame.width * $0.frame.height) < ($1.frame.width * $1.frame.height) }?
            .frame

        if let topSheetFrame, topSheetFrame.height >= 520 {
            let hasNestedModal = sheetCandidates.contains { other in
                other.frame.height < 360 && other.frame.width >= 200 && other.frame.width < topSheetFrame.width - 20
            }
            if hasNestedModal {
                authDialogVisible = true
            }
        }

        return SettingsFlowSnapshot(
            mainWindowFrame: mainFrame,
            sheetFrame: topSheetFrame,
            permissionAlertFrame: topAlertFrame,
            authDialogVisible: authDialogVisible
        )
    }

    public static func settingsWindowFrame() -> CGRect? {
        inspectSettingsFlow().mainWindowFrame
    }

    public static func dockedOrigin(
        panelSize: CGSize,
        settingsFrame: CGRect,
        gap: CGFloat = 14,
        screenMargin: CGFloat = 10,
        verticalAlignment: VerticalDockAlignment = .top
    ) -> CGPoint {
        let targetScreen = NSScreen.screens
            .compactMap { screen -> (screen: NSScreen, area: CGFloat)? in
                let overlap = screen.frame.intersection(settingsFrame)
                guard !overlap.isNull && !overlap.isEmpty else { return nil }
                return (screen, overlap.width * overlap.height)
            }
            .max { $0.area < $1.area }?
            .screen
            ?? NSScreen.main
        let visibleFrame = targetScreen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)

        let rightX = settingsFrame.maxX + gap
        let leftX = settingsFrame.minX - gap - panelSize.width

        let originX: CGFloat
        if rightX + panelSize.width <= visibleFrame.maxX - screenMargin {
            originX = rightX
        } else if leftX >= visibleFrame.minX + screenMargin {
            originX = leftX
        } else {
            originX = max(visibleFrame.minX + screenMargin, visibleFrame.maxX - panelSize.width - screenMargin)
        }

        let desiredY: CGFloat
        switch verticalAlignment {
        case .top:
            desiredY = settingsFrame.maxY - panelSize.height
        case .center:
            desiredY = settingsFrame.midY - panelSize.height / 2
        }
        let clampedY = min(
            max(desiredY, visibleFrame.minY + screenMargin),
            visibleFrame.maxY - panelSize.height - screenMargin
        )

        return CGPoint(x: originX, y: clampedY)
    }

    private static func classifyRunningPIDs() -> (
        settingsPIDs: Set<pid_t>,
        settingsRelatedPIDs: Set<pid_t>,
        alertPIDs: Set<pid_t>,
        authPIDs: Set<pid_t>
    ) {
        var settingsPIDs = Set<pid_t>()
        var settingsRelatedPIDs = Set<pid_t>()
        var alertPIDs = Set<pid_t>()
        var authPIDs = Set<pid_t>()

        for app in NSWorkspace.shared.runningApplications {
            let pid = app.processIdentifier
            let bid = app.bundleIdentifier ?? ""
            let lowerBid = bid.lowercased()
            let lowerName = (app.localizedName ?? "").lowercased()

            if settingsBundleIdentifiers.contains(bid) {
                settingsPIDs.insert(pid)
                settingsRelatedPIDs.insert(pid)
            } else if bid.hasPrefix("com.apple.settings.PrivacySecurity") {
                settingsRelatedPIDs.insert(pid)
            }
            if permissionAlertOwnerKeywords.contains(where: { lowerBid.contains($0) || lowerName.contains($0) }) {
                alertPIDs.insert(pid)
            }
            if authDialogOwnerKeywords.contains(where: { lowerBid.contains($0) || lowerName.contains($0) }) {
                authPIDs.insert(pid)
            }
        }
        return (settingsPIDs, settingsRelatedPIDs, alertPIDs, authPIDs)
    }

    private static func primaryScreenHeight() -> CGFloat {
        NSScreen.screens.first { $0.frame.origin == .zero }?.frame.height
            ?? NSScreen.main?.frame.height
            ?? 900
    }
}
