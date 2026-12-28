import Foundation

/// Where GrantKit directs the user when manual authorization in System Settings is required.
public enum SettingsDestination: Hashable, Sendable {
    case url(URL)
    case loginItems
    case notifications

    public static func privacy(anchor: String) -> SettingsDestination {
        // Use the modern PrivacySecurity extension scheme; macOS 13–27.2 opens privacy sub-panes
        // directly, while macOS 27.3 may land on Privacy & Security root for certain anchors (e.g. Privacy_AllFiles).
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "#?")
        let sanitized = anchor.trimmingCharacters(in: .whitespacesAndNewlines)
        let encoded = sanitized.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
        let resolvedAnchor = encoded.isEmpty ? "Privacy" : encoded
        guard let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(resolvedAnchor)") else {
            return .url(URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy")!)
        }
        return .url(url)
    }

    public static let privacyRoot: SettingsDestination = privacy(anchor: "Privacy")
}

/// Determines whether GrantKit opens System Settings directly, follows a system alert first,
/// or guides a standalone native Allow/Don't Allow prompt without opening Settings.
public enum AuthorizationFlowMode: Hashable, Sendable {
    /// Opens System Settings directly (e.g., System & App Protection Override, Full Disk Access, Login Items).
    case directSettings
    /// Triggers macOS's intermediate alert first (e.g., Screen Recording, Input Monitoring),
    /// docks beside the alert, then transitions to System Settings when the user clicks "Open System Settings".
    case promptThenSettings
    /// Triggers a native Allow/Don't Allow dialog only; never opens System Settings unless previously denied.
    case nativePromptOnly
}

/// Visual stage archetype rendered inside the side-docked companion panel.
public enum StageArchetype: Hashable, Sendable {
    case protectionOverride273(scope: GrantProtectionScope)
    case legacyListAdd(supportsDrag: Bool)
    case fullDiskAccess(supportsDrag: Bool)
    case promptThenSettings
    case loginItemToggle
    case openAtLoginToggle
    case finderExtensionToggle(extensionName: String)
    case nativePrompt(deniedFallback: Bool)
}

/// Single step in a guidance plan, bidirectionally linked to an animation phase.
public struct GuidanceStep: Identifiable, Hashable, Sendable {
    public let id: String
    public let stepNumber: Int
    public let title: String
    public let detail: String
    public let stagePhase: Int
    public let highlightTag: String?

    public init(
        id: String,
        stepNumber: Int,
        title: String,
        detail: String,
        stagePhase: Int,
        highlightTag: String? = nil
    ) {
        self.id = id
        self.stepNumber = stepNumber
        self.title = title
        self.detail = detail
        self.stagePhase = stagePhase
        self.highlightTag = highlightTag
    }
}

/// Controls whether the companion panel shows the native app-drag tile immediately,
/// tucked behind a subtle fallback disclosure, or hidden.
public enum AppDragPresentation: Hashable, Sendable {
    case none
    /// Shown immediately (for lists that macOS never auto-populates, e.g. Full Disk Access).
    case expanded
    /// Collapsed behind a subtle link (for lists that macOS normally auto-populates, e.g. Input Monitoring).
    case collapsedFallback
}

/// Fully resolved guidance plan for a permission on a target macOS version.
public struct GuidancePlan: Sendable {
    public let permission: PermissionKind
    public let osProfile: OSProfile
    public let systemPaneTitle: String
    public let destination: SettingsDestination
    public let flowMode: AuthorizationFlowMode
    public let archetype: StageArchetype
    public let reassuranceNote: String?
    public let steps: [GuidanceStep]
    public let appDragPresentation: AppDragPresentation
    public let canAutoVerify: Bool

    public var supportsAppDrag: Bool { appDragPresentation != .none }
    public var totalSteps: Int { steps.count }

    public init(
        permission: PermissionKind,
        osProfile: OSProfile,
        systemPaneTitle: String,
        destination: SettingsDestination,
        flowMode: AuthorizationFlowMode = .directSettings,
        archetype: StageArchetype,
        reassuranceNote: String?,
        steps: [GuidanceStep],
        supportsAppDrag: Bool,
        appDragPresentation: AppDragPresentation? = nil,
        canAutoVerify: Bool = true
    ) {
        self.permission = permission
        self.osProfile = osProfile
        self.systemPaneTitle = systemPaneTitle
        self.destination = destination
        self.flowMode = flowMode
        self.archetype = archetype
        self.reassuranceNote = reassuranceNote
        self.steps = steps
        self.appDragPresentation = appDragPresentation ?? (supportsAppDrag ? .expanded : .none)
        self.canAutoVerify = canAutoVerify
    }
}

