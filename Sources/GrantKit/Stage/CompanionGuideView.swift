import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Reusable side-docked guide card with fixed internal geometry so stepping through
/// instructions never causes vertical jitter or clipping.
public struct CompanionGuideView: View {
    public let plan: GuidancePlan
    public let sessionState: GrantSessionState
    public let activeStepIndex: Int
    public let locale: GrantLocale
    public let appURL: URL
    public let appIcon: NSImage
    public let appName: String
    public let onSelectStep: (Int) -> Void
    public let onReopenSettings: () -> Void
    public let onRecheck: () -> Void
    public let onManualComplete: (() -> Void)?
    public let onClose: () -> Void
    public let onPreferredSizeChanged: (() -> Void)?
    @State private var isDraggingApp: Bool = false
    @State private var isDragFallbackExpanded: Bool = false

    public init(
        plan: GuidancePlan,
        sessionState: GrantSessionState,
        activeStepIndex: Int,
        locale: GrantLocale,
        appURL: URL,
        appIcon: NSImage,
        appName: String,
        onSelectStep: @escaping (Int) -> Void,
        onReopenSettings: @escaping () -> Void,
        onRecheck: @escaping () -> Void,
        onManualComplete: (() -> Void)? = nil,
        onClose: @escaping () -> Void,
        onPreferredSizeChanged: (() -> Void)? = nil
    ) {
        self.plan = plan
        self.sessionState = sessionState
        self.activeStepIndex = activeStepIndex
        self.locale = locale
        self.appURL = appURL
        self.appIcon = appIcon
        self.appName = appName
        self.onSelectStep = onSelectStep
        self.onReopenSettings = onReopenSettings
        self.onRecheck = onRecheck
        self.onManualComplete = onManualComplete
        self.onClose = onClose
        self.onPreferredSizeChanged = onPreferredSizeChanged
    }

    private var currentStep: GuidanceStep? {
        guard plan.steps.indices.contains(activeStepIndex) else { return nil }
        return plan.steps[activeStepIndex]
    }

    private var currentPhase: Int {
        currentStep?.stagePhase ?? 0
    }

    private var isFirstStep: Bool {
        activeStepIndex <= 0
    }

    private var isLastStep: Bool {
        activeStepIndex >= max(plan.totalSteps - 1, 0)
    }

    private var stepCounterText: String {
        let total = max(plan.totalSteps, 1)
        let current = min(activeStepIndex + 1, total)
        return GrantStrings.text(
            locale: locale,
            zh: "第 \(current) / \(total) 步",
            en: "Step \(current) / \(total)"
        )
    }

    private var shouldShowDragSection: Bool {
        guard plan.appDragPresentation != .none && !sessionState.isGranted else { return false }
        if plan.flowMode == .promptThenSettings {
            return activeStepIndex >= 1
        }
        return true
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection
            statusBanner

            MiniatureStageView(
                archetype: plan.archetype,
                phase: currentPhase,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                systemPaneTitle: plan.systemPaneTitle,
                osProfile: plan.osProfile
            )
            .overlay {
                if case .granted(let text) = sessionState {
                    grantedOverlay(message: text)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }

            // Fixed-height slot prevents the panel from bouncing vertically as step descriptions change length.
            currentStepDetailSlot

            if let reassurance = plan.reassuranceNote, !sessionState.isGranted {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                        .padding(.top, 1)
                    Text(reassurance)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.blue.opacity(0.08))
                )
            }

            if shouldShowDragSection {
                if plan.appDragPresentation == .expanded {
                    draggableAppTile
                } else {
                    collapsibleDragFallback
                }
            }

            stepListSection

