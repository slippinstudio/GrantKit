import AppKit
import SwiftUI

/// Renders an original, pure-SwiftUI miniature macOS System Settings stage
/// synchronized with the active step index of the guidance plan.
public struct MiniatureStageView: View {
    public let archetype: StageArchetype
    public let phase: Int
    public let locale: GrantLocale
    public let appIcon: NSImage
    public let appName: String
    public let systemPaneTitle: String
    public let osProfile: OSProfile

    public init(
        archetype: StageArchetype,
        phase: Int,
        locale: GrantLocale,
        appIcon: NSImage,
        appName: String,
        systemPaneTitle: String = "",
        osProfile: OSProfile = .detect()
    ) {
        self.archetype = archetype
        self.phase = phase
        self.locale = locale
        self.appIcon = appIcon
        self.appName = appName
        self.systemPaneTitle = systemPaneTitle
        self.osProfile = osProfile
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(nsColor: .windowBackgroundColor).opacity(0.92))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                )

            switch archetype {
            case .protectionOverride273(let scope):
                ProtectionOverride273Stage(
                    phase: phase,
                    scope: scope,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName
                )
            case .legacyListAdd(let supportsDrag):
                LegacyListStage(
                    phase: phase,
                    supportsDrag: supportsDrag,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle.isEmpty
                        ? GrantStrings.text(locale: locale, zh: "隐私与安全性", en: "Privacy & Security")
                        : systemPaneTitle
                )
            case .fullDiskAccess(let supportsDrag):
                LegacyListStage(
                    phase: phase,
                    supportsDrag: supportsDrag,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle.isEmpty
                        ? GrantStrings.text(locale: locale, zh: "完全磁盘访问权限", en: "Full Disk Access")
                        : systemPaneTitle
                )
            case .promptThenSettings:
                PromptThenSettingsStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle
                )
            case .loginItemToggle:
                LoginItemStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    osProfile: osProfile
                )
            case .openAtLoginToggle:
                OpenAtLoginStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName
                )
            case .finderExtensionToggle(let extensionName):
                FinderExtensionStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    extensionName: extensionName
                )
            case .nativePrompt(let deniedFallback):
                NativePromptStage(
                    phase: phase,
                    deniedFallback: deniedFallback,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle
                )
            }
        }
        .frame(width: 328, height: 186)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - 1. macOS 27.3 System & App Protection Override (5-Phase Theater)

private struct ProtectionOverride273Stage: View {
    let phase: Int
    let scope: GrantProtectionScope
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    @State private var unlockedRows: Int = 0
    @State private var touchIDPulse: Bool = false

