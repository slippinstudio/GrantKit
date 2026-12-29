import AppKit
import SwiftUI

// MARK: - Shared Apple System Settings Primitives

enum GrantCalendarAccessUI {
    /// macOS 14+ replaced the binary Calendar switch with a None / Add Only / Full Access menu.
    static func usesFullAccessMenu(osProfile: OSProfile) -> Bool {
        if osProfile != .macOS13To26 {
            return true
        }
        if #available(macOS 14.0, *) {
            return true
        }
        return false
    }
}

enum AppleSubpaneControlStyle: Equatable {
    case toggle
    case disclosureToggle(targetAppName: String)
    case accessMenu
    case notificationsDetail
}

struct ApplePrivacyRowSpec {
    let icon: String
    let badgeColor: Color
    let label: String
    let countText: String?

    init(icon: String, badgeColor: Color, label: String, countText: String? = nil) {
        self.icon = icon
        self.badgeColor = badgeColor
        self.label = label
        self.countText = countText
    }
}

struct ApplePrivacyPaneVisualSpec {
    let target: ApplePrivacyRowSpec
    let previousNeighbor: ApplePrivacyRowSpec
    let nextNeighbor: ApplePrivacyRowSpec
    let controlStyle: AppleSubpaneControlStyle

    static func spec(
        for permission: PermissionKind,
        osProfile: OSProfile,
        locale: GrantLocale
    ) -> ApplePrivacyPaneVisualSpec {
        let fda = ApplePrivacyRowSpec(
            icon: "internaldrive.fill",
            badgeColor: .gray,
            label: GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: osProfile, locale: locale),
            countText: "7"
        )
        let inputMonitoring = ApplePrivacyRowSpec(
            icon: "keyboard.fill",
            badgeColor: .gray,
            label: GrantStrings.permissionDisplayName(for: .inputMonitoring, osProfile: osProfile, locale: locale),
            countText: "0"
        )
        let protectionOverride = ApplePrivacyRowSpec(
            icon: "shield.lefthalf.filled",
            badgeColor: .blue,
            label: GrantStrings.accessibilityPaneTitle(for: osProfile, locale: locale),
            countText: "10"
        )
        let screenRecording = ApplePrivacyRowSpec(
            icon: "record.circle",
            badgeColor: .red,
            label: GrantStrings.permissionDisplayName(for: .screenRecording, osProfile: osProfile, locale: locale),
            countText: "6"
        )
        let remoteDesktop = ApplePrivacyRowSpec(
            icon: "binoculars.fill",
            badgeColor: .gray,
            label: GrantStrings.text(
                locale: locale,
                en: "Remote Desktop",
                zhHans: "远程桌面",
                zhHant: "遠端桌面",
                ja: "Remote Desktop",
                ko: "Remote Desktop",
                de: "Remote Desktop",
                fr: "Remote Desktop",
                es: "Remote Desktop"
            ),
            countText: "0"
        )
        let automationRow = ApplePrivacyRowSpec(
            icon: "gearshape.2.fill",
            badgeColor: .gray,
            label: GrantStrings.text(
                locale: locale,
                en: "Automation",
                zhHans: "自动化",
                zhHant: "自動化",
                ja: "オートメーション",
                ko: "자동화",
                de: "Automation",
                fr: "Automatisation",
                es: "Automatización"
            ),
            countText: "3"
        )
        let sensitiveContent = ApplePrivacyRowSpec(
            icon: "eye.fill",
            badgeColor: .blue,
            label: GrantStrings.text(
                locale: locale,
                en: "Sensitive Content Warning",
                zhHans: "敏感内容警告",
                zhHant: "敏感性內容警告",
                ja: "センシティブな内容の警告",
                ko: "민감한 콘텐츠 경고",
                de: "Warnung vor sensiblen Inhalten",
                fr: "Avertissement de contenu sensible",
                es: "Aviso de contenido sensible"
            ),
            countText: nil
        )
        let appManagement = ApplePrivacyRowSpec(
            icon: "app.badge.checkmark.fill",
            badgeColor: .blue,
            label: GrantStrings.permissionDisplayName(for: .appManagement, osProfile: osProfile, locale: locale),
            countText: "0"
        )
        let focus = ApplePrivacyRowSpec(
            icon: "moon.fill",
            badgeColor: .indigo,
            label: GrantStrings.text(
                locale: locale,
                en: "Focus",
                zhHans: "专注模式",
                zhHant: "專注模式",
                ja: "集中モード",
                ko: "집중 모드",
                de: "Fokus",
                fr: "Concentration",
                es: "Modo de concentración"
            ),
            countText: "2"
        )
        let devTools = ApplePrivacyRowSpec(
            icon: "hammer.fill",
            badgeColor: .gray,
            label: GrantStrings.permissionDisplayName(for: .developerTools, osProfile: osProfile, locale: locale),
            countText: "0"
        )
        let localNetwork = ApplePrivacyRowSpec(
            icon: "network",
            badgeColor: .blue,
            label: GrantStrings.text(
                locale: locale,
                en: "Local Network",
                zhHans: "本地网络",
                zhHant: "區域網路",
                ja: "ローカルネットワーク",
                ko: "로컬 네트워크",
                de: "Lokales Netzwerk",
                fr: "Réseau local",
                es: "Red local"
            ),
            countText: "7"
        )
        let bluetooth = ApplePrivacyRowSpec(
            icon: "wave.3.right.circle.fill",
            badgeColor: .blue,
            label: GrantStrings.permissionDisplayName(for: .bluetooth, osProfile: osProfile, locale: locale),
            countText: "5"
        )
        let microphone = ApplePrivacyRowSpec(
            icon: "mic.fill",
            badgeColor: .gray,
            label: GrantStrings.permissionDisplayName(for: .microphone, osProfile: osProfile, locale: locale),
            countText: "12"
        )
        let camera = ApplePrivacyRowSpec(
            icon: "video.fill",
            badgeColor: .gray,
            label: GrantStrings.permissionDisplayName(for: .camera, osProfile: osProfile, locale: locale),
            countText: "3"
        )
        let assistiveAccessibility = ApplePrivacyRowSpec(
            icon: "figure.stand",
            badgeColor: .blue,
            label: GrantStrings.text(
                locale: locale,
                en: "Accessibility",
                zhHans: "无障碍",
                zhHant: "輔助使用",
                ja: "アクセシビリティ",
                ko: "손쉬운 사용",
                de: "Bedienungshilfen",
                fr: "Accessibilité",
                es: "Accesibilidad"
            ),
            countText: "0"
        )
        let calendars = ApplePrivacyRowSpec(
            icon: "calendar",
            badgeColor: .red,
            label: GrantStrings.permissionDisplayName(for: .calendars, osProfile: osProfile, locale: locale),
            countText: nil
        )
        let reminders = ApplePrivacyRowSpec(
            icon: "list.bullet",
            badgeColor: .orange,
            label: GrantStrings.permissionDisplayName(for: .reminders, osProfile: osProfile, locale: locale),
            countText: nil
        )
        let contacts = ApplePrivacyRowSpec(
            icon: "person.crop.circle.fill",
            badgeColor: .brown,
            label: GrantStrings.permissionDisplayName(for: .contacts, osProfile: osProfile, locale: locale),
            countText: nil
        )
        let photos = ApplePrivacyRowSpec(
            icon: "photo.fill",
            badgeColor: .teal,
            label: GrantStrings.text(
                locale: locale,
                en: "Photos",
                zhHans: "照片",
                zhHant: "照片",
                ja: "写真",
                ko: "사진",
                de: "Fotos",
                fr: "Photos",
                es: "Fotos"
            ),
            countText: nil
        )
        let media = ApplePrivacyRowSpec(
            icon: "music.note",
            badgeColor: .pink,
            label: GrantStrings.text(
                locale: locale,
                en: "Media & Apple Music",
                zhHans: "媒体与 Apple Music",
                zhHant: "媒體與 Apple Music",
                ja: "メディアとApple Music",
                ko: "미디어 및 Apple Music",
                de: "Medien & Apple Music",
                fr: "Médias et Apple Music",
                es: "Multimedia y Apple Music"
            ),
            countText: nil
        )
        let home = ApplePrivacyRowSpec(
            icon: "house.fill",
            badgeColor: .orange,
            label: GrantStrings.text(
                locale: locale,
                en: "Home",
                zhHans: "家庭",
                zhHant: "家庭",
                ja: "ホーム",
                ko: "홈",
                de: "Home",
                fr: "Maison",
                es: "Casa"
            ),
            countText: nil
        )

