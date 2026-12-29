import Foundation
import Testing
@testable import GrantKit

@Suite("GrantKit Core Tests")
struct GrantKitTests {
    @Test("Detects OSProfile milestones accurately")
    func detectsOSProfiles() {
        #expect(OSProfile.detect(from: .init(majorVersion: 13, minorVersion: 6, patchVersion: 0)) == .macOS13To26)
        #expect(OSProfile.detect(from: .init(majorVersion: 15, minorVersion: 4, patchVersion: 1)) == .macOS13To26)
        #expect(OSProfile.detect(from: .init(majorVersion: 26, minorVersion: 5, patchVersion: 0)) == .macOS13To26)
        #expect(OSProfile.detect(from: .init(majorVersion: 27, minorVersion: 0, patchVersion: 0)) == .macOS27_0To27_2)
        #expect(OSProfile.detect(from: .init(majorVersion: 27, minorVersion: 2, patchVersion: 9)) == .macOS27_0To27_2)
        #expect(OSProfile.detect(from: .init(majorVersion: 27, minorVersion: 3, patchVersion: 0)) == .macOS27_3Plus)
        #expect(OSProfile.detect(from: .init(majorVersion: 28, minorVersion: 0, patchVersion: 0)) == .macOS27_3Plus)
    }

    @Test("Resolves macOS 27.3 System & App Protection Override with 4 auto-detected steps and no drag")
    func resolvesAccessibility273() {
        let context = GuidanceContext(
            appName: "DemoApp",
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            protectionScope: .overrideSystemProtection
        )
        let plan = PermissionRegistry.shared.plan(for: .accessibility, context: context)

        #expect(plan.systemPaneTitle == "系统与App保护覆盖")
        #expect(plan.totalSteps == 4)
        #expect(plan.supportsAppDrag == false)
        #expect(plan.canAutoVerify == true)
        #expect(plan.reassuranceNote != nil)
        #expect(plan.archetype == .protectionOverride273(scope: .overrideSystemProtection))
    }