    var body: some View {
        ZStack {
            switch phase {
            case 0:
                plusMenuScene
                    .transition(.opacity)
            case 1:
                scopeSheetScene
                    .transition(.opacity)
            case 2:
                if scope == .overrideSystemProtection {
                    fiveConfirmRowsScene
                        .transition(.opacity)
                } else {
                    selectTargetAppsScene
                        .transition(.opacity)
                }
            default:
                touchIDScene
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: "\(phase)-\(scope.rawValue)") {
            guard phase == 2, scope == .overrideSystemProtection else {
                if phase == 3 {
                    animateTouchID()
                }
                return
            }
            unlockedRows = 0
            while !Task.isCancelled {
                for step in 1...5 {
                    try? await Task.sleep(for: .milliseconds(450))
                    guard !Task.isCancelled else { return }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        unlockedRows = step
                    }
                }
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    unlockedRows = 0
                }
            }
        }
    }

    // Phase 0: Click "+" -> Recently Requested -> App
    private var plusMenuScene: some View {
        ZStack(alignment: .bottomLeading) {
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "hand.raised.shield.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(GrantStrings.text(locale: locale, zh: "系统与 App 保护覆盖", en: "System & App Protection Override"))
                        .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.04))

                VStack(spacing: 5) {
                    miniAppRow(icon: "app.fill", tint: .secondary, name: "LaunchOS.app")
                    miniAppRow(icon: "keyboard.fill", tint: .secondary, name: "BetterMouse.app")
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)

                Spacer()

                HStack(spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.primary.opacity(0.1))
                            .frame(width: 22, height: 18)
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .overlay(TargetPulseRing(cornerRadius: 5))

                    Image(systemName: "minus")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }

            // Popover menu above "+"
            VStack(alignment: .leading, spacing: 4) {
                Text(GrantStrings.text(locale: locale, zh: "选取 App…", en: "Choose App…"))
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.top, 5)
                Divider()
                Text(GrantStrings.text(locale: locale, zh: "最近请求", en: "Recently Requested"))
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)

                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 15, height: 15)
                        .clipShape(RoundedRectangle(cornerRadius: 3.5))
                    Text("\(appName).app")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.accentColor))
                .padding(.horizontal, 4)
                .padding(.bottom, 4)
            }
            .frame(width: 162)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )
            .padding(.leading, 12)
            .padding(.bottom, 32)

            MiniatureCursor(position: CGPoint(x: 112, y: 132), isClicking: true)
        }
    }

    // Phase 1: "Select Apps" (blue) vs "Override System Protections" (gray bottom-left)
    private var scopeSheetScene: some View {
        ZStack {
            VStack(spacing: 10) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7))

                Text(GrantStrings.text(
                    locale: locale,
                    zh: "选取“\(appName).app”可控制的 App",
                    en: "Choose apps \(appName) can control"
                ))
                .font(.system(size: 11, weight: .semibold))
                .lineLimit(1)

                Text(GrantStrings.text(
                    locale: locale,
                    zh: "可选择特定 App，或覆盖系统保护以全局控制。",
                    en: "Pick specific apps or override system protections."
                ))
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

                Spacer(minLength: 4)

                HStack(spacing: 8) {
                    Text(GrantStrings.text(locale: locale, zh: "覆盖系统保护", en: "Override"))
                        .font(.system(size: 9.5, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.12)))
                        .overlay(
                            Group {
                                if scope == .overrideSystemProtection {
                                    TargetPulseRing(color: .orange, cornerRadius: 7)
                                }
                            }
                        )

                    Spacer()

                    Text(GrantStrings.text(locale: locale, zh: "取消", en: "Cancel"))
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)

                    Text(GrantStrings.text(locale: locale, zh: "选取 App", en: "Choose Apps"))
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                        .overlay(
                            Group {
                                if scope == .selectSpecificApps {
                                    TargetPulseRing(color: .white, cornerRadius: 7)
                                }
                            }
                        )
                }
            }
            .padding(14)
            .frame(width: 288, height: 152)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(
                position: scope == .overrideSystemProtection
                    ? CGPoint(x: 74, y: 141)
                    : CGPoint(x: 248, y: 141),
                isClicking: true
            )
        }
    }

    // Phase 2: 5 red-lock warning rows -> click "OK / 好" one by one -> red "Allow Override" lights up and gets clicked
    private var fiveConfirmRowsScene: some View {
        let labels = locale.isSimplifiedChinese
            ? ["读取与导出所有数据", "访问隐藏/最近删除照片", "查看历史并代为浏览", "控制 Mac、App 和设置", "读取并监控所有输入内容"]
            : ["Read & export all data", "Hidden & deleted photos", "Browse history as you", "Control Mac & settings", "Read & monitor all input"]
        let allUnlocked = unlockedRows >= 5

        return ZStack {
            VStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { idx in
                    let isUnlocked = idx < unlockedRows
                    HStack(spacing: 7) {
                        Image(systemName: isUnlocked ? "lock.open.fill" : "lock.fill")
                            .font(.system(size: 9.5))
                            .foregroundStyle(isUnlocked ? .red : .secondary)
                            .frame(width: 12)

                        Text(labels[idx])
                            .font(.system(size: 9, weight: isUnlocked ? .medium : .regular))
                            .foregroundStyle(isUnlocked ? .primary : .secondary)
                            .lineLimit(1)

                        Spacer()

                        Text(isUnlocked
                            ? GrantStrings.text(locale: locale, zh: "撤销", en: "Undo")
                            : GrantStrings.text(locale: locale, zh: "好", en: "OK"))
                        .font(.system(size: 8.5, weight: .semibold))
                        .foregroundStyle(isUnlocked ? .secondary : .primary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(isUnlocked ? Color.primary.opacity(0.08) : Color.accentColor.opacity(0.22))
                        )
                        .overlay(
                            Group {
                                if idx == unlockedRows {
                                    TargetPulseRing(color: .orange, cornerRadius: 5)
                                }
                            }
                        )
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(isUnlocked ? Color.red.opacity(0.07) : Color.primary.opacity(0.035))
                    )
                }

                Spacer(minLength: 4)

                HStack {
                    Text(GrantStrings.text(locale: locale, zh: "允许系统与 App 保护覆盖", en: "Allow Override"))
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(allUnlocked ? .white : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(allUnlocked ? Color.red : Color.primary.opacity(0.1))
                        )
                        .overlay(
                            Group {
                                if allUnlocked {
                                    TargetPulseRing(color: .red, cornerRadius: 7)
                                }
                            }
                        )

                    Spacer()

                    Text(GrantStrings.text(locale: locale, zh: "取消", en: "Cancel"))
                        .font(.system(size: 8.5))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.08)))
                }
            }
            .padding(12)

            let cursorPoint = allUnlocked
                ? CGPoint(x: 78, y: 162)
                : CGPoint(x: 288, y: CGFloat(24 + min(unlockedRows, 4) * 25))
            MiniatureCursor(position: cursorPoint, isClicking: true)
        }
    }

    // Phase 2 (selectSpecificApps): pick individual apps to control instead of full override
    private var selectTargetAppsScene: some View {
        let candidates = ["Finder.app", "Safari.app", "Terminal.app"]

        return ZStack {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 16, height: 16)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Text(GrantStrings.text(
                        locale: locale,
                        zh: "勾选允许控制的 App",
                        en: "Select apps to control"
                    ))
                    .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                }

                VStack(spacing: 4) {
                    ForEach(Array(candidates.enumerated()), id: \.offset) { idx, name in
                        let checked = idx < 2
                        HStack(spacing: 7) {
                            Image(systemName: checked ? "checkmark.square.fill" : "square")
                                .font(.system(size: 11))
                                .foregroundStyle(checked ? Color.accentColor : Color.secondary)
                            Text(name)
                                .font(.system(size: 9.5, weight: checked ? .medium : .regular))
                                .foregroundStyle(checked ? .primary : .secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(checked ? Color.accentColor.opacity(0.1) : Color.primary.opacity(0.035))
                        )
                    }
                }

                Spacer(minLength: 2)

                HStack {
                    Spacer()
                    Text(GrantStrings.text(locale: locale, zh: "取消", en: "Cancel"))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                    Text(GrantStrings.text(locale: locale, zh: "保存", en: "Save"))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                        .overlay(TargetPulseRing(color: .white, cornerRadius: 7))
                }
            }
            .padding(14)
            .frame(width: 288, height: 152)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(position: CGPoint(x: 262, y: 142), isClicking: true)
        }
    }

    // Phase 3: Touch ID ripple -> Ready
    private var touchIDScene: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.red.opacity(touchIDPulse ? 0.0 : 0.45), lineWidth: 2.5)
                    .frame(width: 56, height: 56)
                    .scaleEffect(touchIDPulse ? 1.5 : 0.85)
                    .animation(.easeOut(duration: 1.25).repeatForever(autoreverses: false), value: touchIDPulse)

                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 58, height: 58)

                Image(systemName: "touchid")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(.red)
            }

            Text(GrantStrings.text(
                locale: locale,
                zh: "按触控 ID 或输入密码完成授权",
                en: "Use Touch ID or password to finish"
            ))
            .font(.system(size: 11, weight: .semibold))
        }
    }

    private func animateTouchID() {
        touchIDPulse = false
        DispatchQueue.main.async {
            touchIDPulse = true
        }
    }

    private func miniAppRow(icon: String, tint: Color, name: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(tint)
                .frame(width: 14)
            Text(name)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}