        switch permission {
        case .fullDiskAccess:
            return ApplePrivacyPaneVisualSpec(
                target: fda,
                previousNeighbor: inputMonitoring,
                nextNeighbor: protectionOverride,
                controlStyle: .toggle
            )
        case .inputMonitoring:
            return ApplePrivacyPaneVisualSpec(
                target: inputMonitoring,
                previousNeighbor: screenRecording,
                nextNeighbor: fda,
                controlStyle: .toggle
            )
        case .screenRecording:
            return ApplePrivacyPaneVisualSpec(
                target: screenRecording,
                previousNeighbor: appManagement,
                nextNeighbor: inputMonitoring,
                controlStyle: .toggle
            )
        case .appManagement:
            return ApplePrivacyPaneVisualSpec(
                target: appManagement,
                previousNeighbor: focus,
                nextNeighbor: screenRecording,
                controlStyle: .toggle
            )
        case .developerTools:
            return ApplePrivacyPaneVisualSpec(
                target: devTools,
                previousNeighbor: localNetwork,
                nextNeighbor: bluetooth,
                controlStyle: .toggle
            )
        case .bluetooth:
            return ApplePrivacyPaneVisualSpec(
                target: bluetooth,
                previousNeighbor: devTools,
                nextNeighbor: microphone,
                controlStyle: .toggle
            )
        case .microphone:
            return ApplePrivacyPaneVisualSpec(
                target: microphone,
                previousNeighbor: bluetooth,
                nextNeighbor: camera,
                controlStyle: .toggle
            )
        case .camera:
            return ApplePrivacyPaneVisualSpec(
                target: camera,
                previousNeighbor: microphone,
                nextNeighbor: assistiveAccessibility,
                controlStyle: .toggle
            )
        case .calendars:
            return ApplePrivacyPaneVisualSpec(
                target: calendars,
                previousNeighbor: media,
                nextNeighbor: reminders,
                controlStyle: GrantCalendarAccessUI.usesFullAccessMenu(osProfile: osProfile) ? .accessMenu : .toggle
            )
        case .reminders:
            return ApplePrivacyPaneVisualSpec(
                target: reminders,
                previousNeighbor: calendars,
                nextNeighbor: photos,
                controlStyle: .toggle
            )
        case .contacts:
            return ApplePrivacyPaneVisualSpec(
                target: contacts,
                previousNeighbor: home,
                nextNeighbor: media,
                controlStyle: .toggle
            )
        case .automation(_, let targetAppName):
            return ApplePrivacyPaneVisualSpec(
                target: automationRow,
                previousNeighbor: remoteDesktop,
                nextNeighbor: sensitiveContent,
                controlStyle: .disclosureToggle(targetAppName: targetAppName)
            )
        case .notifications:
            return ApplePrivacyPaneVisualSpec(
                target: ApplePrivacyRowSpec(
                    icon: "bell.badge.fill",
                    badgeColor: .red,
                    label: GrantStrings.permissionDisplayName(for: .notifications, osProfile: osProfile, locale: locale)
                ),
                previousNeighbor: focus,
                nextNeighbor: screenRecording,
                controlStyle: .notificationsDetail
            )
        case .accessibility:
            return ApplePrivacyPaneVisualSpec(
                target: protectionOverride,
                previousNeighbor: fda,
                nextNeighbor: remoteDesktop,
                controlStyle: .toggle
            )
        default:
            return ApplePrivacyPaneVisualSpec(
                target: ApplePrivacyRowSpec(
                    icon: permission.systemImage,
                    badgeColor: .blue,
                    label: GrantStrings.permissionDisplayName(for: permission, osProfile: osProfile, locale: locale)
                ),
                previousNeighbor: inputMonitoring,
                nextNeighbor: automationRow,
                controlStyle: .toggle
            )
        }
    }
}

