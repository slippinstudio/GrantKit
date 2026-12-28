import Foundation

/// Signature for strategy providers registered in `PermissionRegistry`.
public typealias GuidancePlanBuilder = @Sendable (PermissionKind, GuidanceContext) -> GuidancePlan

/// Signature for host-supplied permission status probes (e.g., for extensions or custom permissions).
public typealias PermissionStatusProbe = @Sendable (PermissionKind) async -> PermissionAuthorizationStatus

/// Thread-safe, extensible registry mapping `(PermissionKind, OSProfile)` to a `GuidancePlan`.
/// Future macOS pane renames or flow changes can be adapted by calling `register(overrideFor:builder:)`
/// without modifying library internals.
public final class PermissionRegistry: @unchecked Sendable {
    public static let shared = PermissionRegistry()

    private let lock = NSLock()
    private var overrides: [String: GuidancePlanBuilder] = [:]
    private var statusProbes: [String: PermissionStatusProbe] = [:]

    public init() {}

    public func register(overrideFor registryKey: String, builder: @escaping GuidancePlanBuilder) {
        lock.lock()
        overrides[registryKey] = builder
        lock.unlock()
    }

    public func register(overrideFor kind: PermissionKind, builder: @escaping GuidancePlanBuilder) {
        register(overrideFor: kind.registryKey, builder: builder)
    }

    public func removeOverride(for registryKey: String) {
        lock.lock()
        overrides.removeValue(forKey: registryKey)
        lock.unlock()
    }

    public func removeOverride(for kind: PermissionKind) {
        removeOverride(for: kind.registryKey)
    }

    public func register(statusProbeFor registryKey: String, probe: @escaping PermissionStatusProbe) {
        lock.lock()
        statusProbes[registryKey] = probe
        lock.unlock()
    }

    public func register(statusProbeFor kind: PermissionKind, probe: @escaping PermissionStatusProbe) {
        register(statusProbeFor: kind.id, probe: probe)
    }

    public func removeStatusProbe(for registryKey: String) {
        lock.lock()
        statusProbes.removeValue(forKey: registryKey)
        lock.unlock()
    }

    public func removeStatusProbe(for kind: PermissionKind) {
        removeStatusProbe(for: kind.id)
    }

    public func statusProbe(for kind: PermissionKind) -> PermissionStatusProbe? {
        lock.lock()
        let probe = statusProbes[kind.id] ?? statusProbes[kind.registryKey]
        lock.unlock()
        return probe
    }

    public func plan(for permission: PermissionKind, context: GuidanceContext) -> GuidancePlan {
        lock.lock()
        let customBuilder = overrides[permission.registryKey]
        let hasStatusProbe = (statusProbes[permission.id] ?? statusProbes[permission.registryKey]) != nil
        lock.unlock()

        if let customBuilder {
            return customBuilder(permission, context)
        }
        return Self.builtInPlan(for: permission, context: context, hasStatusProbe: hasStatusProbe)
    }