// MARK: - 2. Classic / Full Disk Access List Stage

private struct LegacyListStage: View {
    let phase: Int
    let supportsDrag: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    var showsPlusButton: Bool = true

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(paneLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)

                VStack(spacing: 6) {
                    // Target row appears after phase 0
                    HStack(spacing: 8) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 20, height: 20)
                            .clipShape(RoundedRectangle(cornerRadius: 4.5))
                        Text(appName)
                            .font(.system(size: 10.5, weight: .semibold))
                        Spacer()
                        miniSwitch(isOn: phase >= 1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(phase >= 1 ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.05))
                    )
                    .overlay(
                        Group {
                            if phase == 1 {
                                TargetPulseRing(cornerRadius: 8)
                            }
                        }
                    )
                    .opacity(phase == 0 && supportsDrag ? 0.45 : 1.0)
                    .offset(y: phase == 0 && supportsDrag ? 22 : 0)

                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 20, height: 20)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.primary.opacity(0.1))
                            .frame(width: 84, height: 8)
                        Spacer()
                        miniSwitch(isOn: false)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
                .padding(.horizontal, 12)

                Spacer()

                if phase >= 2 {
                    HStack(spacing: 6) {
                        Image(systemName: "touchid")
                            .font(.system(size: 14))
                            .foregroundStyle(.green)
                        Text(GrantStrings.text(locale: locale, zh: "输入密码或触控 ID 确认", en: "Confirm with Touch ID"))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.green)
                    }
                    .padding(.bottom, 12)
                } else if showsPlusButton {
                    HStack {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .padding(5)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)))
                            .overlay(
                                Group {
                                    if phase == 0 && !supportsDrag {
                                        TargetPulseRing(cornerRadius: 5)
                                    }
                                }
                            )
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }

            if phase == 0 && showsPlusButton {
                MiniatureCursor(
                    position: supportsDrag ? CGPoint(x: 150, y: 72) : CGPoint(x: 24, y: 162),
                    isClicking: true
                )
            } else if phase == 1 {
                MiniatureCursor(position: CGPoint(x: 274, y: 58), isClicking: true)
            }
        }
    }

    private func miniSwitch(isOn: Bool) -> some View {
        Capsule()
            .fill(isOn ? Color.accentColor : Color.primary.opacity(0.18))
            .frame(width: 28, height: 16)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .frame(width: 12, height: 12)
                    .padding(2)
            }
    }
}