struct AppleSettingsNavBar: View {
    let title: String
    var icon: String? = nil
    var badgeColor: Color = .blue

    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 2) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.secondary.opacity(0.7))
                    .frame(width: 16, height: 16)
                Image(systemName: "chevron.right")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 16, height: 16)
            }
            .background(
                Capsule()
                    .fill(Color.primary.opacity(0.06))
            )

            if let icon {
                AppleIconBadge(systemImage: icon, color: badgeColor, size: 16)
            }

            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 9)
        .padding(.bottom, 6)
    }
}

struct AppleIconBadge: View {
    let systemImage: String
    let color: Color
    var size: CGFloat = 18

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
            .fill(color.gradient)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.56, weight: .semibold))
                    .foregroundStyle(.white)
            )
    }
}

struct AppleMiniSwitch: View {
    let isOn: Bool

    var body: some View {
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

// MARK: - 3. Unified Apple Settings Subpane Stage

struct AppleSettingsSubpaneStage: View {
    let phase: Int
    let supportsDrag: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    var icon: String = "lock.shield.fill"
    var badgeColor: Color = .gray
    var showsPlusButton: Bool = true
    var controlStyle: AppleSubpaneControlStyle = .toggle
    var activeTogglePhase: Int = 1
    var touchIDPhase: Int? = 2

    var body: some View {
        let isEnabled = phase >= activeTogglePhase
        let isTouchID = touchIDPhase.map { phase >= $0 } ?? false
        let displayTitle = controlStyle == .notificationsDetail ? appName : paneLabel

        ZStack {
            VStack(spacing: 0) {
                AppleSettingsNavBar(
                    title: displayTitle,
                    icon: controlStyle == .notificationsDetail ? nil : icon,
                    badgeColor: badgeColor
                )

                VStack(spacing: 0) {
                    primaryRow(isEnabled: isEnabled)
                    if case .disclosureToggle(let targetAppName) = controlStyle {
                        Divider().padding(.leading, 38)
                        HStack(spacing: 7) {
                            AppleIconBadge(systemImage: "face.smiling.fill", color: .blue, size: 16)
                            Text(targetAppName)
                                .font(.system(size: 9.5, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            AppleMiniSwitch(isOn: isEnabled)
                        }
                        .padding(.leading, 28)
                        .padding(.trailing, 10)
                        .frame(height: 34)
                        .background(isEnabled ? Color.accentColor.opacity(0.08) : Color.clear)
                        .overlay(
                            Group {
                                if phase == activeTogglePhase {
                                    TargetPulseRing(cornerRadius: 6).padding(2)
                                }
                            }
                        )
                    } else if controlStyle != .notificationsDetail {
                        Divider().padding(.leading, 38)
                        placeholderRow
                    }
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

                if isTouchID {
                    HStack(spacing: 6) {
                        Image(systemName: "touchid")
                            .font(.system(size: 14))
                            .foregroundStyle(.green)
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Confirm with Touch ID",
                                zhHans: "输入密码或触控 ID 确认",
                                zhHant: "使用 Touch ID 或密碼確認",
                                ja: "Touch ID で確認",
                                ko: "Touch ID로 확인",
                                de: "Mit Touch ID bestätigen",
                                fr: "Confirmer avec Touch ID",
                                es: "Confirmar con Touch ID"
                            )
                        )
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.green)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    }
                    .padding(.bottom, 12)
                } else if showsPlusButton {
                    HStack(spacing: 0) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .frame(width: 22, height: 20)
                            .overlay(
                                Group {
                                    if phase < activeTogglePhase && !supportsDrag {
                                        TargetPulseRing(cornerRadius: 4)
                                    }
                                }
                            )
                        Divider().frame(height: 12)
                        Image(systemName: "minus")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.tertiary)
                            .frame(width: 22, height: 20)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color(nsColor: .controlBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }

            if phase < activeTogglePhase && showsPlusButton {
                MiniatureCursor(
                    position: supportsDrag ? CGPoint(x: 150, y: 74) : CGPoint(x: 24, y: 164),
                    isClicking: true
                )
            } else if phase == activeTogglePhase {
                cursorForControl
            }
        }
    }

    @ViewBuilder
    private func primaryRow(isEnabled: Bool) -> some View {
        switch controlStyle {
        case .toggle:
            HStack(spacing: 8) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 4.5))
                Text(appName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                AppleMiniSwitch(isOn: isEnabled)
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(isEnabled ? Color.accentColor.opacity(0.10) : Color.clear)
            .overlay(
                Group {
                    if phase == activeTogglePhase {
                        TargetPulseRing(cornerRadius: 7).padding(1)
                    }
                }
            )
            .opacity(phase < activeTogglePhase && supportsDrag ? 0.45 : 1.0)
            .offset(y: phase < activeTogglePhase && supportsDrag ? 18 : 0)

        case .disclosureToggle:
            HStack(spacing: 6) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                Text(appName)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .frame(height: 34)

        case .accessMenu:
            let menuLabel = isEnabled
                ? GrantStrings.text(
                    locale: locale,
                    en: "Full Access",
                    zhHans: "完全访问",
                    zhHant: "完整取用權限",
                    ja: "フルアクセス",
                    ko: "전체 접근",
                    de: "Voller Zugriff",
                    fr: "Accès complet",
                    es: "Acceso total"
                )
                : GrantStrings.text(
                    locale: locale,
                    en: "None",
                    zhHans: "无",
                    zhHant: "無",
                    ja: "なし",
                    ko: "없음",
                    de: "Ohne",
                    fr: "Aucun",
                    es: "Ninguna"
                )
            HStack(spacing: 8) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 4.5))
                Text(appName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 3) {
                    Text(menuLabel)
                        .font(.system(size: 9, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(isEnabled ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.08))
                )
                .overlay(
                    Group {
                        if phase == activeTogglePhase {
                            TargetPulseRing(cornerRadius: 5)
                        }
                    }
                )
            }
            .padding(.horizontal, 10)
            .frame(height: 38)

        case .notificationsDetail:
            HStack(spacing: 8) {
                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Allow notifications",
                        zhHans: "允许通知",
                        zhHant: "允許通知",
                        ja: "通知を許可",
                        ko: "알림 허용",
                        de: "Mitteilungen erlauben",
                        fr: "Autoriser les notifications",
                        es: "Permitir notificaciones"
                    )
                )
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                Spacer()
                AppleMiniSwitch(isOn: isEnabled)
            }
            .padding(.horizontal, 10)
            .frame(height: 40)
            .background(isEnabled ? Color.accentColor.opacity(0.10) : Color.clear)
            .overlay(
                Group {
                    if phase == activeTogglePhase {
                        TargetPulseRing(cornerRadius: 7).padding(1)
                    }
                }
            )
        }
    }

    private var placeholderRow: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.primary.opacity(0.12))
                .frame(width: 20, height: 20)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.primary.opacity(0.1))
                .frame(width: 84, height: 8)
            Spacer()
            if case .accessMenu = controlStyle {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 44, height: 16)
            } else {
                AppleMiniSwitch(isOn: false)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
    }

    private var cursorForControl: some View {
        switch controlStyle {
        case .disclosureToggle:
            MiniatureCursor(position: CGPoint(x: 292, y: 92), isClicking: true)
        case .accessMenu:
            MiniatureCursor(position: CGPoint(x: 270, y: 58), isClicking: true)
        case .toggle, .notificationsDetail:
            MiniatureCursor(position: CGPoint(x: 292, y: 58), isClicking: true)
        }
    }
}

