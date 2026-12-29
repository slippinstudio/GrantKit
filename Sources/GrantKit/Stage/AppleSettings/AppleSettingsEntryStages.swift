import AppKit
import SwiftUI

// MARK: - 1. Privacy & Security Root List Entry Stage

struct ApplePrivacyRootListStage: View {
    let permission: PermissionKind?
    var fallbackTitle: String = ""
    let osProfile: OSProfile
    let locale: GrantLocale

    private var resolvedSpec: ApplePrivacyPaneVisualSpec {
        if let permission {
            return ApplePrivacyPaneVisualSpec.spec(for: permission, osProfile: osProfile, locale: locale)
        }
        let genericTitle = fallbackTitle.isEmpty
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
            : fallbackTitle
        return ApplePrivacyPaneVisualSpec(
            target: ApplePrivacyRowSpec(icon: "lock.shield.fill", badgeColor: .blue, label: genericTitle),
            previousNeighbor: ApplePrivacyRowSpec(
                icon: "camera.fill",
                badgeColor: .gray,
                label: GrantStrings.permissionDisplayName(for: .camera, osProfile: osProfile, locale: locale)
            ),
            nextNeighbor: ApplePrivacyRowSpec(
                icon: "mic.fill",
                badgeColor: .gray,
                label: GrantStrings.permissionDisplayName(for: .microphone, osProfile: osProfile, locale: locale)
            ),
            controlStyle: .toggle
        )
    }

    var body: some View {
        let spec = resolvedSpec
        let privacyTitle = GrantStrings.text(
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

        ZStack {
            VStack(spacing: 0) {
                AppleSettingsNavBar(
                    title: privacyTitle,
                    icon: "hand.raised.fill",
                    badgeColor: .blue
                )

                VStack(spacing: 0) {
                    privacyRow(spec.previousNeighbor, highlighted: false)
                    Divider().padding(.leading, 36)
                    privacyRow(spec.target, highlighted: true)
                    Divider().padding(.leading, 36)
                    privacyRow(spec.nextNeighbor, highlighted: false)
                }
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                )
                .padding(.horizontal, 12)
                .padding(.top, 4)

                Spacer()

                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Click \(spec.target.label) to continue",
                        zhHans: "点击「\(spec.target.label)」进入设置",
                        zhHant: "按一下「\(spec.target.label)」進入設定",
                        ja: "「\(spec.target.label)」をクリックして開く",
                        ko: "‘\(spec.target.label)’을(를) 클릭하여 열기",
                        de: "Klicke auf „\(spec.target.label)“",
                        fr: "Cliquez sur « \(spec.target.label) »",
                        es: "Pulsa «\(spec.target.label)» para abrir"
                    )
                )
                .font(.system(size: 8.5, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }

            MiniatureCursor(position: CGPoint(x: 274, y: 88), isClicking: true)
        }
    }

    private func privacyRow(_ row: ApplePrivacyRowSpec, highlighted: Bool) -> some View {
        HStack(spacing: 8) {
            AppleIconBadge(systemImage: row.icon, color: row.badgeColor, size: 18)

            Text(row.label)
                .font(.system(size: 10, weight: highlighted ? .semibold : .regular))
                .foregroundStyle(highlighted ? .primary : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer(minLength: 4)

            if let count = row.countText {
                Text(count)
                    .font(.system(size: 9.5))
                    .foregroundStyle(.tertiary)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(highlighted ? Color.accentColor : Color.secondary.opacity(0.45))
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(
            Group {
                if highlighted {
                    Color.accentColor.opacity(0.11)
                } else {
                    Color.clear
                }
            }
        )
        .overlay(
            Group {
                if highlighted {
                    TargetPulseRing(cornerRadius: 5)
                        .padding(1)
                }
            }
        )
    }
}

// MARK: - 2. Notifications App List Entry Stage (Denied Fallback Phase 0)

struct AppleNotificationsListStage: View {
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String

    var body: some View {
        let notificationsTitle = GrantStrings.permissionDisplayName(
            for: .notifications,
            osProfile: .macOS27_3Plus,
            locale: locale
        )

        ZStack {
            VStack(spacing: 0) {
                AppleSettingsNavBar(
                    title: notificationsTitle,
                    icon: "bell.badge.fill",
                    badgeColor: .red
                )

                VStack(spacing: 0) {
                    appListRow(
                        name: GrantStrings.permissionDisplayName(for: .calendars, osProfile: .macOS27_3Plus, locale: locale),
                        iconColor: .red,
                        iconName: "calendar",
                        highlighted: false
                    )
                    Divider().padding(.leading, 36)
                    HStack(spacing: 8) {
                        Image(nsImage: appIcon)
                            .resizable()
                            .frame(width: 18, height: 18)
                            .clipShape(RoundedRectangle(cornerRadius: 4.5))
                        Text(appName)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                        Spacer()
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Off",
                                zhHans: "关闭",
                                zhHant: "關閉",
                                ja: "オフ",
                                ko: "끔",
                                de: "Aus",
                                fr: "Non",
                                es: "Desactivadas"
                            )
                        )
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 36)
                    .background(Color.accentColor.opacity(0.11))
                    .overlay(TargetPulseRing(cornerRadius: 5).padding(1))

                    Divider().padding(.leading, 36)
                    appListRow(
                        name: GrantStrings.text(
                            locale: locale,
                            en: "Mail",
                            zhHans: "邮件",
                            zhHant: "郵件",
                            ja: "メール",
                            ko: "Mail",
                            de: "Mail",
                            fr: "Mail",
                            es: "Mail"
                        ),
                        iconColor: .blue,
                        iconName: "envelope.fill",
                        highlighted: false
                    )
                }
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                )
                .padding(.horizontal, 12)
                .padding(.top, 4)

                Spacer()
            }

            MiniatureCursor(position: CGPoint(x: 274, y: 88), isClicking: true)
        }
    }

    private func appListRow(name: String, iconColor: Color, iconName: String, highlighted: Bool) -> some View {
        HStack(spacing: 8) {
            AppleIconBadge(systemImage: iconName, color: iconColor, size: 18)
            Text(name)
                .font(.system(size: 10, weight: highlighted ? .semibold : .regular))
                .foregroundStyle(.secondary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
    }
}
