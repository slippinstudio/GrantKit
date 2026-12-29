import AppKit
import Combine
import Foundation
import ServiceManagement
import SwiftUI

/// Observable view state owned by `CompanionPanelController` so `NSHostingView`
/// never retains the controller directly (breaking the panel -> hostingView -> controller cycle).
@MainActor
final class CompanionPanelState: ObservableObject {
    @Published var plan: GuidancePlan
    @Published var sessionState: GrantSessionState = .idle
    @Published var activeStepIndex: Int = 0
    @Published var locale: GrantLocale

    init(plan: GuidancePlan, locale: GrantLocale) {
        self.plan = plan
        self.locale = locale
    }
}

/// Drives a side-docked, non-activating companion panel that tracks System Settings
/// smoothly at 60fps and automatically advances steps as macOS sheets and auth dialogs appear.
@MainActor
public final class CompanionPanelController: ObservableObject {
    public var plan: GuidancePlan { state.plan }
    public var sessionState: GrantSessionState { state.sessionState }
    public var activeStepIndex: Int { state.activeStepIndex }
    public var locale: GrantLocale { state.locale }

    public let appURL: URL
    public let appIcon: NSImage
    public let appName: String
    public let registry: PermissionRegistry

    private var isGuidingCurrentProcess: Bool {
        appURL.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
    }

    private let state: CompanionPanelState
    private var stateForwardingCancellable: AnyCancellable?
    private nonisolated(unsafe) var panel: NonActivatingCompanionPanel?
    private nonisolated(unsafe) var trackingTimer: Timer?
    private nonisolated(unsafe) var pollTimer: Timer?
    private var guidanceTask: Task<Void, Never>?
    private var recheckTask: Task<Void, Never>?
    private var activePollTask: Task<Void, Never>?
    private var autoDismissTask: Task<Void, Never>?
    private var sessionID: UInt64 = 0
    private var activePollToken: UInt64 = 0
    private var activeProtectionScope: GrantProtectionScope = .overrideSystemProtection
    private var activeTargetBundleIdentifiers: [String] = []
    private var userDidManuallyMovePanel = false
    private var isProgrammaticMove = false
    private var lastInferredStepIndex: Int?
    private var pendingDownwardStepIndex: Int?
    private var pendingDownwardStepTickCount = 0
    private var lastPromptStepIndex: Int?
    private var settingsMissingTickCount = 0
    private var promptFallbackTickCount = 0
    private var sawPermissionAlert = false
    private var settingsWasOpenAtStart = false
    private var hasOpenedSettings = false
    private var hasSeenSettingsWindow = false
    private var isNativePromptInFlight = false
    private var didEnterDeniedFallback = false
    private var didNavigatePromptThenSettings = false
    private var isOpeningSettings = false
    private var promptRequestSentAt: ContinuousClock.Instant?
    private var ignoredAlertWindowNumbers: Set<Int> = []
    private var lastAnchoredTargetFrame: CGRect?
    private var lastAnchoredVerticalAlignment: VerticalDockAlignment = .top
    private var lastAnchoredDockGap: CGFloat = 12
    private var isPollingActive = false
    private var isPollInFlight = false
    private var pollInFlightStartedAt: ContinuousClock.Instant?
    var singlePollTimeout: Duration = .seconds(15)
    private nonisolated(unsafe) var didMoveObserver: NSObjectProtocol?
    private nonisolated(unsafe) var didBecomeActiveObserver: NSObjectProtocol?
    private var shouldCheckLiveStatus = true
    private var onGranted: (() -> Void)?
    private nonisolated(unsafe) var hostingController: NSHostingController<CompanionPanelHostView>?

    var currentPanelFrame: CGRect? { panel?.frame }
    var currentHostingSizingOptions: NSHostingSizingOptions? { hostingController?.sizingOptions }
    var currentHostingControllerID: ObjectIdentifier? { hostingController.map(ObjectIdentifier.init) }

    public static let defaultPanelWidth: CGFloat = 356

