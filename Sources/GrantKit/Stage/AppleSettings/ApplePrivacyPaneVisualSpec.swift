import SwiftUI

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