/// Resolution options controlling OS simulation, language, scope, and host app display name.
public struct GuidanceContext: Sendable {
    public let appName: String
    public let osProfile: OSProfile
    public let locale: GrantLocale
    public let protectionScope: GrantProtectionScope
    public let isDeniedFallback: Bool

    public init(
        appName: String,
        osProfile: OSProfile = .detect(),
        locale: GrantLocale = .system,
        protectionScope: GrantProtectionScope = .overrideSystemProtection,
        isDeniedFallback: Bool = false
    ) {
        self.appName = appName
        self.osProfile = osProfile
        self.locale = locale
        self.protectionScope = protectionScope
        self.isDeniedFallback = isDeniedFallback
    }
}

/// Typed authorization state returned by public-API permission checks.
public enum PermissionAuthorizationStatus: Equatable, Sendable {
    case granted
    case notDetermined
    case denied
    case requiresApproval
    case unavailable(String)

    public var isGranted: Bool {
        if case .granted = self { return true }
        return false
    }

    public func label(locale: GrantLocale = .system) -> String {
        switch self {
        case .granted:
            return GrantStrings.text(locale: locale, zh: "已授权", en: "Granted")
        case .notDetermined:
            return GrantStrings.text(locale: locale, zh: "未请求", en: "Not Determined")
        case .denied:
            return GrantStrings.text(locale: locale, zh: "未授权 / 已拒绝", en: "Denied")
        case .requiresApproval:
            return GrantStrings.text(locale: locale, zh: "等待系统批准", en: "Needs Approval")
        case .unavailable(let reason):
            return GrantStrings.text(locale: locale, zh: "不可用：\(reason)", en: "Unavailable: \(reason)")
        }
    }
}

/// Explicit failure reasons surfaced with recovery instructions instead of failing silently.
public enum GrantFailure: Equatable, Sendable {
    case settingsWindowNotDetected
    case permissionDenied
    case userCancelled
    case timedOut
    case requiresAppRestart
    case systemError(String)

    public func title(locale: GrantLocale = .system) -> String {
        switch self {
        case .settingsWindowNotDetected:
            return GrantStrings.text(locale: locale, zh: "未检测到系统设置窗口", en: "System Settings Not Found")
        case .permissionDenied:
            return GrantStrings.text(locale: locale, zh: "权限尚未授予", en: "Permission Not Granted")
        case .userCancelled:
            return GrantStrings.text(locale: locale, zh: "已取消引导", en: "Guidance Cancelled")
        case .timedOut:
            return GrantStrings.text(locale: locale, zh: "等待授权超时", en: "Authorization Timed Out")
        case .requiresAppRestart:
            return GrantStrings.text(locale: locale, zh: "需要重启应用生效", en: "Restart Required")
        case .systemError:
            return GrantStrings.text(locale: locale, zh: "操作未能完成", en: "Action Failed")
        }
    }

    public func detail(locale: GrantLocale = .system) -> String {
        switch self {
        case .settingsWindowNotDetected:
            return GrantStrings.text(
                locale: locale,
                zh: "系统设置可能被最小化或未打开。请点击下方「重新打开设置」，引导面板会自动贴合到窗口侧边。",
                en: "System Settings may be minimized or closed. Click Reopen Settings to dock this guide beside it."
            )
        case .permissionDenied:
            return GrantStrings.text(
                locale: locale,
                zh: "系统尚未返回授权通过。请核对列表中的开关是否已开启，或重新触发一次授权请求。",
                en: "macOS has not granted access yet. Verify the toggle is enabled or retry the request."
            )
        case .userCancelled:
            return GrantStrings.text(
                locale: locale,
                zh: "你可以随时重新打开侧边引导并继续未完成的步骤。",
                en: "You can reopen this side guide anytime to finish the remaining steps."
            )
        case .timedOut:
            return GrantStrings.text(
                locale: locale,
                zh: "等待超过预期时间，但你仍可在系统设置中完成授权，然后点击「重新检查」。",
                en: "Waiting took longer than expected. You can still finish in System Settings and click Recheck."
            )
        case .requiresAppRestart:
            return GrantStrings.text(
                locale: locale,
                zh: "该权限已写入系统设置，重启应用后即可生效。",
                en: "macOS saved the permission. Restart the app for it to take effect."
            )
        case .systemError(let message):
            return message
        }
    }
}

/// Explicit state machine so users always know the total steps, current step, and outcome.
public enum GrantSessionState: Equatable, Sendable {
    case idle
    case preparing(statusText: String)
    case guiding(currentStep: Int, totalSteps: Int, settingsVisible: Bool, statusMessage: String)
    case granted(statusText: String)
    case failed(GrantFailure)

    public var isGranted: Bool {
        if case .granted = self { return true }
        return false
    }

    public var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }
}