    @Test("Resolves legacy Accessibility with drag support and OS-accurate pane title")
    func resolvesAccessibilityLegacy() {
        let pre27 = PermissionRegistry.shared.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS13To26, locale: .en)
        )
        #expect(pre27.systemPaneTitle == "Accessibility")
        #expect(pre27.supportsAppDrag == true)
        #expect(pre27.totalSteps == 3)

        let v270 = PermissionRegistry.shared.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_0To27_2, locale: .en)
        )
        #expect(v270.systemPaneTitle == "Device Control and Data Access")
        #expect(v270.supportsAppDrag == true)
    }

    @Test("Supports overriding strategies and registering custom permissions")
    func supportsExtensibilityOverrides() {
        let registry = PermissionRegistry()
        let custom = CustomPermissionDescriptor(
            id: "ai-agent-control",
            category: .systemControl,
            defaultDisplayName: "AI Agent Control",
            localizedDisplayNames: [
                .zhHans: "AI 代理控制",
                .zhHant: "AI 代理控制",
                .ja: "AI エージェント制御",
                .en: "AI Agent Control"
            ],
            settingsURLString: "x-apple.systempreferences:com.apple.preference.security?Privacy"
        )
        let customPlan = registry.plan(
            for: .custom(custom),
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans)
        )
        #expect(customPlan.systemPaneTitle == "AI 代理控制")
        #expect(custom.displayName(for: .ja) == "AI エージェント制御")
        #expect(custom.displayName(for: .de) == "AI Agent Control")

        registry.register(overrideFor: .accessibility) { kind, ctx in
            GuidancePlan(
                permission: kind,
                osProfile: ctx.osProfile,
                systemPaneTitle: "Future Renamed Pane",
                destination: .privacyRoot,
                archetype: .loginItemToggle,
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(id: "only", stepNumber: 1, title: "Only Step", detail: "Updated flow", stagePhase: 0)
                ],
                supportsAppDrag: false
            )
        }
        let overridden = registry.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)
        )
        #expect(overridden.systemPaneTitle == "Future Renamed Pane")
        #expect(overridden.totalSteps == 1)

        registry.removeOverride(for: .accessibility)
        let restored = registry.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)
        )
        #expect(restored.totalSteps == 4)
    }

    @Test("GrantSessionState helper flags reflect explicit state")
    func sessionStateFlags() {
        #expect(GrantSessionState.idle.isGranted == false)
        #expect(GrantSessionState.idle.isFailed == false)
        #expect(GrantSessionState.granted(statusText: "Done").isGranted == true)
        #expect(GrantSessionState.failed(.settingsWindowNotDetected).isFailed == true)
    }

    @Test("Routes permissions into directSettings, promptThenSettings, and nativePromptOnly modes")
    func routesFlowModesAccurately() {
        let baseContext = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans)
        #expect(PermissionRegistry.shared.plan(for: .accessibility, context: baseContext).flowMode == .directSettings)
        #expect(PermissionRegistry.shared.plan(for: .fullDiskAccess, context: baseContext).flowMode == .directSettings)

        let screenPlan = PermissionRegistry.shared.plan(for: .screenRecording, context: baseContext)
        #expect(screenPlan.flowMode == .promptThenSettings)
        #expect(screenPlan.archetype == .promptThenSettings)
        #expect(screenPlan.systemPaneTitle == "录屏与系统录音")

        let inputPlan = PermissionRegistry.shared.plan(for: .inputMonitoring, context: baseContext)
        #expect(inputPlan.flowMode == .promptThenSettings)
        #expect(inputPlan.systemPaneTitle == "输入监控")

        #expect(PermissionRegistry.shared.plan(for: .camera, context: baseContext).flowMode == .nativePromptOnly)
        let deniedCameraContext = GuidanceContext(
            appName: "DemoApp",
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            isDeniedFallback: true
        )
        #expect(PermissionRegistry.shared.plan(for: .camera, context: deniedCameraContext).flowMode == .directSettings)
    }

    @Test("Disables drag-and-drop on macOS 27.3+ while preserving it on older macOS")
    func adaptsDragSupportToOSVersion() {
        let ctx273 = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans)
        #expect(PermissionRegistry.shared.plan(for: .fullDiskAccess, context: ctx273).supportsAppDrag == false)
        #expect(PermissionRegistry.shared.plan(for: .screenRecording, context: ctx273).supportsAppDrag == false)
        #expect(PermissionRegistry.shared.plan(for: .inputMonitoring, context: ctx273).supportsAppDrag == false)

        let ctxLegacy = GuidanceContext(appName: "DemoApp", osProfile: .macOS13To26, locale: .zhHans)
        #expect(PermissionRegistry.shared.plan(for: .fullDiskAccess, context: ctxLegacy).supportsAppDrag == true)
        #expect(PermissionRegistry.shared.plan(for: .screenRecording, context: ctxLegacy).supportsAppDrag == true)
    }

    @Test("Routes notifications to Notifications settings and safely encodes privacy anchors")
    func validatesSettingsDestinations() {
        let ctx = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans)
        let notificationsPlan = PermissionRegistry.shared.plan(for: .notifications, context: ctx)
        #expect(notificationsPlan.destination == .notifications)

        let encoded = SettingsDestination.privacy(anchor: "Privacy Special#Anchor?x=1")
        if case .url(let url) = encoded {
            #expect(url.absoluteString.contains("Privacy%20Special%23Anchor%3Fx=1"))
        } else {
            Issue.record("Expected .url destination")
        }

        let fallback = SettingsDestination.privacy(anchor: "   ")
        #expect(fallback == .privacyRoot)
    }

    @Test("Supports custom status probes and flips canAutoVerify automatically")
    func supportsCustomStatusProbes() async {
        let registry = PermissionRegistry()
        let finder = PermissionKind.finderExtension(displayName: "TestFinderExt")
        let ctx = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)

        #expect(registry.plan(for: finder, context: ctx).canAutoVerify == false)
        registry.register(statusProbeFor: finder) { _ in .granted }
        #expect(registry.plan(for: finder, context: ctx).canAutoVerify == true)
        #expect(await PermissionChecker.status(for: finder, registry: registry) == .granted)

        registry.removeStatusProbe(for: finder)
        #expect(registry.plan(for: finder, context: ctx).canAutoVerify == false)
    }

    @Test("Infers all 4 macOS 27.3 Protection Override step indices from window snapshots")
    func infersProtectionOverrideSteps() {
        let main = CGRect(x: 100, y: 100, width: 700, height: 600)
        #expect(SettingsFlowSnapshot(mainWindowFrame: nil, sheetFrame: nil, authDialogVisible: false).inferredProtectionOverrideStepIndex == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredProtectionOverrideStepIndex == 0)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 200, width: 420, height: 300), authDialogVisible: false).inferredProtectionOverrideStepIndex == 1)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 120, width: 460, height: 560), authDialogVisible: false).inferredProtectionOverrideStepIndex == 2)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 120, width: 460, height: 560), authDialogVisible: true).inferredProtectionOverrideStepIndex == 3)
    }

    @Test("Injects custom registry and deallocates CompanionPanelController cleanly after dismiss")
    @MainActor
    func controllerUsesInjectedRegistryAndDeallocates() {
        let registry = PermissionRegistry()
        registry.register(overrideFor: .fullDiskAccess) { kind, ctx in
            GuidancePlan(
                permission: kind,
                osProfile: ctx.osProfile,
                systemPaneTitle: "Custom FDA Pane",
                destination: .privacyRoot,
                archetype: .fullDiskAccess(supportsDrag: false),
                reassuranceNote: nil,
                steps: [GuidanceStep(id: "s1", stepNumber: 1, title: "Step 1", detail: "Detail", stagePhase: 0)],
                supportsAppDrag: false,
                canAutoVerify: false
            )
        }

        weak var weakController: CompanionPanelController?
        do {
            let controller = CompanionPanelController(registry: registry)
            weakController = controller
            controller.startGuidance(
                for: .fullDiskAccess,
                osProfile: .macOS27_3Plus,
                openSystemSettings: false,
                checkLiveStatus: false
            )
            #expect(controller.plan.systemPaneTitle == "Custom FDA Pane")
            #expect(controller.plan.canAutoVerify == false)
            controller.dismiss()
        }
        #expect(weakController == nil)
    }

    @Test("Includes loginItem and notifications in standardCatalog")
    func standardCatalogIncludesBuiltIns() {
        let catalog = PermissionKind.standardCatalog
        #expect(catalog.contains(.loginItem))
        #expect(catalog.contains(.notifications))
    }

    @Test("Safely reports notifications unavailable in non-.app test runner without crashing")
    func notificationsSafeInNonAppProcess() async {
        let status = await PermissionChecker.status(for: .notifications)
        #expect(status != .granted)
        if case .unavailable = status {
            // Expected in `swift test` / `xctest`.
        } else {
            Issue.record("Expected .unavailable for notifications in non-.app process, got \(status)")
        }
    }

    @Test("Isolates status probes across distinct instances of backgroundService and finderExtension")
    func isolatesStatusProbesByInstanceID() async {
        let registry = PermissionRegistry()
        let serviceA = PermissionKind.backgroundService(displayName: "Sync Daemon")
        let serviceB = PermissionKind.backgroundService(displayName: "Menu Helper")
        let ctx = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)

        registry.register(statusProbeFor: serviceA) { _ in .granted }
        #expect(registry.plan(for: serviceA, context: ctx).canAutoVerify == true)
        #expect(registry.plan(for: serviceB, context: ctx).canAutoVerify == false)
        #expect(await PermissionChecker.status(for: serviceA, registry: registry) == .granted)
        #expect(await PermissionChecker.status(for: serviceB, registry: registry) != .granted)

        registry.register(statusProbeFor: serviceB) { _ in .denied }
        #expect(await PermissionChecker.status(for: serviceA, registry: registry) == .granted)
        #expect(await PermissionChecker.status(for: serviceB, registry: registry) == .denied)
    }

    @Test("Uses distinct archetypes for loginItem and finderExtension")
    func usesAccurateExtensionAndLoginItemArchetypes() {
        let ctx = GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans)
        let loginPlan = PermissionRegistry.shared.plan(for: .loginItem, context: ctx)
        let finderPlan = PermissionRegistry.shared.plan(for: .finderExtension(displayName: "SyncExt"), context: ctx)
        let bgPlan = PermissionRegistry.shared.plan(for: .backgroundService(displayName: "Daemon"), context: ctx)

        #expect(loginPlan.archetype == .openAtLoginToggle)
        #expect(finderPlan.archetype == .finderExtensionToggle(extensionName: "SyncExt"))
        #expect(bgPlan.archetype == .loginItemToggle)
    }

    @Test("Delivers onGranted immediately even if dismissed during auto-dismiss countdown")
    @MainActor
    func deliversOnGrantedImmediatelyOnManualClose() {
        let controller = CompanionPanelController()
        var grantedCount = 0
        controller.startGuidance(
            for: .finderExtension(displayName: "DemoExt"),
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: false,
            onGranted: { grantedCount += 1 }
        )
        controller.completeManually()
        controller.dismiss()
        #expect(grantedCount == 1)
    }

    @Test("Deallocates CompanionPanelController cleanly even without explicit dismiss()")
    @MainActor
    func controllerDeallocatesWithoutExplicitDismiss() {
        weak var weakController: CompanionPanelController?
        do {
            let controller = CompanionPanelController()
            weakController = controller
            controller.startGuidance(
                for: .finderExtension(displayName: "DemoExt"),
                osProfile: .macOS27_3Plus,
                openSystemSettings: false,
                checkLiveStatus: false
            )
            // Intentionally omit `controller.dismiss()` to verify deinit teardown.
        }
        #expect(weakController == nil)
    }

    @Test("Recheck is a no-op for non-auto-verifiable permissions")
    @MainActor
    func recheckDoesNotLockNonAutoVerifiablePermission() {
        let controller = CompanionPanelController()
        controller.startGuidance(
            for: .finderExtension(displayName: "NoProbeExt"),
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        #expect(controller.plan.canAutoVerify == false)
        controller.recheckStatus()
        #expect(controller.sessionState.isFailed == false)
        controller.dismiss()
    }

    @Test("Direct settings surfaces unavailable custom probe instead of polling until timeout")
    @MainActor
    func directSettingsSurfacesUnavailableProbe() async {
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .fullDiskAccess) { _ in
            .unavailable("Simulated probe error")
        }
        let controller = CompanionPanelController(registry: registry)
        controller.startGuidance(
            for: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: true
        )
        for _ in 0..<100 where !controller.sessionState.isFailed {
            try? await Task.sleep(for: .milliseconds(20))
        }
        if case .failed(.systemError(let message)) = controller.sessionState {
            #expect(message == "Simulated probe error")
        } else {
            Issue.record("Expected .failed(.systemError), got \(controller.sessionState)")
        }
        controller.dismiss()
    }

    @Test("Re-entrant onGranted starting a new session is not clobbered by prior auto-dismiss")
    @MainActor
    func reentrantOnGrantedPreservesNextSession() {
        let controller = CompanionPanelController()
        controller.startGuidance(
            for: .finderExtension(displayName: "FirstExt"),
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: false,
            onGranted: {
                controller.startGuidance(
                    for: .finderExtension(displayName: "SecondExt"),
                    osProfile: .macOS27_3Plus,
                    openSystemSettings: false,
                    checkLiveStatus: false
                )
            }
        )
        controller.completeManually()
        #expect(controller.plan.permission == .finderExtension(displayName: "SecondExt"))
        #expect(controller.sessionState.isGranted == false)
        controller.dismiss()
    }

    @Test("Pre-denied nativePromptOnly switches to directSettings fallback even without opening Settings")
    @MainActor
    func preDeniedNativePromptSwitchesToFallback() async {
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .camera) { _ in .denied }
        let controller = CompanionPanelController(registry: registry)
        controller.startGuidance(
            for: .camera,
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: true
        )
        for _ in 0..<100 where controller.plan.flowMode != .directSettings {
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.plan.flowMode == .directSettings)
        #expect(controller.plan.archetype == .nativePrompt(deniedFallback: true))
        controller.dismiss()
    }

    @Test("Matches macOS Simplified Chinese System Settings pane labels")
    func matchesMacOSLocalizedPaneLabels() {
        #expect(GrantStrings.permissionDisplayName(for: .camera, osProfile: .macOS27_3Plus, locale: .zhHans) == "摄像头")
        #expect(GrantStrings.permissionDisplayName(for: .contacts, osProfile: .macOS27_3Plus, locale: .zhHans) == "联系人")
    }

    @Test("Disables auto-verify for external appURL without a custom status probe")
    @MainActor
    func externalAppWithoutProbeDisablesAutoVerify() {
        let externalApp = URL(fileURLWithPath: "/Applications/TextEdit.app")
        let controller = CompanionPanelController(appURL: externalApp)
        var grantedCalled = false
        controller.startGuidance(
            for: .accessibility,
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: true,
            onGranted: { grantedCalled = true }
        )
        #expect(controller.plan.canAutoVerify == false)
        #expect(grantedCalled == false)
        controller.dismiss()
    }

    @Test("Overridden nativePromptOnly plan triggers denied fallback only once")
    @MainActor
    func overriddenNativePromptEntersDeniedFallbackOnce() async {
        final class Counter: @unchecked Sendable {
            private let lock = NSLock()
            var value = 0
            func increment() {
                lock.lock()
                value += 1
                lock.unlock()
            }
        }
        let buildCount = Counter()
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .camera) { _ in .denied }
        registry.register(overrideFor: .camera) { kind, ctx in
            buildCount.increment()
            return GuidancePlan(
                permission: kind,
                osProfile: ctx.osProfile,
                systemPaneTitle: "Custom Camera",
                destination: .privacy(anchor: "Privacy_Camera"),
                flowMode: .nativePromptOnly,
                archetype: .nativePrompt(deniedFallback: false),
                reassuranceNote: nil,
                steps: [
                    GuidanceStep(id: "c1", stepNumber: 1, title: "Step 1", detail: "Detail", stagePhase: 0)
                ],
                supportsAppDrag: false,
                canAutoVerify: true
            )
        }

        let controller = CompanionPanelController(registry: registry)
        controller.startGuidance(
            for: .camera,
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: true
        )
        for _ in 0..<100 where buildCount.value < 2 {
            try? await Task.sleep(for: .milliseconds(20))
        }
        // Wait across multiple poll ticks (0.7s interval) to confirm fallback does not re-enter.
        try? await Task.sleep(for: .milliseconds(1600))
        #expect(buildCount.value == 2)
        controller.dismiss()
    }

    @Test("Clears stale failed banner when recheck transitions nativePromptOnly to denied fallback without opening Settings")
    @MainActor
    func recheckDeniedFallbackClearsStaleFailedState() async {
        final class StatusBox: @unchecked Sendable {
            private let lock = NSLock()
            private var value: PermissionAuthorizationStatus = .unavailable("Target not running")
            func get() -> PermissionAuthorizationStatus {
                lock.lock(); defer { lock.unlock() }
                return value
            }
            func set(_ newValue: PermissionAuthorizationStatus) {
                lock.lock(); defer { lock.unlock() }
                value = newValue
            }
        }
        let box = StatusBox()
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .camera) { _ in box.get() }

        let controller = CompanionPanelController(registry: registry)
        controller.startGuidance(
            for: .camera,
            osProfile: .macOS27_3Plus,
            openSystemSettings: false,
            checkLiveStatus: true
        )
        for _ in 0..<100 where !controller.sessionState.isFailed {
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.sessionState.isFailed == true)

        box.set(.denied)
        controller.recheckStatus()
        for _ in 0..<100 where controller.plan.flowMode != .directSettings {
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.plan.flowMode == .directSettings)
        #expect(controller.sessionState.isFailed == false)
        controller.dismiss()
    }

    @Test("Resolves all 8 languages and regional variants from preferred languages")
    func resolvesPreferredLanguagesAccurately() {
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["en-US"]) == .en)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-Hans-CN"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-CN"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-SG"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-Hant-TW"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-TW"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-HK"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-MO"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["ja-JP"]) == .ja)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["ko-KR"]) == .ko)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["de-AT"]) == .de)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["fr-CA"]) == .fr)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["es-MX"]) == .es)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["nl-NL", "ja-JP"]) == .ja)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["sv-SE"]) == .en)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: []) == .en)
    }

    @Test("Matches official Apple macOS pane labels across all 8 languages")
    func matchesOfficialAppleLabelsAllEightLanguages() {
        let cases: [(GrantLocale, String, String, String, String)] = [
            (.en, "Accessibility", "System & App Protection Override", "Full Disk Access", "Camera"),
            (.zhHans, "辅助功能", "系统与App保护覆盖", "完全磁盘访问权限", "摄像头"),
            (.zhHant, "輔助使用", "覆蓋系統與App防護", "完全取用磁碟", "相機"),
            (.ja, "アクセシビリティ", "システムとアプリの保護の上書き", "フルディスクアクセス", "カメラ"),
            (.ko, "손쉬운 사용", "시스템 및 앱 보호 기능 오버라이드", "전체 디스크 접근 권한", "카메라"),
            (.de, "Bedienungshilfen", "Umgehen von Schutzfunktionen für System und Apps", "Festplattenvollzugriff", "Kamera"),
            (.fr, "Accessibilité", "Ignorer les protections du système et des apps", "Accès complet au disque", "Caméra"),
            (.es, "Accesibilidad", "Anulación de las protecciones del sistema y las apps", "Acceso total al disco", "Cámara")
        ]
        for (locale, axLegacy, ax273, fda, camera) in cases {
            #expect(GrantStrings.accessibilityPaneTitle(for: .macOS13To26, locale: locale) == axLegacy)
            #expect(GrantStrings.accessibilityPaneTitle(for: .macOS27_3Plus, locale: locale) == ax273)
            #expect(GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: .macOS27_3Plus, locale: locale) == fda)
            #expect(GrantStrings.permissionDisplayName(for: .camera, osProfile: .macOS27_3Plus, locale: locale) == camera)
        }
    }

    @Test("Produces non-empty plans and status/failure strings across all 8 concrete locales")
    func allLocalesHaveCompleteCopy() {
        let failures: [GrantFailure] = [
            .settingsWindowNotDetected,
            .permissionDenied,
            .userCancelled,
            .timedOut,
            .requiresAppRestart
        ]
        let statuses: [PermissionAuthorizationStatus] = [
            .granted,
            .notDetermined,
            .denied,
            .requiresApproval,
            .unavailable("test")
        ]

        for language in GrantLanguage.allCases {
            let locale = language.locale
            #expect(!locale.displayName(in: locale).isEmpty)
            for profile in OSProfile.allCases {
                for permission in PermissionKind.standardCatalog {
                    for deniedFallback in [false, true] {
                        let plan = PermissionRegistry.shared.plan(
                            for: permission,
                            context: GuidanceContext(
                                appName: "DemoApp",
                                osProfile: profile,
                                locale: locale,
                                isDeniedFallback: deniedFallback
                            )
                        )
                        #expect(!plan.systemPaneTitle.isEmpty)
                        #expect(!plan.steps.isEmpty)
                        for step in plan.steps {
                            #expect(!step.title.isEmpty)
                            #expect(!step.detail.isEmpty)
                        }
                    }
                }
            }
            for failure in failures {
                #expect(!failure.title(locale: locale).isEmpty)
                #expect(!failure.detail(locale: locale).isEmpty)
            }
            for status in statuses {
                #expect(!status.label(locale: locale).isEmpty)
            }
        }
    }

    @Test("Measures macOS 27.3 Full Disk Access as 3 window-event-driven steps across all 8 locales")
    func fullDiskAccess273HasThreeWindowDrivenSteps() {
        for language in GrantLanguage.allCases {
            let plan = PermissionRegistry.shared.plan(
                for: .fullDiskAccess,
                context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: language.locale)
            )
            #expect(plan.totalSteps == 3)
            #expect(plan.steps.map(\.stepNumber) == [1, 2, 3])
            #expect(plan.steps.map(\.stagePhase) == [0, 1, 2])
            #expect(plan.supportsAppDrag == false)
            #expect(plan.steps[0].detail.contains("DemoApp"))
        }
    }

    @Test("Omits hardcoded macOS 27 version labels from user-facing notes and step details")
    func userFacingCopyOmitsHardcodedMacOS27Versions() {
        for language in GrantLanguage.allCases {
            for profile in OSProfile.allCases {
                for permission in PermissionKind.standardCatalog {
                    let plan = PermissionRegistry.shared.plan(
                        for: permission,
                        context: GuidanceContext(appName: "DemoApp", osProfile: profile, locale: language.locale)
                    )
                    #expect(!(plan.reassuranceNote?.contains("macOS 27") ?? false))
                    for step in plan.steps {
                        #expect(!step.title.contains("macOS 27"))
                        #expect(!step.detail.contains("macOS 27"))
                    }
                }
            }
        }
    }

    @Test("Infers step indices across FDA 27.3, Protection Override, legacy lists, and denied fallbacks")
    func infersStepIndicesByArchetype() {
        let main = CGRect(x: 100, y: 100, width: 715, height: 680)
        let smallSheet = CGRect(x: 150, y: 200, width: 420, height: 300)
        let largeSheet = CGRect(x: 150, y: 120, width: 460, height: 560)

        let fda273 = PermissionRegistry.shared.plan(
            for: .fullDiskAccess,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: nil, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: fda273) == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: fda273) == 0)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: smallSheet, authDialogVisible: false).inferredStepIndex(for: fda273) == 1)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: largeSheet, authDialogVisible: false).inferredStepIndex(for: fda273) == 1)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: fda273) == 2)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: largeSheet, authDialogVisible: true).inferredStepIndex(for: fda273) == 2)

        let ax273 = PermissionRegistry.shared.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: ax273) == 0)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: smallSheet, authDialogVisible: false).inferredStepIndex(for: ax273) == 1)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: largeSheet, authDialogVisible: false).inferredStepIndex(for: ax273) == 2)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: largeSheet, authDialogVisible: true).inferredStepIndex(for: ax273) == 3)

        // Empty steps must return nil; short protectionOverride273 plans must clamp to max index.
        let emptyPlan = GuidancePlan(
            permission: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            systemPaneTitle: "Full Disk Access",
            destination: .privacy(anchor: "Privacy_AllFiles"),
            archetype: .fullDiskAccess(supportsDrag: false),
            reassuranceNote: nil,
            steps: [],
            supportsAppDrag: false
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: emptyPlan) == nil)

        let shortAXPlan = GuidancePlan(
            permission: .accessibility,
            osProfile: .macOS27_3Plus,
            systemPaneTitle: "Override",
            destination: .privacy(anchor: "Privacy_Accessibility"),
            archetype: .protectionOverride273(scope: .overrideSystemProtection),
            reassuranceNote: nil,
            steps: Array(ax273.steps.prefix(2)),
            supportsAppDrag: false
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: largeSheet, authDialogVisible: true).inferredStepIndex(for: shortAXPlan) == 1)

        // Legacy 3-step Accessibility (.legacyListAdd) jumps to final step on auth dialog.
        let legacyAX = PermissionRegistry.shared.plan(
            for: .accessibility,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS13To26, locale: .en)
        )
        #expect(legacyAX.steps.count == 3)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: legacyAX) == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: legacyAX) == 2)

        let legacyFDA = PermissionRegistry.shared.plan(
            for: .fullDiskAccess,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS13To26, locale: .en)
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: legacyFDA) == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: legacyFDA) == legacyFDA.steps.count - 1)

        let appMgmt = PermissionRegistry.shared.plan(
            for: .appManagement,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en)
        )
        #expect(appMgmt.steps.count == 2)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredStepIndex(for: appMgmt) == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: appMgmt) == nil)

        let deniedCamera = PermissionRegistry.shared.plan(
            for: .camera,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: true).inferredStepIndex(for: deniedCamera) == nil)
    }

    @Test("Resets inferred step dedup on nil and debounces downward transitions at 60fps")
    @MainActor
    func applyInferredStepResetsAndDebounces() {
        let controller = CompanionPanelController()

        // Legacy 3-step Accessibility: auth -> nil -> manual back -> auth must re-trigger jump to step 2.
        controller.startGuidance(
            for: .accessibility,
            osProfile: .macOS13To26,
            locale: .en,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        controller.applyInferredStep(2)
        #expect(controller.activeStepIndex == 2)
        controller.applyInferredStep(nil)
        controller.selectStep(0)
        #expect(controller.activeStepIndex == 0)
        controller.applyInferredStep(2)
        #expect(controller.activeStepIndex == 2)

        // macOS 27.3 FDA: forward jump is immediate; downward jump requires sustained ticks.
        controller.startGuidance(
            for: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            locale: .en,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        controller.applyInferredStep(0)
        controller.applyInferredStep(2)
        #expect(controller.activeStepIndex == 2)

        // Clearing pending downward ticks (e.g., when main window vanishes) must NOT reset lastInferredStepIndex.
        for _ in 0..<89 {
            controller.applyInferredStep(0)
        }
        #expect(controller.activeStepIndex == 2)
        controller.clearPendingDownwardStep()
        controller.applyInferredStep(0)
        #expect(controller.activeStepIndex == 2)

        for _ in 0..<89 {
            controller.applyInferredStep(0)
        }
        #expect(controller.activeStepIndex == 0)

        controller.dismiss()
    }

    @Test("Failure copy does not reference removed Reopen Settings or Recheck buttons")
    func failureCopyMatchesMinimalUI() {
        let forbidden = [
            "Reopen Settings", "Recheck",
            "重新打开设置", "重新检查",
            "重新打開設定", "重新檢查",
            "設定を再度開く", "再確認",
            "설정 다시 열기", "다시 확인",
            "Einstellungen erneut öffnen", "Erneut prüfen",
            "Rouvrir les Réglages", "Revérifier",
            "Volver a abrir Ajustes", "Comprobar de nuevo"
        ]
        for language in GrantLanguage.allCases {
            let locale = language.locale
            let windowMissing = GrantFailure.settingsWindowNotDetected.detail(locale: locale)
            let timedOut = GrantFailure.timedOut.detail(locale: locale)
            for phrase in forbidden {
                #expect(!windowMissing.contains(phrase))
                #expect(!timedOut.contains(phrase))
            }
        }
    }

    @Test("Recovers from a hung custom status probe via single-poll watchdog timeout")
    @MainActor
    func singlePollWatchdogRecoversFromHungProbe() async {
        final class AttemptCounter: @unchecked Sendable {
            private let lock = NSLock()
            private var count = 0
            func next() -> Int {
                lock.lock(); defer { lock.unlock() }
                count += 1
                return count
            }
        }
        let counter = AttemptCounter()
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .fullDiskAccess) { _ in
            let n = counter.next()
            if n == 1 {
                return .notDetermined
            }
            if n == 2 {
                try? await Task.sleep(for: .seconds(10))
                return .notDetermined
            }
            return .granted
        }

        let controller = CompanionPanelController(registry: registry)
        controller.singlePollTimeout = .milliseconds(80)
        controller.startGuidance(
            for: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            locale: .en,
            openSystemSettings: false,
            checkLiveStatus: true
        )
        for _ in 0..<150 {
            if controller.sessionState.isGranted {
                break
            }
            try? await Task.sleep(for: .milliseconds(25))
        }
        #expect(controller.sessionState.isGranted)
        controller.dismiss()
    }

    @Test("Measures companion panel height synchronously on first frame and updates dynamically")
    @MainActor
    func companionPanelMeasuresFullContentHeight() {
        let controller = CompanionPanelController()
        controller.startGuidance(
            for: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        // Synchronous first-frame assertion: must never flash at the 320pt fallback.
        let fdaFrame = controller.currentPanelFrame
        #expect(fdaFrame != nil)
        #expect(fdaFrame?.width == CompanionPanelController.defaultPanelWidth)
        #expect((fdaFrame?.height ?? 0) >= 450)
        #expect(controller.currentHostingSizingOptions == [])

        // Switching to a shorter 2-step nativePromptOnly plan must shrink cleanly.
        controller.startGuidance(
            for: .camera,
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        let cameraFrame = controller.currentPanelFrame
        #expect(cameraFrame != nil)
        #expect(cameraFrame?.width == CompanionPanelController.defaultPanelWidth)
        #expect((cameraFrame?.height ?? 0) >= 360)
        #expect((cameraFrame?.height ?? .greatestFiniteMagnitude) < (fdaFrame?.height ?? 0))
        #expect(controller.currentHostingSizingOptions == [])

        // Switching to the 4-step macOS 27.3 Accessibility plan with reassuranceNote must grow back.
        controller.startGuidance(
            for: .accessibility,
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        let axFrame = controller.currentPanelFrame
        #expect(axFrame != nil)
        #expect(axFrame?.width == CompanionPanelController.defaultPanelWidth)
        #expect((axFrame?.height ?? 0) > (cameraFrame?.height ?? 0))
        #expect(controller.currentHostingSizingOptions == [])

        controller.dismiss()
        #expect(controller.currentPanelFrame == nil)
        #expect(controller.currentHostingSizingOptions == nil)
    }

    @Test("Resizes existing hosting controller in place across expand and shrink state transitions")
    @MainActor
    func companionPanelResizesInPlaceOnStateChange() async {
        final class StatusBox: @unchecked Sendable {
            private let lock = NSLock()
            private var value: PermissionAuthorizationStatus = .notDetermined
            func get() -> PermissionAuthorizationStatus {
                lock.lock(); defer { lock.unlock() }
                return value
            }
            func set(_ newValue: PermissionAuthorizationStatus) {
                lock.lock(); defer { lock.unlock() }
                value = newValue
            }
        }
        let box = StatusBox()
        let registry = PermissionRegistry()
        registry.register(statusProbeFor: .fullDiskAccess) { _ in box.get() }

        let controller = CompanionPanelController(registry: registry)
        controller.startGuidance(
            for: .fullDiskAccess,
            osProfile: .macOS27_3Plus,
            locale: .zhHans,
            openSystemSettings: false,
            checkLiveStatus: false
        )
        let initialHostID = controller.currentHostingControllerID
        let baselineHeight = controller.currentPanelFrame?.height ?? 0
        #expect(initialHostID != nil)
        #expect(baselineHeight >= 450)
        #expect(controller.currentHostingSizingOptions == [])

        // Transition the SAME session & NSHostingController into `.failed` (adds failure error banner detail).
        box.set(.unavailable("Simulated failure requiring expanded error banner and footer buttons"))
        controller.recheckStatus()
        for _ in 0..<100 {
            if controller.sessionState.isFailed,
               (controller.currentPanelFrame?.height ?? 0) > baselineHeight + 20 {
                break
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        let expandedHeight = controller.currentPanelFrame?.height ?? 0
        #expect(controller.sessionState.isFailed)
        #expect(expandedHeight > baselineHeight + 20)
        #expect(controller.currentHostingControllerID == initialHostID)
        #expect(controller.currentHostingSizingOptions == [])

        // Grant the SAME session & NSHostingController (replaces failure banner with granted state, shrinks).
        box.set(.granted)
        controller.recheckStatus()
        for _ in 0..<100 {
            if controller.sessionState.isGranted,
               (controller.currentPanelFrame?.height ?? .greatestFiniteMagnitude) < expandedHeight - 20 {
                break
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        #expect(controller.sessionState.isGranted)
        #expect((controller.currentPanelFrame?.height ?? .greatestFiniteMagnitude) < expandedHeight - 20)
        #expect(controller.currentHostingControllerID == initialHostID)
        #expect(controller.currentHostingSizingOptions == [])

        controller.dismiss()
        #expect(controller.currentHostingControllerID == nil)
        #expect(controller.currentHostingSizingOptions == nil)
    }

    @Test("Aligns denied-fallback copy with actual stage controls")
    func deniedFallbackCopyMatchesControls() {
        let autoPlan = PermissionRegistry.shared.plan(
            for: .automation(targetBundleIdentifier: "com.apple.finder", targetAppName: "Finder"),
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(autoPlan.steps[1].title.contains("Finder"))
        #expect(autoPlan.steps[1].detail.contains("Finder"))

        let notifPlan = PermissionRegistry.shared.plan(
            for: .notifications,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans, isDeniedFallback: true)
        )
        #expect(notifPlan.steps[0].title.contains("DemoApp"))
        #expect(notifPlan.steps[1].title.contains("允许通知"))

        let calPlan = PermissionRegistry.shared.plan(
            for: .calendars,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(calPlan.steps[1].title.contains("Full Access"))
        #expect(calPlan.steps[1].detail.contains("relaunch"))

        let remPlan = PermissionRegistry.shared.plan(
            for: .reminders,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(remPlan.steps[1].title.contains("Turn on"))
        #expect(remPlan.steps[1].detail.contains("reopen"))
    }
}