    private static func builtInPlan(
        for permission: PermissionKind,
        context: GuidanceContext,
        hasStatusProbe: Bool
    ) -> GuidancePlan {
        let locale = context.locale
        let profile = context.osProfile
        let appName = context.appName

        switch permission {
        case .accessibility:
            return accessibilityPlan(profile: profile, locale: locale, appName: appName, scope: context.protectionScope)

        case .fullDiskAccess:
            return fullDiskAccessPlan(profile: profile, locale: locale, appName: appName)

        case .inputMonitoring:
            return promptThenSettingsPlan(
                permission: permission,
                anchor: "Privacy_ListenEvent",
                profile: profile,
                locale: locale,
                appName: appName,
                purposeZh: "监听全局快捷键或鼠标事件",
                purposeEn: "respond to global keyboard or mouse events"
            )

        case .screenRecording:
            return promptThenSettingsPlan(
                permission: permission,
                anchor: "Privacy_ScreenCapture",
                profile: profile,
                locale: locale,
                appName: appName,
                purposeZh: "捕获屏幕内容或窗口信息",
                purposeEn: "capture screen or window content"
            )

        case .appManagement:
            return standardListPlan(
                permission: permission,
                anchor: "Privacy_AppBundles",
                profile: profile,
                locale: locale,
                appName: appName,
                purposeZh: "更新或管理其他应用包",
                purposeEn: "update or manage other application bundles",
                canAutoVerify: hasStatusProbe
            )

        case .developerTools:
            return standardListPlan(
                permission: permission,
                anchor: "Privacy_DevTools",
                profile: profile,
                locale: locale,
                appName: appName,
                purposeZh: "运行本地开发调试工具",
                purposeEn: "run local developer debugging tools",
                canAutoVerify: hasStatusProbe
            )

        case .loginItem:
            let paneTitle = GrantStrings.text(locale: locale, zh: "登录项与扩展", en: "Login Items & Extensions")
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .loginItems,
                archetype: .openAtLoginToggle,
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "\(permission.id)-locate",
                        stepNumber: 1,
                        title: GrantStrings.text(locale: locale, zh: "在「登录时打开」中找到「\(appName)」", en: "Find \(appName) under Open at Login"),
                        detail: GrantStrings.text(locale: locale, zh: "在「登录时打开」列表中找到「\(appName)」；如未出现，点左下角「+」添加。", en: "Locate \(appName) under Open at Login, or click + to add it."),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "\(permission.id)-confirm",
                        stepNumber: 2,
                        title: GrantStrings.text(locale: locale, zh: "确认「\(appName)」已出现在列表中", en: "Confirm \(appName) is listed"),
                        detail: GrantStrings.text(locale: locale, zh: "添加到「登录时打开」后即生效，登录时会自动启动。", en: "Once listed under Open at Login, macOS launches it automatically at sign-in."),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: false,
                canAutoVerify: true
            )

        case .backgroundService(let serviceName):
            let sectionLabel = profile == .macOS27_3Plus
                ? GrantStrings.text(locale: locale, zh: "后台 App 活动", en: "Background App Activity")
                : GrantStrings.text(locale: locale, zh: "允许在后台", en: "Allow in the Background")
            return loginItemPlan(
                permission: permission,
                profile: profile,
                locale: locale,
                appName: serviceName,
                itemDetailZh: "在「\(sectionLabel)」列表中开启「\(serviceName)」",
                itemDetailEn: "Enable \(serviceName) under \(sectionLabel)",
                canAutoVerify: hasStatusProbe
            )

        case .finderExtension(let extensionName):
            let paneTitle = GrantStrings.text(locale: locale, zh: "登录项与扩展", en: "Login Items & Extensions")
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .loginItems,
                archetype: .finderExtensionToggle(extensionName: extensionName),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "\(permission.id)-open",
                        stepNumber: 1,
                        title: GrantStrings.text(locale: locale, zh: "进入「访达扩展」列表", en: "Open Finder Extensions"),
                        detail: GrantStrings.text(locale: locale, zh: "在「登录项与扩展」向下滑动，点开「访达扩展」右侧的信息按钮。", en: "Scroll to Extensions and open the Finder Extensions panel."),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "\(permission.id)-check",
                        stepNumber: 2,
                        title: GrantStrings.text(locale: locale, zh: "勾选「\(extensionName)」并点完成", en: "Check \(extensionName) and click Done"),
                        detail: GrantStrings.text(locale: locale, zh: "勾选对应的访达扩展复选框后点击「完成」即可生效。", en: "Check the extension box and click Done to enable it in Finder."),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: false,
                canAutoVerify: hasStatusProbe
            )

