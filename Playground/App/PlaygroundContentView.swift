import AppKit
import GrantKit
import SwiftUI

enum PreviewStateMode: String, CaseIterable, Identifiable {
    case live = "Guiding"
    case granted = "Granted"
    case settingsMissing = "Settings Missing"
    case denied = "Denied"
    case timedOut = "Timed Out"

    var id: String { rawValue }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

struct PlaygroundContentView: View {
    @StateObject private var companion = CompanionPanelController()
    @State private var selectedPermission: PermissionKind = .accessibility
    @State private var simulatedOS: OSProfile = .detect()
    @State private var selectedLocale: GrantLocale = .zhHans
    @State private var protectionScope: GrantProtectionScope = .overrideSystemProtection
    @State private var targetBundleIDInput: String = "com.apple.finder"
    @State private var previewStateMode: PreviewStateMode = .live
    @State private var appearanceMode: AppearanceMode = .system
    @State private var previewStepIndex: Int = 0
    @State private var statuses: [String: PermissionAuthorizationStatus] = [:]
    @State private var resetFeedbackMessage: String?

    private let appIcon: NSImage = NSWorkspace.shared.icon(forFile: Bundle.main.bundleURL.path)
    private let appName: String = FileManager.default.displayName(atPath: Bundle.main.bundleURL.path)
        .replacingOccurrences(of: ".app", with: "")

    private var activePlan: GuidancePlan {
        PermissionRegistry.shared.plan(
            for: selectedPermission,
            context: GuidanceContext(
                appName: appName,
                osProfile: simulatedOS,
                locale: selectedLocale,
                protectionScope: protectionScope,
                isDeniedFallback: previewStateMode == .denied
            )
        )
    }

