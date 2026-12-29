import Foundation
import Testing
@testable import GrantKit

extension GrantKitTests {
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
}