// MARK: - 3. Prompt-Then-Settings Stage (Screen Recording / Input Monitoring)

private struct PromptThenSettingsStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    var body: some View {
        if phase == 0 {
            ZStack {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.orange)
                            Circle()
                                .fill(Color.red)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 1.5)
                                        .frame(width: 6, height: 6)
                                )
                                .offset(x: 3, y: 2)
                        }
                        .frame(width: 36, height: 36)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(GrantStrings.text(
                                locale: locale,
                                zh: "“\(appName)”请求「\(paneLabel)」",
                                en: "\(appName) requests \(paneLabel)"
                            ))
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(2)

                            Text(GrantStrings.text(
                                locale: locale,
                                zh: "不要点蓝色「拒绝」，请点左侧「打开系统设置」。",
                                en: "Skip the blue Deny button and click Open System Settings."
                            ))
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 8) {
                        Spacer()

                        Text(GrantStrings.text(locale: locale, zh: "打开系统设置", en: "Open System Settings"))
                            .font(.system(size: 9.5, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.12)))
                            .overlay(TargetPulseRing(color: .orange, cornerRadius: 7))

                        Text(GrantStrings.text(locale: locale, zh: "拒绝", en: "Deny"))
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.7))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.55)))
                    }
                }
                .padding(14)
                .frame(width: 288, height: 126)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
                )

                MiniatureCursor(position: CGPoint(x: 196, y: 126), isClicking: true)
            }
        } else {
            LegacyListStage(
                phase: 1,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel,
                showsPlusButton: false
            )
        }
    }
}

// MARK: - 4. Login Items & Background Services Stage

private struct LoginItemStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let osProfile: OSProfile

    private var sectionHeader: String {
        if osProfile == .macOS27_3Plus {
            return GrantStrings.text(locale: locale, zh: "后台 App 活动", en: "Background App Activity")
        }
        return GrantStrings.text(locale: locale, zh: "允许在后台", en: "Allow in the Background")
    }

    var body: some View {
        ZStack {
            VStack(spacing: 7) {
                HStack {
                    Text(sectionHeader)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)

                mockRow(name: "Discord.app", active: true)

                HStack(spacing: 9) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 22, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(appName).app")
                            .font(.system(size: 10.5, weight: .semibold))
                        HStack(spacing: 4) {
                            Circle()
                                .fill(phase >= 1 ? Color.green : Color.secondary.opacity(0.45))
                                .frame(width: 6, height: 6)
                            Text(phase >= 1
                                ? GrantStrings.text(locale: locale, zh: "正在后台运行", en: "Running in background")
                                : GrantStrings.text(locale: locale, zh: "未在后台运行", en: "Not running"))
                            .font(.system(size: 8.5))
                            .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    Capsule()
                        .fill(phase >= 1 ? Color.accentColor : Color.primary.opacity(0.18))
                        .frame(width: 30, height: 17)
                        .overlay(alignment: phase >= 1 ? .trailing : .leading) {
                            Circle()
                                .fill(.white)
                                .frame(width: 13, height: 13)
                                .padding(2)
                        }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.accentColor.opacity(0.1)))
                .overlay(TargetPulseRing(color: phase >= 1 ? .green : .accentColor, cornerRadius: 9))
                .padding(.horizontal, 12)

                mockRow(name: "MonitorControl.app", active: true)
                Spacer()
            }

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 130, y: 92) : CGPoint(x: 274, y: 92),
                isClicking: phase >= 1
            )
        }
    }

    private func mockRow(name: String, active: Bool) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.primary.opacity(0.12))
                .frame(width: 18, height: 18)
            Text(name)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Spacer()
            Capsule()
                .fill(active ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.14))
                .frame(width: 24, height: 14)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 2)
    }
}