    /// Creates a companion panel controller.
    ///
    /// Note: macOS public TCC / Login Item APIs only inspect and prompt the current process (`Bundle.main`).
    /// When a different `appURL` is passed, GrantKit skips `requestAccess` to avoid mutating or prompting
    /// the wrong process and relies on your registered custom status probe and manual Settings guidance.
    public init(
        appURL: URL = Bundle.main.bundleURL,
        locale: GrantLocale = .system,
        registry: PermissionRegistry = .shared
    ) {
        self.appURL = appURL
        self.registry = registry
        self.appIcon = NSWorkspace.shared.icon(forFile: appURL.path)
        self.appName = FileManager.default.displayName(atPath: appURL.path)
            .replacingOccurrences(of: ".app", with: "")
        let initialContext = GuidanceContext(appName: self.appName, osProfile: .detect(), locale: locale)
        let initialPlan = registry.plan(for: .accessibility, context: initialContext)
        self.state = CompanionPanelState(plan: initialPlan, locale: locale)
        self.stateForwardingCancellable = state.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    deinit {
        guidanceTask?.cancel()
        recheckTask?.cancel()
        activePollTask?.cancel()
        autoDismissTask?.cancel()

        // Transfer teardown references strictly to the main thread without keeping strong
        // AppKit locals on a background `deinit` stack frame.
        let panelToClose = panel
        let controllerToRelease = hostingController
        let tracking = trackingTimer
        let poll = pollTimer
        let moveObserver = didMoveObserver
        let activeObserver = didBecomeActiveObserver
        panel = nil
        hostingController = nil
        trackingTimer = nil
        pollTimer = nil
        didMoveObserver = nil
        didBecomeActiveObserver = nil

        if Thread.isMainThread {
            MainActor.assumeIsolated {
                tracking?.invalidate()
                poll?.invalidate()
                if let moveObserver {
                    NotificationCenter.default.removeObserver(moveObserver)
                }
                if let activeObserver {
                    NotificationCenter.default.removeObserver(activeObserver)
                }
                panelToClose?.contentView = nil
                panelToClose?.orderOut(nil)
                _ = controllerToRelease
            }
        } else {
            let panelBox = panelToClose.map(MainThreadBox.init)
            let controllerBox = controllerToRelease.map(MainThreadBox.init)
            let trackingBox = tracking.map(MainThreadBox.init)
            let pollBox = poll.map(MainThreadBox.init)
            if let moveObserver {
                NotificationCenter.default.removeObserver(moveObserver)
            }
            if let activeObserver {
                NotificationCenter.default.removeObserver(activeObserver)
            }
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    trackingBox?.take().invalidate()
                    pollBox?.take().invalidate()
                    let panel = panelBox?.take()
                    panel?.contentView = nil
                    panel?.orderOut(nil)
                    _ = controllerBox?.take()
                }
            }
        }
    }

    public func startGuidance(
        for permission: PermissionKind,
        osProfile: OSProfile = .detect(),
        locale: GrantLocale? = nil,
        protectionScope: GrantProtectionScope = .overrideSystemProtection,
        targetBundleIdentifiers: [String] = [],
        openSystemSettings: Bool = true,
        checkLiveStatus: Bool = true,
        onGranted: (() -> Void)? = nil
    ) {
        cancelInFlightTasks()
        stopAllTimersAndObservers()
        sessionID &+= 1
        let currentSessionID = sessionID

        let resolvedLocale = locale ?? state.locale
        state.locale = resolvedLocale
        let isCurrentProcess = isGuidingCurrentProcess
        let registryRef = registry
        let hasCustomProbe = registryRef.statusProbe(for: permission) != nil
        let effectiveCheckLiveStatus = checkLiveStatus && (isCurrentProcess || hasCustomProbe)

        self.onGranted = onGranted
        self.activeProtectionScope = protectionScope
        self.activeTargetBundleIdentifiers = targetBundleIdentifiers
        self.shouldCheckLiveStatus = effectiveCheckLiveStatus
        self.isOpeningSettings = openSystemSettings
        self.userDidManuallyMovePanel = false
        self.lastInferredStepIndex = nil
        self.pendingDownwardStepIndex = nil
        self.pendingDownwardStepTickCount = 0
        self.lastPromptStepIndex = nil
        self.settingsMissingTickCount = 0
        self.promptFallbackTickCount = 0
        self.sawPermissionAlert = false
        self.settingsWasOpenAtStart = SystemSettingsWindowTracker.settingsWindowFrame() != nil
        self.hasOpenedSettings = false
        self.hasSeenSettingsWindow = settingsWasOpenAtStart
        self.isNativePromptInFlight = false
        self.didEnterDeniedFallback = false
        self.didNavigatePromptThenSettings = false
        self.promptRequestSentAt = nil
        self.ignoredAlertWindowNumbers = SystemSettingsWindowTracker.currentAlertWindowNumbers()
        self.lastAnchoredTargetFrame = nil
        self.lastAnchoredVerticalAlignment = .top
        self.lastAnchoredDockGap = 12
        state.activeStepIndex = 0

        let context = GuidanceContext(
            appName: appName,
            osProfile: osProfile,
            locale: resolvedLocale,
            protectionScope: protectionScope
        )
        let rawPlan = registryRef.plan(for: permission, context: context)
        let resolvedPlan = (!isCurrentProcess && !hasCustomProbe && rawPlan.canAutoVerify)
            ? GuidancePlan(
                permission: rawPlan.permission,
                osProfile: rawPlan.osProfile,
                systemPaneTitle: rawPlan.systemPaneTitle,
                destination: rawPlan.destination,
                flowMode: rawPlan.flowMode,
                archetype: rawPlan.archetype,
                reassuranceNote: rawPlan.reassuranceNote,
                steps: rawPlan.steps,
                supportsAppDrag: rawPlan.supportsAppDrag,
                appDragPresentation: rawPlan.appDragPresentation,
                canAutoVerify: false
            )
            : rawPlan
        let canAutoVerify = resolvedPlan.canAutoVerify
        let flowMode = resolvedPlan.flowMode

        state.plan = resolvedPlan
        state.sessionState = .preparing(
            statusText: GrantStrings.text(
                locale: resolvedLocale,
                en: "Preparing guide and System Settings…",
                zhHans: "正在准备引导与系统设置…",
                zhHant: "正在準備引導與系統設定…",
                ja: "ガイドとシステム設定を準備中…",
                ko: "안내 및 시스템 설정 준비 중…",
                de: "Anleitung und Systemeinstellungen vorbereiten …",
                fr: "Préparation du guide et des Réglages Système…",
                es: "Preparando guía y Ajustes del Sistema…"
            )
        )

        showPanel()
        startWindowTracking()

        if openSystemSettings {
            guidanceTask = Task { @MainActor [weak self] in
                if effectiveCheckLiveStatus {
                    let preStatus = await PermissionChecker.status(
                        for: permission,
                        protectionScope: protectionScope,
                        targetBundleIdentifiers: targetBundleIdentifiers,
                        locale: resolvedLocale,
                        registry: registryRef
                    )
                    guard !Task.isCancelled,
                          let controller = self,
                          controller.sessionID == currentSessionID,
                          !controller.state.sessionState.isGranted else { return }

                    if preStatus.isGranted {
                        controller.handleGranted(for: currentSessionID)
                        return
                    }
                    if case .unavailable(let reason) = preStatus, canAutoVerify {
                        controller.stopPolling()
                        controller.state.sessionState = .failed(.systemError(reason))
                        controller.resizePanelToFitContent()
                        return
                    }
                    if preStatus == .denied && flowMode == .nativePromptOnly {
                        controller.transitionToDeniedFallback(
                            for: permission,
                            osProfile: osProfile,
                            locale: resolvedLocale,
                            protectionScope: protectionScope,
                            shouldOpenSettings: true
                        )
                        return
                    }
                }

                guard !Task.isCancelled,
                      self?.sessionID == currentSessionID,
                      self?.state.sessionState.isGranted == false else { return }

                switch flowMode {
                case .nativePromptOnly:
                    if !isCurrentProcess {
                        // A separate app bundle cannot trigger a native prompt from this process,
                        // so route straight to its System Settings pane.
                        guard let controller = self,
                              controller.sessionID == currentSessionID,
                              !controller.state.sessionState.isGranted else { return }
                        controller.transitionToDeniedFallback(
                            for: permission,
                            osProfile: osProfile,
                            locale: resolvedLocale,
                            protectionScope: protectionScope,
                            shouldOpenSettings: true
                        )
                        return
                    }
                    // Native Allow/Don't Allow prompts never open System Settings unless denied.
                    if let controller = self {
                        controller.transitionToGuiding(settingsVisible: false)
                        guard effectiveCheckLiveStatus else { return }
                        controller.startPollingIfSupported()
                        controller.promptRequestSentAt = ContinuousClock.now
                        controller.isNativePromptInFlight = true
                    } else {
                        return
                    }
                    defer {
                        if let controller = self, controller.sessionID == currentSessionID {
                            controller.isNativePromptInFlight = false
                        }
                    }
                    let result = await PermissionChecker.requestAccess(
                        for: permission,
                        protectionScope: protectionScope,
                        targetBundleIdentifiers: targetBundleIdentifiers,
                        locale: resolvedLocale,
                        registry: registryRef
                    )
                    guard !Task.isCancelled,
                          let controller = self,
                          controller.sessionID == currentSessionID,
                          !controller.state.sessionState.isGranted else { return }
                    switch result {
                    case .granted:
                        controller.handleGranted(for: currentSessionID)
                    case .denied:
                        controller.transitionToDeniedFallback(
                            for: permission,
                            osProfile: osProfile,
                            locale: resolvedLocale,
                            protectionScope: protectionScope,
                            shouldOpenSettings: true
                        )
                    case .unavailable(let reason):
                        controller.stopPolling()
                        controller.state.sessionState = .failed(.systemError(reason))
                        controller.resizePanelToFitContent()
                    case .notDetermined, .requiresApproval:
                        break
                    }

                case .promptThenSettings:
                    if !isCurrentProcess || !effectiveCheckLiveStatus {
                        // No native alert will be triggered for an external app or non-live preview;
                        // go straight to System Settings guidance instead of stalling forever.
                        guard let controller = self,
                              controller.sessionID == currentSessionID,
                              !controller.state.sessionState.isGranted else { return }
                        let targetStep = min(1, max(controller.state.plan.totalSteps - 1, 0))
                        controller.didNavigatePromptThenSettings = true
                        controller.lastPromptStepIndex = targetStep
                        controller.selectStep(targetStep)
                        controller.openSettings()
                        if !controller.state.sessionState.isFailed {
                            controller.transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
                        }
                        if effectiveCheckLiveStatus {
                            controller.startPollingIfSupported()
                        }
                        return
                    }

                    // Do NOT open System Settings simultaneously; macOS shows its own alert first.
                    if let controller = self {
                        controller.transitionToGuiding(settingsVisible: false)
                        controller.startPollingIfSupported()
                        controller.promptRequestSentAt = ContinuousClock.now
                    } else {
                        return
                    }
                    let result = await PermissionChecker.requestAccess(
                        for: permission,
                        protectionScope: protectionScope,
                        targetBundleIdentifiers: targetBundleIdentifiers,
                        locale: resolvedLocale,
                        registry: registryRef
                    )
                    guard !Task.isCancelled,
                          let controller = self,
                          controller.sessionID == currentSessionID,
                          !controller.state.sessionState.isGranted else { return }
                    if result.isGranted {
                        controller.handleGranted(for: currentSessionID)
                    }

                case .directSettings:
                    if effectiveCheckLiveStatus && isCurrentProcess {
                        // Seed macOS 27.3 "Recently Requested" before opening System Settings.
                        let result = await PermissionChecker.requestAccess(
                            for: permission,
                            protectionScope: protectionScope,
                            targetBundleIdentifiers: targetBundleIdentifiers,
                            locale: resolvedLocale,
                            registry: registryRef
                        )
                        guard !Task.isCancelled,
                              let controller = self,
                              controller.sessionID == currentSessionID,
                              !controller.state.sessionState.isGranted else { return }
                        if result.isGranted {
                            controller.handleGranted(for: currentSessionID)
                            return
                        }
                        if case .unavailable(let reason) = result, canAutoVerify {
                            controller.stopPolling()
                            controller.state.sessionState = .failed(.systemError(reason))
                            controller.resizePanelToFitContent()
                            return
                        }
                    }
                    guard !Task.isCancelled,
                          let controller = self,
                          controller.sessionID == currentSessionID,
                          !controller.state.sessionState.isGranted else { return }
                    controller.openSettings()
                    if !controller.state.sessionState.isFailed {
                        controller.transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
                    }
                    if effectiveCheckLiveStatus {
                        controller.startPollingIfSupported()
                    }
                }
            }
        } else {
            transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
            if effectiveCheckLiveStatus {
                guidanceTask = Task { @MainActor [weak self] in
                    let preStatus = await PermissionChecker.status(
                        for: permission,
                        protectionScope: protectionScope,
                        targetBundleIdentifiers: targetBundleIdentifiers,
                        locale: resolvedLocale,
                        registry: registryRef
                    )
                    guard !Task.isCancelled,
                          let controller = self,
                          controller.sessionID == currentSessionID,
                          !controller.state.sessionState.isGranted else { return }
                    if preStatus.isGranted {
                        controller.handleGranted(for: currentSessionID)
                        return
                    }
                    if case .unavailable(let reason) = preStatus, canAutoVerify {
                        controller.stopPolling()
                        controller.state.sessionState = .failed(.systemError(reason))
                        controller.resizePanelToFitContent()
                        return
                    }
                    if preStatus == .denied && flowMode == .nativePromptOnly {
                        controller.transitionToDeniedFallback(
                            for: permission,
                            osProfile: osProfile,
                            locale: resolvedLocale,
                            protectionScope: protectionScope,
                            shouldOpenSettings: false
                        )
                        return
                    }
                    controller.startPollingIfSupported()
                }
            }
        }
    }

    public func openSettings() {
        let opened: Bool
        switch state.plan.destination {
        case .loginItems:
            SMAppService.openSystemSettingsLoginItems()
            opened = true
        case .notifications:
            if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
                opened = NSWorkspace.shared.open(url)
            } else {
                opened = false
            }
        case .url(let url):
            opened = NSWorkspace.shared.open(url)
        }

        if !opened {
            state.sessionState = .failed(
                .systemError(
                    GrantStrings.text(
                        locale: state.locale,
                        en: "Could not open System Settings automatically. Please open System Settings and navigate to \(state.plan.systemPaneTitle).",
                        zhHans: "无法打开系统设置对应页面，请手动打开「系统设置」前往「\(state.plan.systemPaneTitle)」。",
                        zhHant: "無法自動開啟系統設定，請手動開啟「系統設定」並前往「\(state.plan.systemPaneTitle)」。",
                        ja: "システム設定を自動で開けませんでした。システム設定から「\(state.plan.systemPaneTitle)」を開いてください。",
                        ko: "시스템 설정을 자동으로 열 수 없습니다. 시스템 설정에서 ‘\(state.plan.systemPaneTitle)’(으)로 이동하세요.",
                        de: "Systemeinstellungen konnten nicht geöffnet werden. Öffne manuell „\(state.plan.systemPaneTitle)“.",
                        fr: "Impossible d’ouvrir les Réglages Système. Ouvrez-les manuellement puis allez dans « \(state.plan.systemPaneTitle) ».",
                        es: "No se pudo abrir Ajustes del Sistema. Ábrelo manualmente y ve a «\(state.plan.systemPaneTitle)»."
                    )
                )
            )
            resizePanelToFitContent()
            return
        }

        hasOpenedSettings = true
        if state.plan.flowMode == .promptThenSettings {
            didNavigatePromptThenSettings = true
        }
        userDidManuallyMovePanel = false
        settingsMissingTickCount = 0
        if state.sessionState.isFailed {
            transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
        }
        if shouldCheckLiveStatus && !isPollingActive {
            startPollingIfSupported()
        }
        repositionPanelIfNeeded(force: true)
    }

    public func recheckStatus() {
        guard state.plan.canAutoVerify else { return }
        recheckTask?.cancel()
        let currentSessionID = sessionID
        let targetPermission = state.plan.permission
        let targetScope = activeProtectionScope
        let targetBundleIDs = activeTargetBundleIdentifiers
        let registryRef = registry
        let flowMode = state.plan.flowMode
        let isCurrentProcess = isGuidingCurrentProcess
        let currentProfile = state.plan.osProfile
        let currentLocale = state.locale
        let shouldOpenOnDenied = isOpeningSettings

        recheckTask = Task { @MainActor [weak self] in
            if !isCurrentProcess && registryRef.statusProbe(for: targetPermission) == nil {
                return
            }
            let current = await PermissionChecker.status(
                for: targetPermission,
                protectionScope: targetScope,
                targetBundleIdentifiers: targetBundleIDs,
                locale: currentLocale,
                registry: registryRef
            )
            guard !Task.isCancelled,
                  let controller = self,
                  controller.sessionID == currentSessionID,
                  !controller.state.sessionState.isGranted else { return }

            if current.isGranted {
                controller.handleGranted(for: currentSessionID)
                return
            }

            if current == .denied && flowMode == .nativePromptOnly {
                controller.transitionToDeniedFallback(
                    for: targetPermission,
                    osProfile: currentProfile,
                    locale: currentLocale,
                    protectionScope: targetScope,
                    shouldOpenSettings: shouldOpenOnDenied
                )
                return
            }

            // Allow users who just launched a closed Automation target app to re-trigger the
            // first-time system consent dialog directly from Recheck.
            if flowMode == .nativePromptOnly && current == .notDetermined && isCurrentProcess {
                controller.transitionToGuiding(settingsVisible: false)
                controller.startPollingIfSupported()
                controller.isNativePromptInFlight = true
                defer {
                    if let controller = self, controller.sessionID == currentSessionID {
                        controller.isNativePromptInFlight = false
                    }
                }
                let requested = await PermissionChecker.requestAccess(
                    for: targetPermission,
                    protectionScope: targetScope,
                    targetBundleIdentifiers: targetBundleIDs,
                    locale: currentLocale,
                    registry: registryRef
                )
                guard !Task.isCancelled,
                      let controller = self,
                      controller.sessionID == currentSessionID,
                      !controller.state.sessionState.isGranted else { return }
                switch requested {
                case .granted:
                    controller.handleGranted(for: currentSessionID)
                case .denied:
                    controller.transitionToDeniedFallback(
                        for: targetPermission,
                        osProfile: currentProfile,
                        locale: currentLocale,
                        protectionScope: targetScope,
                        shouldOpenSettings: shouldOpenOnDenied
                    )
                case .unavailable(let reason):
                    controller.stopPolling()
                    controller.state.sessionState = .failed(.systemError(reason))
                    controller.resizePanelToFitContent()
                case .notDetermined, .requiresApproval:
                    break
                }
                return
            }

            if case .unavailable(let reason) = current {
                controller.stopPolling()
                controller.state.sessionState = .failed(.systemError(reason))
                controller.resizePanelToFitContent()
            } else {
                controller.state.sessionState = .failed(.permissionDenied)
                controller.resizePanelToFitContent()
            }
        }
    }

    /// Marks a non-auto-verifiable permission step (e.g., Finder Extension or Background Service
    /// without a custom status probe) as completed by the user.
    public func completeManually() {
        handleGranted(for: sessionID)
    }

    public func selectStep(_ index: Int) {
        guard state.plan.steps.indices.contains(index) else { return }
        state.activeStepIndex = index
        if case .guiding(_, let total, let visible, _) = state.sessionState {
            state.sessionState = .guiding(
                currentStep: index + 1,
                totalSteps: total,
                settingsVisible: visible,
                statusMessage: state.plan.steps[index].title
            )
        }
        if state.plan.flowMode == .promptThenSettings {
            resizePanelToFitContent()
        }
    }

    public func notifyPreferredSizeChanged() {
        resizePanelToFitContent()
    }

    public func dismiss() {
        sessionID &+= 1
        cancelInFlightTasks()
        stopAllTimersAndObservers()
        onGranted = nil
        activeProtectionScope = .overrideSystemProtection
        activeTargetBundleIdentifiers = []
        hasOpenedSettings = false
        hasSeenSettingsWindow = false
        isNativePromptInFlight = false
        didEnterDeniedFallback = false
        lastInferredStepIndex = nil
        pendingDownwardStepIndex = nil
        pendingDownwardStepTickCount = 0
        lastAnchoredTargetFrame = nil
        panel?.contentView = nil
        panel?.orderOut(nil)
        panel = nil
        hostingController = nil
        state.sessionState = .idle
    }

    private func cancelInFlightTasks() {
        guidanceTask?.cancel()
        guidanceTask = nil
        recheckTask?.cancel()
        recheckTask = nil
        activePollTask?.cancel()
        activePollTask = nil
        autoDismissTask?.cancel()
        autoDismissTask = nil
    }

    private func transitionToDeniedFallback(
        for permission: PermissionKind,
        osProfile: OSProfile,
        locale: GrantLocale,
        protectionScope: GrantProtectionScope,
        shouldOpenSettings: Bool
    ) {
        // Ensure denied-fallback navigation runs at most once per session even if a custom
        // registry override ignores `isDeniedFallback` and keeps returning `.nativePromptOnly`.
        guard !didEnterDeniedFallback else { return }
        didEnterDeniedFallback = true

        let deniedContext = GuidanceContext(
            appName: appName,
            osProfile: osProfile,
            locale: locale,
            protectionScope: protectionScope,
            isDeniedFallback: true
        )
        let rawPlan = registry.plan(for: permission, context: deniedContext)
        let hasCustomProbe = registry.statusProbe(for: permission) != nil
        state.plan = (!isGuidingCurrentProcess && !hasCustomProbe && rawPlan.canAutoVerify)
            ? GuidancePlan(
                permission: rawPlan.permission,
                osProfile: rawPlan.osProfile,
                systemPaneTitle: rawPlan.systemPaneTitle,
                destination: rawPlan.destination,
                flowMode: rawPlan.flowMode,
                archetype: rawPlan.archetype,
                reassuranceNote: rawPlan.reassuranceNote,
                steps: rawPlan.steps,
                supportsAppDrag: rawPlan.supportsAppDrag,
                appDragPresentation: rawPlan.appDragPresentation,
                canAutoVerify: false
            )
            : rawPlan
        state.activeStepIndex = 0
        if shouldOpenSettings {
            openSettings()
            if !state.sessionState.isFailed {
                transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
            }
        } else {
            // Clear any prior `.failed` banner when switching into denied-fallback guidance directly.
            transitionToGuiding(settingsVisible: SystemSettingsWindowTracker.settingsWindowFrame() != nil)
        }
        if shouldCheckLiveStatus && !isPollingActive {
            startPollingIfSupported()
        }
    }

    private func transitionToGuiding(settingsVisible: Bool) {
        let step = min(state.activeStepIndex + 1, max(state.plan.totalSteps, 1))
        let message = state.plan.steps.indices.contains(state.activeStepIndex)
            ? state.plan.steps[state.activeStepIndex].title
            : state.plan.systemPaneTitle
        state.sessionState = .guiding(
            currentStep: step,
            totalSteps: state.plan.totalSteps,
            settingsVisible: settingsVisible,
            statusMessage: message
        )
        resizePanelToFitContent()
    }

    private func handleGranted(for expectedSessionID: UInt64) {
        guard sessionID == expectedSessionID, !state.sessionState.isGranted else { return }
        stopPolling()
        guidanceTask?.cancel()
        guidanceTask = nil
        recheckTask?.cancel()
        recheckTask = nil
        state.sessionState = .granted(
            statusText: GrantStrings.text(
                locale: state.locale,
                en: "Authorized! Closing automatically",
                zhHans: "已成功授权，即将自动关闭",
                zhHant: "已成功授權，即將自動關閉",
                ja: "許可されました。自動で閉じます",
                ko: "허용되었습니다. 자동으로 닫힙니다",
                de: "Erlaubt! Wird automatisch geschlossen",
                fr: "Autorisé ! Fermeture automatique",
                es: "¡Permitido! Se cerrará automáticamente"
            )
        )
        resizePanelToFitContent()
        // Deliver the callback immediately so closing the panel during the 1.8s celebration
        // countdown never drops the host app's grant notification.
        let callback = onGranted
        onGranted = nil
        callback?()

        // Guard after the callback in case the host re-entrantly dismissed or started a new session.
        guard sessionID == expectedSessionID, state.sessionState.isGranted else { return }
        autoDismissTask?.cancel()
        autoDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled, let self, self.sessionID == expectedSessionID else { return }
            self.dismiss()
        }
    }

    private func showPanel() {
        let hostView = CompanionPanelHostView(
            state: state,
            appURL: appURL,
            appIcon: appIcon,
            appName: appName,
            onSelectStep: { [weak self] in self?.selectStep($0) },
            onReopenSettings: { [weak self] in self?.openSettings() },
            onRecheck: { [weak self] in self?.recheckStatus() },
            onManualComplete: { [weak self] in self?.completeManually() },
            onClose: { [weak self] in self?.dismiss() },
            onPreferredSizeChanged: { [weak self] in self?.notifyPreferredSizeChanged() },
            onContentHeightChanged: { [weak self] _ in self?.resizePanelToFitContent() }
        )
        let controller = NSHostingController(rootView: hostView)
        // Disable automatic intrinsic-content-size constraints so GPU animations inside SwiftUI
        // never invalidate or jump the borderless NSPanel geometry. Measure explicitly via
        // `sizeThatFits(in:)` instead of mutating `sizingOptions` or caching stale heights.
        controller.sizingOptions = []
        controller.view.translatesAutoresizingMaskIntoConstraints = true
        controller.view.autoresizingMask = [.width, .height]

        let initialSize = measuredSize(for: controller)
        controller.view.frame = CGRect(origin: .zero, size: initialSize)

        if let existing = panel {
            existing.contentView = controller.view
            hostingController = controller
            ensureDidMoveObserver(for: existing)
            repositionPanelIfNeeded(force: true, preferredSize: initialSize)
            existing.orderFrontRegardless()
            return
        }

        let newPanel = NonActivatingCompanionPanel(
            contentRect: CGRect(origin: .zero, size: initialSize),
            styleMask: [.borderless, .nonactivatingPanel, .utilityWindow],
            backing: .buffered,
            defer: false
        )
        newPanel.isFloatingPanel = true
        newPanel.hidesOnDeactivate = false
        newPanel.level = .floating
        newPanel.backgroundColor = .clear
        newPanel.isOpaque = false
        newPanel.hasShadow = true
        newPanel.isMovableByWindowBackground = true
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        newPanel.contentView = controller.view

        panel = newPanel
        hostingController = controller
        ensureDidMoveObserver(for: newPanel)
        repositionPanelIfNeeded(force: true, preferredSize: initialSize)
        newPanel.orderFrontRegardless()
    }

    private func ensureDidMoveObserver(for targetPanel: NSPanel) {
        guard didMoveObserver == nil else { return }
        // Evaluate synchronously on the main queue so `isProgrammaticMove` is still true
        // during `panel.setFrame(...)` / `panel.setFrameOrigin(...)`.
        didMoveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: targetPanel,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.isProgrammaticMove else { return }
                guard NSEvent.pressedMouseButtons != 0 else { return }
                self.userDidManuallyMovePanel = true
            }
        }
    }

    private func measuredSize(for controller: NSHostingController<CompanionPanelHostView>? = nil) -> CGSize {
        guard let activeController = controller ?? hostingController else {
            return CGSize(width: Self.defaultPanelWidth, height: 480)
        }
        let fitted = activeController.sizeThatFits(
            in: CGSize(width: Self.defaultPanelWidth, height: CGFloat.greatestFiniteMagnitude)
        )
        let height = fitted.height.isFinite ? ceil(fitted.height) : 480
        return CGSize(width: Self.defaultPanelWidth, height: max(height, 320))
    }

    private func resizePanelToFitContent() {
        guard let panel else { return }
        DispatchQueue.main.async { [weak self, weak panel] in
            guard let self, let panel, self.panel === panel else { return }
            let targetSize = self.measuredSize()
            guard abs(panel.frame.height - targetSize.height) > 1 || abs(panel.frame.width - targetSize.width) > 1 else {
                return
            }
            if !self.userDidManuallyMovePanel {
                if let anchoredFrame = self.lastAnchoredTargetFrame {
                    let origin = SystemSettingsWindowTracker.dockedOrigin(
                        panelSize: targetSize,
                        settingsFrame: anchoredFrame,
                        gap: self.lastAnchoredDockGap,
                        verticalAlignment: self.lastAnchoredVerticalAlignment
                    )
                    self.applyFrame(CGRect(origin: origin, size: targetSize), to: panel)
                    return
                }
                if self.state.plan.flowMode == .directSettings,
                   let settingsFrame = SystemSettingsWindowTracker.settingsWindowFrame() {
                    let origin = SystemSettingsWindowTracker.dockedOrigin(
                        panelSize: targetSize,
                        settingsFrame: settingsFrame
                    )
                    self.applyFrame(CGRect(origin: origin, size: targetSize), to: panel)
                    return
                }
            }
            let newOrigin = CGPoint(x: panel.frame.origin.x, y: panel.frame.maxY - targetSize.height)
            self.applyFrame(CGRect(origin: newOrigin, size: targetSize), to: panel)
        }
    }

    private func startWindowTracking() {
        trackingTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.trackSettingsWindow()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        trackingTimer = timer
    }

    private var missingSettingsThresholdTicks: Int {
        // Give cold-launching System Settings extra grace time before flagging it missing.
        (!settingsWasOpenAtStart && !hasSeenSettingsWindow) ? 240 : 90
    }

    private func markSettingsVisibleIfNeeded() {
        switch state.sessionState {
        case .failed(.settingsWindowNotDetected):
            transitionToGuiding(settingsVisible: true)
        case .guiding(let current, let total, false, let message):
            state.sessionState = .guiding(
                currentStep: current,
                totalSteps: total,
                settingsVisible: true,
                statusMessage: message
            )
        default:
            break
        }
    }

    private func trackSettingsWindow() {
        let snapshot = SystemSettingsWindowTracker.inspectSettingsFlow(
            ignoringAlertWindowNumbers: ignoredAlertWindowNumbers
        )
        if snapshot.mainWindowFrame != nil {
            hasSeenSettingsWindow = true
        }

        // Choose the active anchor target:
        // - For `.nativePromptOnly`: dock beside the system alert when visible.
        // - For `.promptThenSettings`: dock beside the yellow-lock alert on step 1,
        //   then seamlessly transition to System Settings and advance to step 2.
        // - For `.directSettings`: dock beside System Settings and track sheets/Touch ID.
        let targetFrame: CGRect?
        let verticalAlignment: VerticalDockAlignment
        var dockGap: CGFloat = 12
        switch state.plan.flowMode {
        case .nativePromptOnly:
            if let alertFrame = snapshot.permissionAlertFrame {
                targetFrame = alertFrame
                verticalAlignment = .center
                // Tall UserNotificationCenter alerts include ~40pt invisible drop-shadow margins in CG bounds.
                dockGap = alertFrame.height > 200 ? -28 : 6
                if lastPromptStepIndex != 1 && state.plan.steps.count > 1 {
                    lastPromptStepIndex = 1
                    selectStep(1)
                }
            } else {
                targetFrame = snapshot.mainWindowFrame
                verticalAlignment = .top
            }

        case .promptThenSettings:
            if let alertFrame = snapshot.permissionAlertFrame {
                sawPermissionAlert = true
                promptFallbackTickCount = 0
                settingsMissingTickCount = 0
                targetFrame = alertFrame
                verticalAlignment = .center
                dockGap = alertFrame.height > 200 ? -28 : 6
                if lastPromptStepIndex != 0 {
                    lastPromptStepIndex = 0
                    selectStep(0)
                }
            } else {
                if sawPermissionAlert && !didNavigatePromptThenSettings, let mainFrame = snapshot.mainWindowFrame {
                    didNavigatePromptThenSettings = true
                    hasOpenedSettings = true
                    promptFallbackTickCount = 0
                    settingsMissingTickCount = 0
                    lastPromptStepIndex = min(1, max(state.plan.totalSteps - 1, 0))
                    selectStep(min(1, max(state.plan.totalSteps - 1, 0)))
                    if settingsWasOpenAtStart {
                        // System Settings may still be showing a previous pane if the user clicked Deny.
                        openSettings()
                        return
                    }
                    markSettingsVisibleIfNeeded()
                    targetFrame = mainFrame
                    verticalAlignment = .top
                } else {
                    let elapsedEnough: Bool = {
                        guard let sentAt = promptRequestSentAt else { return false }
                        return sentAt.duration(to: .now) >= .milliseconds(1500)
                    }()
                    if isOpeningSettings && shouldCheckLiveStatus && elapsedEnough && !didNavigatePromptThenSettings && !state.sessionState.isGranted {
                        promptFallbackTickCount += 1
                        let thresholdTicks = sawPermissionAlert ? 12 : 27
                        if promptFallbackTickCount >= thresholdTicks {
                            didNavigatePromptThenSettings = true
                            promptFallbackTickCount = 0
                            lastPromptStepIndex = min(1, max(state.plan.totalSteps - 1, 0))
                            selectStep(min(1, max(state.plan.totalSteps - 1, 0)))
                            openSettings()
                            return
                        }
                    }
                    if didNavigatePromptThenSettings {
                        if let mainFrame = snapshot.mainWindowFrame {
                            settingsMissingTickCount = 0
                            markSettingsVisibleIfNeeded()
                            targetFrame = mainFrame
                            verticalAlignment = .top
                            if lastPromptStepIndex != 1 && state.plan.steps.count > 1 {
                                lastPromptStepIndex = 1
                                selectStep(1)
                            }
                        } else {
                            if isOpeningSettings && hasOpenedSettings, case .guiding = state.sessionState {
                                settingsMissingTickCount += 1
                                if settingsMissingTickCount >= missingSettingsThresholdTicks {
                                    lastAnchoredTargetFrame = nil
                                    state.sessionState = .failed(.settingsWindowNotDetected)
                                    resizePanelToFitContent()
                                }
                            }
                            return
                        }
                    } else {
                        targetFrame = nil
                        verticalAlignment = .top
                    }
                }
            }

        case .directSettings:
            targetFrame = snapshot.mainWindowFrame
            verticalAlignment = .top
            if snapshot.mainWindowFrame == nil {
                clearPendingDownwardStep()
                if isOpeningSettings && hasOpenedSettings, case .guiding = state.sessionState {
                    settingsMissingTickCount += 1
                    if settingsMissingTickCount >= missingSettingsThresholdTicks {
                        lastAnchoredTargetFrame = nil
                        state.sessionState = .failed(.settingsWindowNotDetected)
                        resizePanelToFitContent()
                    }
                }
                return
            }
            settingsMissingTickCount = 0
            markSettingsVisibleIfNeeded()
            if (isOpeningSettings || hasOpenedSettings || shouldCheckLiveStatus) && !state.sessionState.isGranted {
                applyInferredStep(snapshot.inferredStepIndex(for: state.plan))
            }
        }

        lastAnchoredTargetFrame = targetFrame
        lastAnchoredVerticalAlignment = verticalAlignment
        lastAnchoredDockGap = dockGap

        guard let targetFrame, !userDidManuallyMovePanel, let panel else { return }
        let targetOrigin = SystemSettingsWindowTracker.dockedOrigin(
            panelSize: panel.frame.size,
            settingsFrame: targetFrame,
            gap: dockGap,
            verticalAlignment: verticalAlignment
        )
        if abs(panel.frame.origin.x - targetOrigin.x) > 0.5 || abs(panel.frame.origin.y - targetOrigin.y) > 0.5 {
            applyOrigin(targetOrigin, to: panel)
        }
    }

    func clearPendingDownwardStep() {
        pendingDownwardStepIndex = nil
        pendingDownwardStepTickCount = 0
    }

    func applyInferredStep(_ inferred: Int?) {
        guard let inferred else {
            lastInferredStepIndex = nil
            pendingDownwardStepIndex = nil
            pendingDownwardStepTickCount = 0
            return
        }
        guard state.plan.steps.indices.contains(inferred) else { return }
        guard let previous = lastInferredStepIndex else {
            lastInferredStepIndex = inferred
            pendingDownwardStepIndex = nil
            pendingDownwardStepTickCount = 0
            selectStep(inferred)
            return
        }
        if inferred == previous {
            pendingDownwardStepIndex = nil
            pendingDownwardStepTickCount = 0
            return
        }
        if inferred > previous {
            pendingDownwardStepIndex = nil
            pendingDownwardStepTickCount = 0
            lastInferredStepIndex = inferred
            selectStep(inferred)
            return
        }
        // Debounce downward transitions at 60fps so brief sheet swaps or post-Touch ID
        // handoffs (before the 0.7s poll detects `.granted`) never flash back to Step 1.
        let thresholdTicks = previous == state.plan.steps.count - 1 ? 90 : 45
        if pendingDownwardStepIndex == inferred {
            pendingDownwardStepTickCount += 1
        } else {
            pendingDownwardStepIndex = inferred
            pendingDownwardStepTickCount = 1
        }
        if pendingDownwardStepTickCount >= thresholdTicks {
            pendingDownwardStepIndex = nil
            pendingDownwardStepTickCount = 0
            lastInferredStepIndex = inferred
            selectStep(inferred)
        }
    }

    private func repositionPanelIfNeeded(force: Bool = false, preferredSize: CGSize? = nil) {
        guard let panel else { return }
        let targetSize = preferredSize ?? measuredSize()

        if let settingsFrame = SystemSettingsWindowTracker.settingsWindowFrame(), (!userDidManuallyMovePanel || force) {
            lastAnchoredTargetFrame = settingsFrame
            lastAnchoredVerticalAlignment = .top
            lastAnchoredDockGap = 12
            let origin = SystemSettingsWindowTracker.dockedOrigin(
                panelSize: targetSize,
                settingsFrame: settingsFrame
            )
            applyFrame(CGRect(origin: origin, size: targetSize), to: panel)
        } else if force, let visible = NSScreen.main?.visibleFrame {
            let origin = CGPoint(
                x: visible.maxX - targetSize.width - 28,
                y: visible.midY - targetSize.height / 2
            )
            applyFrame(CGRect(origin: origin, size: targetSize), to: panel)
        } else if force {
            applyFrame(CGRect(origin: panel.frame.origin, size: targetSize), to: panel)
        }
    }

    private func applyOrigin(_ origin: CGPoint, to panel: NSPanel) {
        isProgrammaticMove = true
        defer { isProgrammaticMove = false }
        panel.setFrameOrigin(origin)
    }

    private func applyFrame(_ frame: CGRect, to panel: NSPanel) {
        isProgrammaticMove = true
        defer { isProgrammaticMove = false }
        panel.setFrame(frame, display: true)
        panel.invalidateShadow()
    }

    private func startPollingIfSupported() {
        guard state.plan.canAutoVerify else {
            stopPolling()
            return
        }
        startPolling()
    }

    private func startPolling() {
        stopPolling()
        isPollingActive = true
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.triggerPollOnce()
            }
        }

        didBecomeActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.triggerPollOnce()
            }
        }
    }

    private func triggerPollOnce() {
        guard isPollingActive, !state.sessionState.isGranted, state.plan.canAutoVerify else {
            return
        }
        if isPollInFlight {
            if let startedAt = pollInFlightStartedAt, startedAt.duration(to: .now) >= singlePollTimeout {
                activePollToken &+= 1
                activePollTask?.cancel()
                activePollTask = nil
                isPollInFlight = false
                pollInFlightStartedAt = nil
            } else {
                return
            }
        }

        isPollInFlight = true
        pollInFlightStartedAt = .now
        activePollToken &+= 1
        let pollToken = activePollToken
        let currentSessionID = sessionID
        let targetPermission = state.plan.permission
        let targetScope = activeProtectionScope
        let targetBundleIDs = activeTargetBundleIdentifiers
        let currentProfile = state.plan.osProfile
        let currentLocale = state.locale
        let isCurrentProcess = isGuidingCurrentProcess
        let registryRef = registry

        activePollTask = Task { @MainActor [weak self] in
            defer {
                if let controller = self,
                   controller.sessionID == currentSessionID,
                   controller.activePollToken == pollToken {
                    controller.isPollInFlight = false
                    controller.pollInFlightStartedAt = nil
                    controller.activePollTask = nil
                }
            }
            if !isCurrentProcess && registryRef.statusProbe(for: targetPermission) == nil {
                if let controller = self,
                   controller.sessionID == currentSessionID,
                   controller.activePollToken == pollToken {
                    controller.stopPolling()
                }
                return
            }
            let current = await PermissionChecker.status(
                for: targetPermission,
                protectionScope: targetScope,
                targetBundleIdentifiers: targetBundleIDs,
                locale: currentLocale,
                registry: registryRef
            )
            guard !Task.isCancelled,
                  let controller = self,
                  controller.isPollingActive,
                  controller.sessionID == currentSessionID,
                  controller.activePollToken == pollToken,
                  !controller.state.sessionState.isGranted else { return }

            if current.isGranted {
                controller.handleGranted(for: currentSessionID)
            } else if current == .denied && controller.state.plan.flowMode == .nativePromptOnly && !controller.isNativePromptInFlight && !controller.didEnterDeniedFallback {
                controller.transitionToDeniedFallback(
                    for: targetPermission,
                    osProfile: currentProfile,
                    locale: currentLocale,
                    protectionScope: targetScope,
                    shouldOpenSettings: controller.isOpeningSettings
                )
            } else if case .unavailable(let reason) = current {
                controller.stopPolling()
                controller.state.sessionState = .failed(.systemError(reason))
                controller.resizePanelToFitContent()
            }
        }
    }

    private func stopPolling() {
        isPollingActive = false
        activePollToken &+= 1
        activePollTask?.cancel()
        activePollTask = nil
        isPollInFlight = false
        pollInFlightStartedAt = nil
        pollTimer?.invalidate()
        pollTimer = nil
        if let didBecomeActiveObserver {
            NotificationCenter.default.removeObserver(didBecomeActiveObserver)
            self.didBecomeActiveObserver = nil
        }
    }

    private func stopAllTimersAndObservers() {
        stopPolling()
        trackingTimer?.invalidate()
        trackingTimer = nil
        if let didMoveObserver {
            NotificationCenter.default.removeObserver(didMoveObserver)
            self.didMoveObserver = nil
        }
    }
}