    private var activePreviewState: GrantSessionState {
        let total = activePlan.totalSteps
        let step = min(previewStepIndex + 1, max(total, 1))
        switch previewStateMode {
        case .live:
            return .guiding(
                currentStep: step,
                totalSteps: total,
                settingsVisible: true,
                statusMessage: activePlan.steps.indices.contains(previewStepIndex)
                    ? activePlan.steps[previewStepIndex].title
                    : activePlan.systemPaneTitle
            )
        case .granted:
            return .granted(
                statusText: GrantStrings.text(
                    locale: selectedLocale,
                    zh: "已成功授权，即将自动关闭",
                    en: "Authorized! Closing automatically"
                )
            )
        case .settingsMissing:
            return .failed(.settingsWindowNotDetected)
        case .denied:
            return .failed(.permissionDenied)
        case .timedOut:
            return .failed(.timedOut)
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(
                get: { selectedPermission },
                set: { newValue in
                    if let newValue {
                        selectedPermission = newValue
                        previewStepIndex = 0
                    }
                }
            )) {
                ForEach(PermissionCategory.allCases) { category in
                    Section(category.title(locale: selectedLocale)) {
                        let items = PermissionKind.standardCatalog.filter { $0.category == category }
                        ForEach(items) { permission in
                            HStack(spacing: 8) {
                                Image(systemName: permission.systemImage)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 18)
                                Text(GrantStrings.permissionDisplayName(
                                    for: permission,
                                    osProfile: simulatedOS,
                                    locale: selectedLocale
                                ))
                                .lineLimit(1)
                                Spacer()
                                statusDot(for: permission)
                            }
                            .tag(permission)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.visible)
            .navigationSplitViewColumnWidth(min: 248, ideal: 276)
            .toolbar {
                ToolbarItem {
                    Button {
                        Task { await refreshAllStatuses() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .help("Refresh all public permission statuses")
                }
            }
        } detail: {
            VStack(spacing: 0) {
                controlsBar
                Divider()
                ScrollView(.vertical) {
                    HStack(alignment: .top, spacing: 24) {
                        actionColumn
                        Spacer(minLength: 12)
                        previewColumn
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                .background(Color(nsColor: .windowBackgroundColor))
            }
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    #if DEBUG
                    Button {
                        resetDebugTCC()
                    } label: {
                        Label(
                            GrantStrings.text(locale: selectedLocale, zh: "重置权限", en: "Reset TCC"),
                            systemImage: "arrow.counterclockwise.circle"
                        )
                    }
                    .help("Debug only: run tccutil reset All for GrantKitPlayground")
                    #endif

                    Button {
                        startRealGuidance()
                    } label: {
                        Label(
                            GrantStrings.text(locale: selectedLocale, zh: "开始", en: "Start"),
                            systemImage: "play.fill"
                        )
                    }
                    .buttonStyle(.borderedProminent)
                    .help(GrantStrings.text(
                        locale: selectedLocale,
                        zh: "打开系统设置并启动侧边引导面板",
                        en: "Open System Settings and launch the side-docked guide"
                    ))
                }
            }
        }
        .preferredColorScheme(appearanceMode.colorScheme)
        .task {
            await refreshAllStatuses()
        }
        .onDisappear {
            companion.dismiss()
        }
    }

    private var parsedTargetBundleIDs: [String] {
        targetBundleIDInput
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func startRealGuidance() {
        companion.startGuidance(
            for: selectedPermission,
            osProfile: OSProfile.detect(),
            locale: selectedLocale,
            protectionScope: protectionScope,
            targetBundleIdentifiers: parsedTargetBundleIDs,
            openSystemSettings: true,
            checkLiveStatus: true,
            onGranted: {
                Task { await refreshAllStatuses() }
            }
        )
    }

    private var controlsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                Picker("OS", selection: $simulatedOS) {
                    ForEach(OSProfile.allCases) { profile in
                        Text(profile.displayName(locale: selectedLocale)).tag(profile)
                    }
                }
                .fixedSize()
                .onChange(of: simulatedOS) { _ in previewStepIndex = 0 }

                Picker("Language", selection: $selectedLocale) {
                    ForEach(GrantLocale.allCases) { locale in
                        Text(locale.displayName).tag(locale)
                    }
                }
                .fixedSize()

                Picker("State", selection: $previewStateMode) {
                    ForEach(PreviewStateMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .fixedSize()

                Picker("Theme", selection: $appearanceMode) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .fixedSize()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .background(.bar)
    }

    private var actionColumn: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(GrantStrings.permissionDisplayName(
                    for: selectedPermission,
                    osProfile: simulatedOS,
                    locale: selectedLocale
                ))
                .font(.title2.bold())

                let status = statuses[selectedPermission.id] ?? .notDetermined
                Label(
                    status.label(locale: selectedLocale),
                    systemImage: status.isGranted ? "checkmark.seal.fill" : "clock.badge.exclamationmark"
                )
                .font(.subheadline.weight(.medium))
                .foregroundStyle(status.isGranted ? .green : .orange)
            }

            if selectedPermission == .accessibility && simulatedOS == .macOS27_3Plus {
                GroupBox("macOS 27.3 Scope") {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Scope", selection: $protectionScope) {
                            ForEach(GrantProtectionScope.allCases) { scope in
                                Text(scope.displayName(locale: selectedLocale)).tag(scope)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .onChange(of: protectionScope) { _ in
                            Task { await refreshAllStatuses() }
                        }

                        if protectionScope == .selectSpecificApps {
                            TextField("com.apple.finder, com.apple.Safari", text: $targetBundleIDInput)
                                .textFieldStyle(.roundedBorder)
                                .font(.caption.monospaced())
                                .onSubmit {
                                    Task { await refreshAllStatuses() }
                                }
                        }
                    }
                    .padding(6)
                }
            }

            GroupBox("Side-Docked Companion Actions") {
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        startRealGuidance()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                zh: "开始授权并弹出侧边引导",
                                en: "Start Guidance in Settings"
                            ),
                            systemImage: "play.fill"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        companion.startGuidance(
                            for: selectedPermission,
                            osProfile: simulatedOS,
                            locale: selectedLocale,
                            protectionScope: protectionScope,
                            openSystemSettings: false,
                            checkLiveStatus: false
                        )
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                zh: "仅弹出浮动引导预览",
                                en: "Float Panel Preview Only"
                            ),
                            systemImage: "sidebar.right"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    Button {
                        companion.dismiss()
                    } label: {
                        Label(
                            GrantStrings.text(
                                locale: selectedLocale,
                                zh: "关闭浮动面板",
                                en: "Dismiss Floating Panel"
                            ),
                            systemImage: "xmark.circle"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(8)
            }

            GroupBox("Runtime Info") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Detected Host OS: \(OSProfile.detect().displayName(locale: selectedLocale))")
                    Text("App Path: \(Bundle.main.bundleURL.path)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                    Text("Steps: \(activePlan.totalSteps) · Drag Enabled: \(activePlan.supportsAppDrag ? "Yes" : "No")")
                        .foregroundStyle(.secondary)
                    if let resetFeedbackMessage {
                        Text(resetFeedbackMessage)
                            .font(.caption.monospaced())
                            .foregroundStyle(resetFeedbackMessage.hasPrefix("✓") ? .green : .orange)
                            .textSelection(.enabled)
                    }
                }
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(6)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: 420)
    }

    private var previewColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Live Side-Panel Preview")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            CompanionGuideView(
                plan: activePlan,
                sessionState: activePreviewState,
                activeStepIndex: min(previewStepIndex, max(activePlan.totalSteps - 1, 0)),
                locale: selectedLocale,
                appURL: Bundle.main.bundleURL,
                appIcon: appIcon,
                appName: appName,
                onSelectStep: { index in
                    previewStepIndex = index
                },
                onReopenSettings: {
                    startRealGuidance()
                },
                onRecheck: {
                    Task { await refreshAllStatuses() }
                },
                onClose: {
                    previewStateMode = .live
                    previewStepIndex = 0
                }
            )
            .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
        }
    }

