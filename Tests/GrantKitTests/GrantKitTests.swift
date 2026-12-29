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
}
