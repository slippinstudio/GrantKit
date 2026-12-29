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
    public let permission: PermissionKind?

    public init(
        archetype: StageArchetype,
        phase: Int,
        locale: GrantLocale,
        appIcon: NSImage,
        appName: String,
        systemPaneTitle: String = "",
        osProfile: OSProfile = .detect(),
        permission: PermissionKind? = nil
    ) {
        self.archetype = archetype
        self.phase = phase
        self.locale = locale
        self.appIcon = appIcon
        self.appName = appName
        self.systemPaneTitle = systemPaneTitle
        self.osProfile = osProfile
        self.permission = permission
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
                let spec = permission.map { ApplePrivacyPaneVisualSpec.spec(for: $0, osProfile: osProfile, locale: locale) }
                AppleSettingsSubpaneStage(
                    phase: phase,
                    supportsDrag: supportsDrag,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle.isEmpty
                        ? GrantStrings.text(
                            locale: locale,
                            en: "Privacy & Security",
                            zhHans: "隐私与安全",
                            zhHant: "隱私權與安全性",
                            ja: "プライバシーとセキュリティ",
                            ko: "개인정보 보호 및 보안",
                            de: "Datenschutz & Sicherheit",
                            fr: "Confidentialité et sécurité",
                            es: "Privacidad y seguridad"
                        )
                        : systemPaneTitle,
                    icon: spec?.target.icon ?? "lock.shield.fill",
                    badgeColor: spec?.target.badgeColor ?? .gray,
                    showsPlusButton: true,
                    controlStyle: .toggle
                )
            case .fullDiskAccess(let supportsDrag):
                let resolvedTitle = systemPaneTitle.isEmpty
                    ? GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: osProfile, locale: locale)
                    : systemPaneTitle
                if osProfile == .macOS27_3Plus && !supportsDrag {
                    FullDiskAccess273Stage(
                        phase: phase,
                        locale: locale,
                        appIcon: appIcon,
                        appName: appName,
                        paneLabel: resolvedTitle
                    )
                } else {
                    AppleSettingsSubpaneStage(
                        phase: phase,
                        supportsDrag: supportsDrag,
                        locale: locale,
                        appIcon: appIcon,
                        appName: appName,
                        paneLabel: resolvedTitle,
                        icon: "internaldrive.fill",
                        badgeColor: .gray,
                        showsPlusButton: true,
                        controlStyle: .toggle
                    )
                }
            case .promptThenSettings:
                PromptThenSettingsStage(
                    phase: phase,
                    locale: locale,
                    appIcon: appIcon,
                    appName: appName,
                    paneLabel: systemPaneTitle,
                    osProfile: osProfile,
                    permission: permission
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
                    paneLabel: systemPaneTitle,
                    osProfile: osProfile,
                    permission: permission
                )
            }
        }
        .frame(width: 328, height: 186)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