    private func statusDot(for permission: PermissionKind) -> some View {
        let status = statuses[permission.id] ?? .notDetermined
        let color: Color = {
            switch status {
            case .granted: .green
            case .denied: .red
            case .requiresApproval: .orange
            case .notDetermined: .secondary.opacity(0.45)
            case .unavailable: .gray.opacity(0.35)
            }
        }()
        return Circle()
            .fill(color)
            .frame(width: 8, height: 8)
    }

    private func refreshAllStatuses() async {
        let bundleIDs = parsedTargetBundleIDs
        for permission in PermissionKind.standardCatalog {
            statuses[permission.id] = await PermissionChecker.status(
                for: permission,
                protectionScope: protectionScope,
                targetBundleIdentifiers: bundleIDs
            )
        }
    }

    #if DEBUG
    /// Debug-only helper to clear GrantKitPlayground's TCC entries so first-time prompts can be re-tested.
    private func resetDebugTCC() {
        companion.dismiss()
        let bundleID = Bundle.main.bundleIdentifier ?? "studio.slippindylan.GrantKitPlayground"
        let bundlePath = Bundle.main.bundleURL.path

        Task {
            let message = await Task.detached(priority: .userInitiated) {
                Self.runDebugTCCReset(bundleID: bundleID, bundlePath: bundlePath)
            }.value
            resetFeedbackMessage = message
            await refreshAllStatuses()
        }
    }

    private nonisolated static func runDebugTCCReset(bundleID: String, bundlePath: String) -> String {
        // Ensure LaunchServices knows about the current app bundle before calling `tccutil`.
        let lsregisterPath = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
        let register = Process()
        let registerPipe = Pipe()
        register.executableURL = URL(fileURLWithPath: lsregisterPath)
        register.arguments = ["-f", bundlePath]
        register.standardOutput = registerPipe
        register.standardError = registerPipe

        do {
            try register.run()
            let registerData = registerPipe.fileHandleForReading.readDataToEndOfFile()
            register.waitUntilExit()
            if register.terminationStatus != 0 {
                let output = String(data: registerData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return "✗ lsregister exit \(register.terminationStatus): \(output)"
            }
        } catch {
            return "✗ Failed to run lsregister: \(error.localizedDescription)"
        }

        let process = Process()
        let outputPipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        process.arguments = ["reset", "All", bundleID]
        process.standardOutput = outputPipe
        process.standardError = outputPipe

        do {
            try process.run()
            let data = outputPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let output = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if process.terminationStatus == 0 {
                return "✓ \(output.isEmpty ? "TCC reset succeeded" : output)"
            } else {
                return "✗ tccutil exit \(process.terminationStatus): \(output)"
            }
        } catch {
            return "✗ Failed to run tccutil: \(error.localizedDescription)"
        }
    }
    #endif
}
