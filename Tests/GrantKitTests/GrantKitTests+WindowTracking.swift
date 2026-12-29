import Foundation
import Testing
@testable import GrantKit

extension GrantKitTests {
    @Test("Infers all 4 macOS 27.3 Protection Override step indices from window snapshots")
    func infersProtectionOverrideSteps() {
        let main = CGRect(x: 100, y: 100, width: 700, height: 600)
        #expect(SettingsFlowSnapshot(mainWindowFrame: nil, sheetFrame: nil, authDialogVisible: false).inferredProtectionOverrideStepIndex == nil)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: nil, authDialogVisible: false).inferredProtectionOverrideStepIndex == 0)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 200, width: 420, height: 300), authDialogVisible: false).inferredProtectionOverrideStepIndex == 1)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 120, width: 460, height: 560), authDialogVisible: false).inferredProtectionOverrideStepIndex == 2)
        #expect(SettingsFlowSnapshot(mainWindowFrame: main, sheetFrame: CGRect(x: 150, y: 120, width: 460, height: 560), authDialogVisible: true).inferredProtectionOverrideStepIndex == 3)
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
}