            if !plan.canAutoVerify && !sessionState.isGranted,
               let onManualComplete {
                HStack {
                    Spacer()
                    Button(GrantStrings.text(locale: locale, zh: "我已完成", en: "Done"), action: onManualComplete)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                .padding(.top, 2)
            }

            if sessionState.isFailed {
                footerSection
            }
        }
        .onChange(of: plan.permission) { _ in
            isDragFallbackExpanded = false
        }
        .padding(14)
        .frame(width: CompanionPanelController.defaultPanelWidth, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.primary.opacity(0.14), lineWidth: 1)
                )
        )
    }

    private var headerSection: some View {
        HStack(spacing: 9) {
            Image(nsImage: appIcon)
                .resizable()
                .frame(width: 28, height: 28)
                .clipShape(RoundedRectangle(cornerRadius: 6.5))

            VStack(alignment: .leading, spacing: 2) {
                Text(plan.systemPaneTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(plan.osProfile.displayName(locale: locale))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(.tertiary)
                    Text(stepCounterText)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }

            Spacer()

            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary.opacity(0.75))
            }
            .buttonStyle(.plain)
            .help(GrantStrings.text(locale: locale, zh: "关闭引导", en: "Close guide"))
        }
    }

    @ViewBuilder
    private var statusBanner: some View {
        switch sessionState {
        case .idle:
            EmptyView()
        case .preparing(let text):
            bannerPill(icon: "hourglass", color: .blue, title: text, detail: nil)
        case .guiding(let current, let total, let settingsVisible, _):
            let title = settingsVisible
                ? GrantStrings.text(locale: locale, zh: "请按步骤操作（第 \(current)/\(total) 步）", en: "Follow step \(current) of \(total) in Settings")
                : GrantStrings.text(locale: locale, zh: "引导中：共 \(total) 步，当前第 \(current) 步", en: "Guiding: step \(current) of \(total)")
            bannerPill(icon: "sparkles", color: .accentColor, title: title, detail: nil)
        case .granted(let text):
            bannerPill(icon: "checkmark.circle.fill", color: .green, title: text, detail: nil)
        case .failed(let failure):
            bannerPill(
                icon: "exclamationmark.triangle.fill",
                color: .orange,
                title: failure.title(locale: locale),
                detail: failure.detail(locale: locale)
            )
        }
    }

    private func bannerPill(icon: String, color: Color, title: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color)
                    .lineLimit(1)
                Spacer()
            }
            if let detail {
                Text(detail)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(color.opacity(0.11))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(color.opacity(0.24), lineWidth: 0.75)
                )
        )
    }

    private var currentStepDetailSlot: some View {
        Text(currentStep?.detail ?? "")
            .font(.system(size: 11))
            .foregroundStyle(.primary.opacity(0.86))
            .lineLimit(2)
            .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 34, alignment: .topLeading)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )
    }

    private func grantedOverlay(message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 46))
                .foregroundStyle(.green)
            Text(message)
                .font(.system(size: 13, weight: .semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.regularMaterial)
        )
    }

    private var collapsibleDragFallback: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                isDragFallbackExpanded.toggle()
                onPreferredSizeChanged?()
            } label: {
                HStack(spacing: 4) {
                    Text(GrantStrings.text(
                        locale: locale,
                        zh: "列表里没找到？点此手动拖入",
                        en: "Not in list? Drag app in"
                    ))
                    .font(.system(size: 10, weight: .medium))
                    Image(systemName: isDragFallbackExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8.5, weight: .semibold))
                }
                .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)

            if isDragFallbackExpanded {
                draggableAppTile
            }
        }
    }

    private var draggableAppTile: some View {
        ZStack {
            HStack(spacing: 9) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 6.5))
                VStack(alignment: .leading, spacing: 1.5) {
                    Text(appName)
                        .font(.system(size: 11.5, weight: .semibold))
                        .lineLimit(1)
                    Text(GrantStrings.text(
                        locale: locale,
                        zh: isDraggingApp ? "松手即可放入系统设置列表" : "按住左键直接拖入左侧「系统设置」列表",
                        en: isDraggingApp ? "Release inside System Settings list" : "Drag straight into System Settings list"
                    ))
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                Spacer()
                Image(systemName: "hand.draw.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.accentColor.opacity(isDraggingApp ? 0.16 : 0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                            .foregroundStyle(Color.accentColor.opacity(isDraggingApp ? 0.85 : 0.45))
                    )
            )
            .scaleEffect(isDraggingApp ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.15), value: isDraggingApp)

            AppBundleDragView(appURL: appURL, appIcon: appIcon) { dragging in
                isDraggingApp = dragging
            }
        }
        .frame(height: 46)
    }

    private var stepListSection: some View {
        VStack(spacing: 4) {
            ForEach(Array(plan.steps.enumerated()), id: \.element.id) { index, step in
                let isSelected = index == activeStepIndex
                let isCompleted = sessionState.isGranted || index < activeStepIndex

                Button {
                    onSelectStep(index)
                } label: {
                    HStack(spacing: 9) {
                        ZStack {
                            Circle()
                                .fill(isCompleted ? Color.green : (isSelected ? Color.accentColor : Color.primary.opacity(0.1)))
                                .frame(width: 20, height: 20)
                            if isCompleted && !isSelected {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(.white)
                            } else {
                                Text("\(step.stepNumber)")
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(isSelected || isCompleted ? .white : .secondary)
                            }
                        }

                        Text(step.title)
                            .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                            .foregroundStyle(isSelected ? .primary : .secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 30)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? Color.accentColor.opacity(0.11) : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var footerSection: some View {
        HStack(spacing: 8) {
            Button(GrantStrings.text(locale: locale, zh: "重新打开设置", en: "Reopen Settings"), action: onReopenSettings)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

            if plan.canAutoVerify {
                Button(GrantStrings.text(locale: locale, zh: "重新检查", en: "Recheck"), action: onRecheck)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            Spacer()
        }
        .padding(.top, 2)
    }
}
