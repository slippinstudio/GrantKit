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
            return GrantStrings.text(
                locale: locale,
                en: "Granted",
                zhHans: "已授权",
                zhHant: "已授權",
                ja: "許可済み",
                ko: "허용됨",
                de: "Erlaubt",
                fr: "Autorisé",
                es: "Permitido"
            )
        case .notDetermined:
            return GrantStrings.text(
                locale: locale,
                en: "Not Determined",
                zhHans: "未请求",
                zhHant: "尚未要求",
                ja: "未決定",
                ko: "미결정",
                de: "Nicht festgelegt",
                fr: "Non déterminé",
                es: "Sin determinar"
            )
        case .denied:
            return GrantStrings.text(
                locale: locale,
                en: "Denied",
                zhHans: "未授权 / 已拒绝",
                zhHant: "未授權 / 已拒絕",
                ja: "拒否",
                ko: "거부됨",
                de: "Verweigert",
                fr: "Refusé",
                es: "Denegado"
            )
        case .requiresApproval:
            return GrantStrings.text(
                locale: locale,
                en: "Needs Approval",
                zhHans: "等待系统批准",
                zhHant: "等待系統核准",
                ja: "承認が必要",
                ko: "승인 필요",
                de: "Genehmigung erforderlich",
                fr: "Approbation requise",
                es: "Requiere aprobación"
            )
        case .unavailable(let reason):
            return GrantStrings.text(
                locale: locale,
                en: "Unavailable: \(reason)",
                zhHans: "不可用：\(reason)",
                zhHant: "無法使用：\(reason)",
                ja: "利用不可：\(reason)",
                ko: "사용 불가: \(reason)",
                de: "Nicht verfügbar: \(reason)",
                fr: "Indisponible : \(reason)",
                es: "No disponible: \(reason)"
            )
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
            return GrantStrings.text(
                locale: locale,
                en: "System Settings Not Found",
                zhHans: "未检测到系统设置窗口",
                zhHant: "找不到系統設定視窗",
                ja: "システム設定が見つかりません",
                ko: "시스템 설정 창을 찾을 수 없음",
                de: "Systemeinstellungen nicht gefunden",
                fr: "Réglages Système introuvables",
                es: "No se encontró Ajustes del Sistema"
            )
        case .permissionDenied:
            return GrantStrings.text(
                locale: locale,
                en: "Permission Not Granted",
                zhHans: "权限尚未授予",
                zhHant: "尚未授予權限",
                ja: "権限が許可されていません",
                ko: "권한이 허용되지 않음",
                de: "Berechtigung nicht erteilt",
                fr: "Autorisation non accordée",
                es: "Permiso no concedido"
            )
        case .userCancelled:
            return GrantStrings.text(
                locale: locale,
                en: "Guidance Cancelled",
                zhHans: "已取消引导",
                zhHant: "已取消引導",
                ja: "ガイドをキャンセルしました",
                ko: "안내가 취소됨",
                de: "Anleitung abgebrochen",
                fr: "Guide annulé",
                es: "Guía cancelada"
            )
        case .timedOut:
            return GrantStrings.text(
                locale: locale,
                en: "Authorization Timed Out",
                zhHans: "等待授权超时",
                zhHant: "等待授權逾時",
                ja: "承認がタイムアウトしました",
                ko: "승인 대기 시간 초과",
                de: "Zeitüberschreitung",
                fr: "Délai dépassé",
                es: "Tiempo de espera agotado"
            )
        case .requiresAppRestart:
            return GrantStrings.text(
                locale: locale,
                en: "Restart Required",
                zhHans: "需要重启应用生效",
                zhHant: "需要重新啟動App",
                ja: "再起動が必要です",
                ko: "앱 재시동 필요",
                de: "Neustart erforderlich",
                fr: "Redémarrage requis",
                es: "Reinicio necesario"
            )
        case .systemError:
            return GrantStrings.text(
                locale: locale,
                en: "Action Failed",
                zhHans: "操作未能完成",
                zhHant: "無法完成操作",
                ja: "操作を完了できませんでした",
                ko: "작업을 완료할 수 없음",
                de: "Vorgang fehlgeschlagen",
                fr: "Échec de l’opération",
                es: "Error en la operación"
            )
        }
    }

    public func detail(locale: GrantLocale = .system) -> String {
        switch self {
        case .settingsWindowNotDetected:
            return GrantStrings.text(
                locale: locale,
                en: "System Settings may be minimized or closed. Click Reopen Settings to dock this guide beside it.",
                zhHans: "系统设置可能被最小化或未打开。请点击下方「重新打开设置」，引导面板会自动贴合到窗口侧边。",
                zhHant: "系統設定可能已最小化或關閉。請按一下「重新打開設定」，引導面板會自動停靠在視窗旁。",
                ja: "システム設定が最小化または閉じられている可能性があります。「設定を再度開く」を押すと横にドッキングします。",
                ko: "시스템 설정이 최소화되었거나 닫혀 있을 수 있습니다. ‘설정 다시 열기’를 클릭하면 창 옆에 다시 붙습니다.",
                de: "Die Systemeinstellungen sind eventuell geschlossen. Klicke auf „Einstellungen erneut öffnen“, um die Anleitung anzudocken.",
                fr: "Les Réglages Système sont peut-être fermés. Cliquez sur « Rouvrir les Réglages » pour ancrer ce guide.",
                es: "Ajustes del Sistema puede estar cerrado o minimizado. Haz clic en «Volver a abrir Ajustes» para acoplar esta guía."
            )
        case .permissionDenied:
            return GrantStrings.text(
                locale: locale,
                en: "macOS has not granted access yet. Verify the toggle is enabled or retry the request.",
                zhHans: "系统尚未返回授权通过。请核对列表中的开关是否已开启，或重新触发一次授权请求。",
                zhHant: "系統尚未核准存取權限。請確認列表中的開關是否已開啟，或重試授權要求。",
                ja: "まだアクセスが許可されていません。リストのスイッチがオンか確認するか、もう一度お試しください。",
                ko: "아직 접근 권한이 허용되지 않았습니다. 목록의 스위치가 켜져 있는지 확인하거나 다시 요청하세요.",
                de: "macOS hat den Zugriff noch nicht erteilt. Prüfe, ob der Schalter aktiviert ist, oder versuche es erneut.",
                fr: "macOS n’a pas encore accordé l’accès. Vérifiez que l’option est activée ou réessayez.",
                es: "macOS aún no ha concedido acceso. Comprueba que el interruptor esté activado o reinténtalo."
            )
        case .userCancelled:
            return GrantStrings.text(
                locale: locale,
                en: "You can reopen this side guide anytime to finish the remaining steps.",
                zhHans: "你可以随时重新打开侧边引导并继续未完成的步骤。",
                zhHant: "你可以隨時重新打開側邊引導以完成剩餘步驟。",
                ja: "このガイドはいつでも再度開いて残りの手順を完了できます。",
                ko: "언제든지 이 측면 안내를 다시 열어 남은 단계를 완료할 수 있습니다.",
                de: "Du kannst diese Anleitung jederzeit erneut öffnen, um die restlichen Schritte abzuschließen.",
                fr: "Vous pouvez rouvrir ce guide à tout moment pour terminer les étapes restantes.",
                es: "Puedes volver a abrir esta guía en cualquier momento para completar los pasos restantes."
            )
        case .timedOut:
            return GrantStrings.text(
                locale: locale,
                en: "Waiting took longer than expected. You can still finish in System Settings and click Recheck.",
                zhHans: "等待超过预期时间，但你仍可在系统设置中完成授权，然后点击「重新检查」。",
                zhHant: "等待時間超過預期，你仍可在系統設定中完成授權，然後按一下「重新檢查」。",
                ja: "待機時間が長くなっています。システム設定で完了してから「再確認」を押してください。",
                ko: "대기 시간이 길어졌습니다. 시스템 설정에서 완료한 후 ‘다시 확인’을 클릭하세요.",
                de: "Das Warten dauert länger als erwartet. Schließe die Freigabe in den Einstellungen ab und klicke auf „Erneut prüfen“.",
                fr: "L’attente est plus longue que prévu. Terminez dans les Réglages Système puis cliquez sur « Revérifier ».",
                es: "La espera tardó más de lo previsto. Termina en Ajustes del Sistema y haz clic en «Comprobar de nuevo»."
            )
        case .requiresAppRestart:
            return GrantStrings.text(
                locale: locale,
                en: "macOS saved the permission. Restart the app for it to take effect.",
                zhHans: "该权限已写入系统设置，重启应用后即可生效。",
                zhHant: "系統已儲存此權限，重新啟動App後即可生效。",
                ja: "権限は保存されました。反映するにはアプリを再起動してください。",
                ko: "권한이 저장되었습니다. 적용하려면 앱을 재시동하세요.",
                de: "Die Berechtigung wurde gespeichert. Starte die App neu, um sie zu übernehmen.",
                fr: "L’autorisation est enregistrée. Redémarrez l’app pour l’appliquer.",
                es: "El permiso se ha guardado. Reinicia la app para aplicarlo."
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