        case .automation(_, let targetAppName):
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Automation"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "控制「\(targetAppName)」",
                targetEn: "control \(targetAppName)",
                deniedFallback: context.isDeniedFallback
            )

        case .notifications:
            return nativePromptPlan(
                permission: permission,
                destination: .notifications,
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "发送系统通知",
                targetEn: "send notifications",
                deniedFallback: context.isDeniedFallback
            )

        case .camera:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Camera"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "访问相机",
                targetEn: "access the camera",
                deniedFallback: context.isDeniedFallback
            )

        case .microphone:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Microphone"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "访问麦克风",
                targetEn: "access the microphone",
                deniedFallback: context.isDeniedFallback
            )

        case .bluetooth:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Bluetooth"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "使用蓝牙",
                targetEn: "use Bluetooth",
                deniedFallback: context.isDeniedFallback
            )

        case .calendars:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Calendars"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "访问日历",
                targetEn: "access Calendars",
                deniedFallback: context.isDeniedFallback
            )

        case .reminders:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Reminders"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "访问提醒事项",
                targetEn: "access Reminders",
                deniedFallback: context.isDeniedFallback
            )

        case .contacts:
            return nativePromptPlan(
                permission: permission,
                destination: .privacy(anchor: "Privacy_Contacts"),
                profile: profile,
                locale: locale,
                appName: appName,
                targetZh: "访问通讯录",
                targetEn: "access Contacts",
                deniedFallback: context.isDeniedFallback
            )

        case .custom(let descriptor):
            let destination = descriptor.settingsURLString
                .flatMap(URL.init(string:))
                .map(SettingsDestination.url)
                ?? .privacyRoot
            let paneTitle = GrantStrings.text(locale: locale, zh: descriptor.displayNameZh, en: descriptor.displayNameEn)
            return GuidancePlan(
                permission: permission,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: destination,
                archetype: .legacyListAdd(supportsDrag: true),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "custom-open",
                        stepNumber: 1,
                        title: GrantStrings.text(locale: locale, zh: "打开「\(paneTitle)」", en: "Open \(paneTitle)"),
                        detail: GrantStrings.text(locale: locale, zh: "系统设置将自动定位到对应页面。", en: "System Settings will navigate to the target pane."),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "custom-enable",
                        stepNumber: 2,
                        title: GrantStrings.text(locale: locale, zh: "添加或开启「\(appName)」", en: "Add or enable \(appName)"),
                        detail: GrantStrings.text(locale: locale, zh: "开启开关后完成密码或触控 ID 验证。", en: "Enable the toggle and confirm with password or Touch ID."),
                        stagePhase: 1
                    )
                ],
                supportsAppDrag: true,
                canAutoVerify: hasStatusProbe
            )
        }
    }

    private static func accessibilityPlan(
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        scope: GrantProtectionScope
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.accessibilityPaneTitle(for: profile, locale: locale)

        if profile == .macOS27_3Plus {
            let scopeStepTitle: String
            let scopeStepDetail: String
            let warningStepTitle: String
            let warningStepDetail: String

            switch scope {
            case .overrideSystemProtection:
                scopeStepTitle = GrantStrings.text(
                    locale: locale,
                    zh: "点左下角「覆盖系统保护」",
                    en: "Click Override System Protections"
                )
                scopeStepDetail = GrantStrings.text(
                    locale: locale,
                    zh: "不要点右侧蓝色「选取 App」，选择左下角灰色按钮。",
                    en: "Skip the blue Choose Apps button and choose the bottom-left button."
                )
                warningStepTitle = GrantStrings.text(
                    locale: locale,
                    zh: "点完 5 个「好」并点红色允许按钮",
                    en: "Click all 5 OKs, then Allow Override"
                )
                warningStepDetail = GrantStrings.text(
                    locale: locale,
                    zh: "依次点完 5 行「好」，红锁全部打开后点左下角红色「允许系统与 App 保护覆盖」。",
                    en: "Click OK on all 5 rows, then click the enabled red Allow Override button."
                )
            case .selectSpecificApps:
                scopeStepTitle = GrantStrings.text(
                    locale: locale,
                    zh: "点右侧蓝色「选取 App」",
                    en: "Click Choose Apps"
                )
                scopeStepDetail = GrantStrings.text(
                    locale: locale,
                    zh: "只授予控制特定 App 的权限，保持其他系统保护开启。",
                    en: "Limit control strictly to selected apps while keeping system protection on."
                )
                warningStepTitle = GrantStrings.text(
                    locale: locale,
                    zh: "勾选需要被控制的 App 并确认",
                    en: "Choose target apps and confirm"
                )
                warningStepDetail = GrantStrings.text(
                    locale: locale,
                    zh: "在弹出的列表中选中需要交互的 App，核对无误后保存。",
                    en: "Pick the apps this tool needs to interact with and save."
                )
            }

            return GuidancePlan(
                permission: .accessibility,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .privacy(anchor: "Privacy_Accessibility"),
                archetype: .protectionOverride273(scope: scope),
                reassuranceNote: GrantStrings.text(
                    locale: locale,
                    zh: "提示：macOS 27.3 列出的照片/信息等红字警告是系统对该权限理论上限的统一说明，并不代表 \(appName) 正在读取这些数据。",
                    en: "Note: The red warnings in macOS 27.3 describe the maximum capability of this permission, not what \(appName) actually reads."
                ),
                steps: [
                    GuidanceStep(
                        id: "273-add",
                        stepNumber: 1,
                        title: GrantStrings.text(locale: locale, zh: "点左下角「+」选择「\(appName)」", en: "Click + and pick \(appName)"),
                        detail: GrantStrings.text(
                            locale: locale,
                            zh: "在「最近请求」中直接点击「\(appName)」；如未出现，点「选取 App…」。",
                            en: "Select \(appName) under Recently Requested, or choose Choose App…"
                        ),
                        stagePhase: 0,
                        highlightTag: "plus_menu"
                    ),
                    GuidanceStep(
                        id: "273-scope",
                        stepNumber: 2,
                        title: scopeStepTitle,
                        detail: scopeStepDetail,
                        stagePhase: 1,
                        highlightTag: scope == .overrideSystemProtection ? "override_btn" : "select_apps_btn"
                    ),
                    GuidanceStep(
                        id: "273-confirm-rows",
                        stepNumber: 3,
                        title: warningStepTitle,
                        detail: warningStepDetail,
                        stagePhase: 2,
                        highlightTag: "five_ok_allow"
                    ),
                    GuidanceStep(
                        id: "273-auth",
                        stepNumber: 4,
                        title: GrantStrings.text(locale: locale, zh: "使用触控 ID 或密码确认", en: "Verify with Touch ID or Password"),
                        detail: GrantStrings.text(
                            locale: locale,
                            zh: "验证完成后，此引导面板会自动显示成功并收起。",
                            en: "Once verified, this side guide automatically confirms and closes."
                        ),
                        stagePhase: 3,
                        highlightTag: "touch_id"
                    )
                ],
                supportsAppDrag: false
            )
        }

        // macOS 13–26 and macOS 27.0–27.2 share the drag-or-toggle list workflow.
        return GuidancePlan(
            permission: .accessibility,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: "Privacy_Accessibility"),
            archetype: .legacyListAdd(supportsDrag: true),
            reassuranceNote: profile == .macOS27_0To27_2
                ? GrantStrings.text(
                    locale: locale,
                    zh: "提示：在 macOS 27.0–27.2 中，原「辅助功能」已更名为「设备控制和数据访问」。",
                    en: "Note: On macOS 27.0–27.2, Accessibility was renamed to Device Control and Data Access."
                )
                : nil,
            steps: [
                GuidanceStep(
                    id: "legacy-drag",
                    stepNumber: 1,
                    title: GrantStrings.text(locale: locale, zh: "拖入或添加「\(appName)」", en: "Drag or add \(appName)"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "把下方图标拖进右侧系统设置列表，或点左下角「+」选取。",
                        en: "Drag the app tile below into the list, or click + to browse."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "legacy-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "开启右侧开关", en: "Turn on the toggle"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "确保「\(appName)」右侧的开关处于蓝色开启状态。",
                        en: "Make sure the switch next to \(appName) is enabled."
                    ),
                    stagePhase: 1
                ),
                GuidanceStep(
                    id: "legacy-auth",
                    stepNumber: 3,
                    title: GrantStrings.text(locale: locale, zh: "按触控 ID 或输入密码", en: "Verify with Touch ID or Password"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "确认后授权立即生效，面板将自动关闭。",
                        en: "Access activates immediately once authenticated."
                    ),
                    stagePhase: 2
                )
            ],
            supportsAppDrag: true
        )
    }

    private static func fullDiskAccessPlan(
        profile: OSProfile,
        locale: GrantLocale,
        appName: String
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.text(locale: locale, zh: "完全磁盘访问权限", en: "Full Disk Access")
        let supportsDrag = profile != .macOS27_3Plus

        if profile == .macOS27_3Plus {
            return GuidancePlan(
                permission: .fullDiskAccess,
                osProfile: profile,
                systemPaneTitle: paneTitle,
                destination: .privacy(anchor: "Privacy_AllFiles"),
                archetype: .fullDiskAccess(supportsDrag: false),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(
                        id: "fda-open-add",
                        stepNumber: 1,
                        title: GrantStrings.text(
                            locale: locale,
                            zh: "进入完全磁盘访问并点「+」添加「\(appName)」",
                            en: "Open Full Disk Access & click + for \(appName)"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            zh: "若 macOS 27.3 停在「隐私与安全」列表，请先点进「完全磁盘访问权限」，再点左下角「+」添加。",
                            en: "If macOS 27.3 stops at Privacy & Security, open Full Disk Access first, then click +."
                        ),
                        stagePhase: 0
                    ),
                    GuidanceStep(
                        id: "fda-scope-enable",
                        stepNumber: 2,
                        title: GrantStrings.text(
                            locale: locale,
                            zh: "确认完整访问并开启「\(appName)」开关",
                            en: "Confirm full access & enable \(appName)"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            zh: "若弹出范围选择，选「绕过系统保护」并确认提示后开启右侧开关。",
                            en: "If prompted for scope, choose Bypass System Protections and turn on the toggle."
                        ),
                        stagePhase: 1
                    ),
                    GuidanceStep(
                        id: "fda-auth",
                        stepNumber: 3,
                        title: GrantStrings.text(
                            locale: locale,
                            zh: "验证并按提示重启（如需要）",
                            en: "Authenticate & restart if prompted"
                        ),
                        detail: GrantStrings.text(
                            locale: locale,
                            zh: "输入密码或按触控 ID；若系统提示「退出并重新打开」，点确认即可。",
                            en: "Confirm with Touch ID or password; relaunch if macOS prompts."
                        ),
                        stagePhase: 2
                    )
                ],
                supportsAppDrag: false,
                appDragPresentation: AppDragPresentation.none
            )
        }

        return GuidancePlan(
            permission: .fullDiskAccess,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: "Privacy_AllFiles"),
            archetype: .fullDiskAccess(supportsDrag: supportsDrag),
            reassuranceNote: nil,
            steps: [
                GuidanceStep(
                    id: "fda-add",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        zh: "把「\(appName)」直接拖进设置列表",
                        en: "Drag \(appName) into the list"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "按住下方图标直接拖入左侧「完全磁盘访问权限」列表，或点「+」添加。",
                        en: "Drag the icon below into Full Disk Access, or click + to add it."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "fda-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "开启「\(appName)」开关", en: "Enable the toggle for \(appName)"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "将右侧开关拨至开启状态。",
                        en: "Flip the switch next to \(appName) to on."
                    ),
                    stagePhase: 1
                ),
                GuidanceStep(
                    id: "fda-auth",
                    stepNumber: 3,
                    title: GrantStrings.text(locale: locale, zh: "验证并按提示重启（如需要）", en: "Authenticate & restart if prompted"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "输入密码或按触控 ID；若系统提示「退出并重新打开」，点确认即可。",
                        en: "Confirm with Touch ID or password; relaunch if macOS prompts."
                    ),
                    stagePhase: 2
                )
            ],
            supportsAppDrag: supportsDrag,
            appDragPresentation: supportsDrag ? .expanded : AppDragPresentation.none
        )
    }

    private static func promptThenSettingsPlan(
        permission: PermissionKind,
        anchor: String,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        purposeZh: String,
        purposeEn: String
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: anchor),
            flowMode: .promptThenSettings,
            archetype: .promptThenSettings,
            reassuranceNote: GrantStrings.text(
                locale: locale,
                zh: "用于\(purposeZh)。",
                en: "Used to \(purposeEn)."
            ),
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-alert",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        zh: "在弹窗中点「打开系统设置」",
                        en: "Click Open System Settings"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "不要点右侧蓝色「拒绝」，点击左侧「打开系统设置」。",
                        en: "Skip the blue Deny button and click Open System Settings on the left."
                    ),
                    stagePhase: 0,
                    highlightTag: "open_settings_btn"
                ),
                GuidanceStep(
                    id: "\(permission.id)-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(
                        locale: locale,
                        zh: "开启「\(appName)」开关",
                        en: "Turn on \(appName)"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "在「\(paneTitle)」中找到「\(appName)」并拨开开关；若提示退出并重新打开，确认后生效。",
                        en: "Turn on \(appName) in \(paneTitle); relaunch if macOS prompts."
                    ),
                    stagePhase: 1,
                    highlightTag: "toggle"
                )
            ],
            supportsAppDrag: profile != .macOS27_3Plus,
            appDragPresentation: profile == .macOS27_3Plus ? AppDragPresentation.none : .collapsedFallback
        )
    }

    private static func standardListPlan(
        permission: PermissionKind,
        anchor: String,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        purposeZh: String,
        purposeEn: String,
        canAutoVerify: Bool
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        let supportsDrag = profile != .macOS27_3Plus
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .privacy(anchor: anchor),
            archetype: .legacyListAdd(supportsDrag: supportsDrag),
            reassuranceNote: GrantStrings.text(
                locale: locale,
                zh: "用于\(purposeZh)。",
                en: "Used to \(purposeEn)."
            ),
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-add",
                    stepNumber: 1,
                    title: GrantStrings.text(
                        locale: locale,
                        zh: supportsDrag ? "把「\(appName)」直接拖进列表" : "点左下角「+」添加「\(appName)」",
                        en: supportsDrag ? "Drag \(appName) into the list" : "Click + to add \(appName)"
                    ),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: supportsDrag
                            ? "按住下方图标直接拖入左侧设置列表；如已在列表中，直接跳到第 2 步。"
                            : "macOS 27.3 已移除列表拖拽，请点击左下角「+」添加「\(appName)」。",
                        en: supportsDrag
                            ? "Drag the icon below into the list; if already present, skip to step 2."
                            : "macOS 27.3 requires clicking + to add \(appName) to this list."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "开启开关并确认", en: "Enable the toggle & confirm"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "打开开关并完成触控 ID 或密码验证。",
                        en: "Flip the switch on and authenticate with Touch ID or password."
                    ),
                    stagePhase: 1
                )
            ],
            supportsAppDrag: supportsDrag,
            appDragPresentation: supportsDrag ? .expanded : AppDragPresentation.none,
            canAutoVerify: canAutoVerify
        )
    }

    private static func loginItemPlan(
        permission: PermissionKind,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        itemDetailZh: String,
        itemDetailEn: String,
        canAutoVerify: Bool
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.text(locale: locale, zh: "登录项与扩展", en: "Login Items & Extensions")
        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: .loginItems,
            archetype: .loginItemToggle,
            reassuranceNote: nil,
            steps: [
                GuidanceStep(
                    id: "\(permission.id)-locate",
                    stepNumber: 1,
                    title: GrantStrings.text(locale: locale, zh: "在列表中找到「\(appName)」", en: "Locate \(appName) in the list"),
                    detail: GrantStrings.text(locale: locale, zh: itemDetailZh, en: itemDetailEn),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-switch",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "拨开右侧蓝色开关", en: "Turn on the blue switch"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "等待下方状态变为绿点「正在后台运行」即表示成功。",
                        en: "Wait until the status turns green or shows active."
                    ),
                    stagePhase: 1
                )
            ],
            supportsAppDrag: false,
            canAutoVerify: canAutoVerify
        )
    }

    private static func nativePromptPlan(
        permission: PermissionKind,
        destination: SettingsDestination,
        profile: OSProfile,
        locale: GrantLocale,
        appName: String,
        targetZh: String,
        targetEn: String,
        deniedFallback: Bool
    ) -> GuidancePlan {
        let paneTitle = GrantStrings.permissionDisplayName(for: permission, osProfile: profile, locale: locale)
        let steps: [GuidanceStep]
        if deniedFallback {
            steps = [
                GuidanceStep(
                    id: "\(permission.id)-fallback-open",
                    stepNumber: 1,
                    title: GrantStrings.text(locale: locale, zh: "在系统设置中找到「\(paneTitle)」", en: "Find \(paneTitle) in Settings"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "因为此前拒绝过弹窗，系统不会再次弹出，需手动在设置里开启。",
                        en: "macOS won't re-prompt after denial, so enable it manually in System Settings."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-fallback-toggle",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "开启「\(appName)」开关", en: "Turn on \(appName)"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "拨开开关后切回应用即可立即使用。",
                        en: "Flip the switch on and return to the app."
                    ),
                    stagePhase: 1
                )
            ]
        } else {
            steps = [
                GuidanceStep(
                    id: "\(permission.id)-prompt-wait",
                    stepNumber: 1,
                    title: GrantStrings.text(locale: locale, zh: "留意系统弹出的授权框", en: "Watch for the system prompt"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "macOS 将询问是否允许「\(appName)」\(targetZh)。",
                        en: "macOS will ask to let \(appName) \(targetEn)."
                    ),
                    stagePhase: 0
                ),
                GuidanceStep(
                    id: "\(permission.id)-prompt-allow",
                    stepNumber: 2,
                    title: GrantStrings.text(locale: locale, zh: "点击「允许」", en: "Click Allow"),
                    detail: GrantStrings.text(
                        locale: locale,
                        zh: "若不小心点了拒绝，可重新打开本引导直达系统设置开启。",
                        en: "If denied by mistake, reopen this guide to jump straight to System Settings."
                    ),
                    stagePhase: 1
                )
            ]
        }

        return GuidancePlan(
            permission: permission,
            osProfile: profile,
            systemPaneTitle: paneTitle,
            destination: destination,
            flowMode: deniedFallback ? .directSettings : .nativePromptOnly,
            archetype: .nativePrompt(deniedFallback: deniedFallback),
            reassuranceNote: nil,
            steps: steps,
            supportsAppDrag: false
        )
    }
}