// MARK: - 5. Open at Login Stage

private struct OpenAtLoginStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack {
                    Text(GrantStrings.text(locale: locale, zh: "登录时打开", en: "Open at Login"))
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.top, 12)

                VStack(spacing: 6) {
                    HStack(spacing: 9) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 22, height: 22)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Text("\(appName).app")
                            .font(.system(size: 10.5, weight: .semibold))
                        Spacer()
                        Image(systemName: phase >= 1 ? "checkmark.circle.fill" : "plus.circle")
                            .font(.system(size: 13))
                            .foregroundStyle(phase >= 1 ? Color.green : Color.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.accentColor.opacity(0.1)))
                    .overlay(TargetPulseRing(color: phase >= 1 ? .green : .accentColor, cornerRadius: 8))

                    HStack(spacing: 9) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 18, height: 18)
                        Text("Calendar.app")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                }
                .padding(.horizontal, 12)

                Spacer()

                HStack {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .padding(5)
                        .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.1)))
                    Image(systemName: "minus")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .padding(5)
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
            }

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 24, y: 162) : CGPoint(x: 150, y: 66),
                isClicking: true
            )
        }
    }
}

// MARK: - 6. Finder Extension Stage

private struct FinderExtensionStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let extensionName: String

    var body: some View {
        ZStack {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "puzzlepiece.extension.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.blue)
                    Text(GrantStrings.text(locale: locale, zh: "访达扩展", en: "Finder Extensions"))
                        .font(.system(size: 10.5, weight: .semibold))
                    Spacer()
                }

                VStack(spacing: 5) {
                    HStack(spacing: 8) {
                        Image(systemName: phase >= 1 ? "checkmark.square.fill" : "square")
                            .font(.system(size: 12))
                            .foregroundStyle(phase >= 1 ? Color.accentColor : Color.secondary)
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 18, height: 18)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        Text(extensionName)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 7).fill(Color.accentColor.opacity(0.1)))
                    .overlay(
                        Group {
                            if phase == 0 {
                                TargetPulseRing(color: .accentColor, cornerRadius: 7)
                            }
                        }
                    )

                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.square.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.secondary.opacity(0.6))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.primary.opacity(0.12))
                            .frame(width: 18, height: 18)
                        Text("QuickLook Extension")
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                }

                Spacer(minLength: 2)

                HStack {
                    Spacer()
                    Text(GrantStrings.text(locale: locale, zh: "完成", en: "Done"))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                        .overlay(
                            Group {
                                if phase >= 1 {
                                    TargetPulseRing(color: .white, cornerRadius: 7)
                                }
                            }
                        )
                }
            }
            .padding(14)
            .frame(width: 288, height: 152)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
            )

            MiniatureCursor(
                position: phase == 0 ? CGPoint(x: 44, y: 74) : CGPoint(x: 262, y: 142),
                isClicking: true
            )
        }
    }
}

// MARK: - 7. Native Prompt / Denied Fallback Stage

private struct NativePromptStage: View {
    let phase: Int
    let deniedFallback: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    var body: some View {
        if deniedFallback {
            LegacyListStage(
                phase: phase,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel.isEmpty
                    ? GrantStrings.text(locale: locale, zh: "在设置中重新开启", en: "Re-enable in Settings")
                    : paneLabel,
                showsPlusButton: false
            )
        } else {
            ZStack {
                VStack(spacing: 8) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Text(GrantStrings.text(
                        locale: locale,
                        zh: "“\(appName)”想要请求此权限",
                        en: "\(appName) would like access"
                    ))
                    .font(.system(size: 11, weight: .semibold))

                    Text(GrantStrings.text(
                        locale: locale,
                        zh: "请在系统弹窗中点击「允许」继续",
                        en: "Click Allow in the system alert to continue"
                    ))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)

                    HStack(spacing: 8) {
                        Text(GrantStrings.text(locale: locale, zh: "不允许", en: "Don't Allow"))
                            .font(.system(size: 9.5))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.1)))

                        Text(GrantStrings.text(locale: locale, zh: "允许", en: "Allow"))
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                            .overlay(
                                Group {
                                    if phase >= 1 {
                                        TargetPulseRing(color: .white, cornerRadius: 7)
                                    }
                                }
                            )
                    }
                    .padding(.top, 4)
                }
                .padding(14)
                .frame(width: 240)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                )

                MiniatureCursor(
                    position: phase == 0 ? CGPoint(x: 156, y: 80) : CGPoint(x: 214, y: 128),
                    isClicking: phase >= 1
                )
            }
        }
    }
}