// MARK: - 4. macOS 27.3 Full Disk Access 3-Phase Window-Driven Stage

struct FullDiskAccess273Stage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String

    @State private var entrySubphase = 0
    @State private var unlockedRows = 0
    @State private var touchIDPulse = false

    var body: some View {
        Group {
            switch phase {
            case 0:
                ZStack {
                    if entrySubphase == 0 {
                        ApplePrivacyRootListStage(
                            permission: .fullDiskAccess,
                            osProfile: .macOS27_3Plus,
                            locale: locale
                        )
                        .transition(.opacity)
                    } else {
                        AppleSettingsSubpaneStage(
                            phase: 0,
                            supportsDrag: false,
                            locale: locale,
                            appIcon: appIcon,
                            appName: appName,
                            paneLabel: paneLabel,
                            icon: "internaldrive.fill",
                            badgeColor: .gray,
                            showsPlusButton: true,
                            controlStyle: .toggle,
                            activeTogglePhase: 1,
                            touchIDPhase: nil
                        )
                        .transition(.opacity)
                    }
                }
            case 1:
                bypassConfirmScene
            default:
                touchIDAndRelaunchScene
            }
        }
        .task(id: phase) {
            if phase == 0 {
                unlockedRows = 0
                touchIDPulse = false
                while !Task.isCancelled {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        entrySubphase = 0
                    }
                    try? await Task.sleep(for: .milliseconds(2200))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 0.28)) {
                        entrySubphase = 1
                    }
                    try? await Task.sleep(for: .milliseconds(2200))
                }
            } else if phase == 1 {
                entrySubphase = 0
                touchIDPulse = false
                while !Task.isCancelled {
                    unlockedRows = 0
                    for step in 1...3 {
                        try? await Task.sleep(for: .milliseconds(550))
                        guard !Task.isCancelled else { return }
                        withAnimation(.easeInOut(duration: 0.25)) {
                            unlockedRows = step
                        }
                    }
                    try? await Task.sleep(for: .milliseconds(1600))
                }
            } else {
                entrySubphase = 0
                unlockedRows = 0
                touchIDPulse = false
                await Task.yield()
                guard !Task.isCancelled else { return }
                touchIDPulse = true
            }
        }
    }

    private var bypassConfirmScene: some View {
        let allUnlocked = unlockedRows >= 3
        let cursorY: CGFloat = allUnlocked ? 148 : CGFloat(66 + unlockedRows * 24)
        let cursorX: CGFloat = allUnlocked ? 176 : 264

        return ZStack {
            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Confirm access for \(appName)",
                            zhHans: "确认「\(appName)」风险提示",
                            zhHant: "確認「\(appName)」風險提示",
                            ja: "\(appName) のリスク確認",
                            ko: "\(appName) 위험 안내 확인",
                            de: "Zugriff für „\(appName)“ prüfen",
                            fr: "Confirmer l’accès de \(appName)",
                            es: "Confirmar acceso de \(appName)"
                        )
                    )
                    .font(.system(size: 9.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    Spacer()
                }

                VStack(spacing: 4) {
                    riskRow(
                        index: 0,
                        en: "Access all data & files",
                        zhHans: "读取、更改和导出所有数据",
                        zhHant: "讀取、更改及匯出所有資料",
                        ja: "すべてのデータへのアクセス",
                        ko: "모든 데이터 접근",
                        de: "Zugriff auf alle Daten",
                        fr: "Accès à toutes les données",
                        es: "Acceso a todos los datos"
                    )
                    riskRow(
                        index: 1,
                        en: "Hidden & deleted photos",
                        zhHans: "隐藏和最近删除的照片",
                        zhHant: "隱藏與最近刪除的照片",
                        ja: "非表示と最近削除した写真",
                        ko: "가려진 사진 및 최근 삭제 항목",
                        de: "Ausgeblendete & gelöschte Fotos",
                        fr: "Photos masquées et supprimées",
                        es: "Fotos ocultas y eliminadas"
                    )
                    riskRow(
                        index: 2,
                        en: "Browsing history & sites",
                        zhHans: "浏览历史记录和登录网站",
                        zhHant: "瀏覽記錄與登入網站",
                        ja: "閲覧履歴とサイト操作",
                        ko: "방문 기록 및 웹사이트",
                        de: "Verlauf & angemeldete Websites",
                        fr: "Historique et sites connectés",
                        es: "Historial y sitios iniciados"
                    )
                }

                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Turn On Full Disk Access",
                        zhHans: "打开完全磁盘访问",
                        zhHant: "開啟「完全取用磁碟」",
                        ja: "フルディスクアクセスをオンにする",
                        ko: "전체 디스크 접근 켜기",
                        de: "Festplattenvollzugriff aktivieren",
                        fr: "Activer l’accès complet au disque",
                        es: "Activar acceso total al disco"
                    )
                )
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(allUnlocked ? .white : .secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(allUnlocked ? Color.red : Color.primary.opacity(0.08))
                )
                .overlay(
                    Group {
                        if allUnlocked {
                            TargetPulseRing(color: .white, cornerRadius: 7)
                        }
                    }
                )
            }
            .padding(11)
            .frame(width: 284)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
            )

            MiniatureCursor(position: CGPoint(x: cursorX, y: cursorY), isClicking: true)
        }
    }

    private func riskRow(
        index: Int,
        en: String,
        zhHans: String,
        zhHant: String,
        ja: String,
        ko: String,
        de: String,
        fr: String,
        es: String
    ) -> some View {
        let isUnlocked = unlockedRows > index
        let isCurrent = unlockedRows == index
        return HStack(spacing: 6) {
            Image(systemName: isUnlocked ? "lock.open.fill" : "lock.fill")
                .font(.system(size: 8.5))
                .foregroundStyle(isUnlocked ? Color.red : Color.orange)
            Text(
                GrantStrings.text(
                    locale: locale,
                    en: en,
                    zhHans: zhHans,
                    zhHant: zhHant,
                    ja: ja,
                    ko: ko,
                    de: de,
                    fr: fr,
                    es: es
                )
            )
            .font(.system(size: 8.5, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer()
            Image(systemName: isUnlocked ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 9))
                .foregroundStyle(isUnlocked ? Color.red : Color.secondary.opacity(0.5))
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isCurrent ? Color.orange.opacity(0.10) : Color.primary.opacity(0.05))
        )
        .overlay(
            Group {
                if isCurrent {
                    TargetPulseRing(color: .orange, cornerRadius: 5)
                }
            }
        )
    }

    private var touchIDAndRelaunchScene: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.red.opacity(touchIDPulse ? 0.0 : 0.45), lineWidth: 2)
                    .frame(width: 50, height: 50)
                    .scaleEffect(touchIDPulse ? 1.45 : 0.85)
                    .animation(.easeOut(duration: 1.25).repeatForever(autoreverses: false), value: touchIDPulse)

                Circle()
                    .fill(Color.red.opacity(0.12))
                    .frame(width: 52, height: 52)

                Image(systemName: "touchid")
                    .font(.system(size: 28, weight: .light))
                    .foregroundStyle(.red)
            }

            Text(
                GrantStrings.text(
                    locale: locale,
                    en: "Use Touch ID or password",
                    zhHans: "输入密码或按触控 ID 完成授权",
                    zhHant: "使用 Touch ID 或密碼完成授權",
                    ja: "Touch ID またはパスワードで確認",
                    ko: "Touch ID 또는 암호로 확인",
                    de: "Touch ID oder Passwort verwenden",
                    fr: "Touch ID ou mot de passe requis",
                    es: "Usa Touch ID o contraseña"
                )
            )
            .font(.system(size: 10.5, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .padding(.horizontal, 12)

            Text(
                GrantStrings.text(
                    locale: locale,
                    en: "Click Quit Now if macOS prompts to reopen",
                    zhHans: "如提示重启，点击「现在退出」并重新打开",
                    zhHant: "若提示重啟，點「立即結束」並重新打開",
                    ja: "表示されたら「今すぐ終了」して開き直す",
                    ko: "안내가 나오면 ‘지금 종료’ 후 다시 여세요",
                    de: "Bei Hinweis „Jetzt beenden“ & neu öffnen",
                    fr: "Cliquez sur « Quitter maintenant » puis rouvrez",
                    es: "Pulsa «Salir ahora» y vuelve a abrir"
                )
            )
            .font(.system(size: 8.5))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 12)
        }
    }
}