private struct MainThreadBox<T: AnyObject>: @unchecked Sendable {
    private let unmanaged: Unmanaged<T>

    init(_ object: T) {
        self.unmanaged = Unmanaged.passRetained(object)
    }

    func take() -> T {
        unmanaged.takeRetainedValue()
    }
}

private final class NonActivatingCompanionPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private struct CompanionContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        if next > 0 {
            value = next
        }
    }
}

private struct CompanionPanelHostView: View {
    @ObservedObject var state: CompanionPanelState
    let appURL: URL
    let appIcon: NSImage
    let appName: String
    let onSelectStep: (Int) -> Void
    let onReopenSettings: () -> Void
    let onRecheck: () -> Void
    let onManualComplete: () -> Void
    let onClose: () -> Void
    let onPreferredSizeChanged: () -> Void
    let onContentHeightChanged: (CGFloat) -> Void

    var body: some View {
        CompanionGuideView(
            plan: state.plan,
            sessionState: state.sessionState,
            activeStepIndex: state.activeStepIndex,
            locale: state.locale,
            appURL: appURL,
            appIcon: appIcon,
            appName: appName,
            onSelectStep: onSelectStep,
            onReopenSettings: onReopenSettings,
            onRecheck: onRecheck,
            onManualComplete: onManualComplete,
            onClose: onClose,
            onPreferredSizeChanged: onPreferredSizeChanged
        )
        .background(
            GeometryReader { proxy in
                Color.clear
                    .preference(key: CompanionContentHeightKey.self, value: proxy.size.height)
            }
        )
        .onPreferenceChange(CompanionContentHeightKey.self) { height in
            guard height > 0 else { return }
            MainActor.assumeIsolated {
                onContentHeightChanged(height)
            }
        }
    }
}
