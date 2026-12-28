import Foundation

/// Centralized copy helpers matching exact macOS System Settings terminology.
public enum GrantStrings {
    public static func text(locale: GrantLocale, zh: String, en: String) -> String {
        locale.isSimplifiedChinese ? zh : en
    }

    public static func accessibilityPaneTitle(for profile: OSProfile, locale: GrantLocale) -> String {
        switch profile {
        case .macOS13To26:
            return text(locale: locale, zh: "辅助功能", en: "Accessibility")
        case .macOS27_0To27_2:
            return text(locale: locale, zh: "设备控制和数据访问", en: "Device Control and Data Access")
        case .macOS27_3Plus:
            return text(locale: locale, zh: "系统与 App 保护覆盖", en: "System & App Protection Override")
        }
    }

    public static func permissionDisplayName(
        for permission: PermissionKind,
        osProfile: OSProfile,
        locale: GrantLocale
    ) -> String {
        switch permission {
        case .accessibility:
            return accessibilityPaneTitle(for: osProfile, locale: locale)
        case .fullDiskAccess:
            return text(locale: locale, zh: "完全磁盘访问权限", en: "Full Disk Access")
        case .inputMonitoring:
            return text(locale: locale, zh: "输入监控", en: "Input Monitoring")
        case .screenRecording:
            return text(locale: locale, zh: "录屏与系统录音", en: "Screen & System Audio Recording")
        case .appManagement:
            return text(locale: locale, zh: "App 管理", en: "App Management")
        case .developerTools:
            return text(locale: locale, zh: "开发者工具", en: "Developer Tools")
        case .loginItem:
            return text(locale: locale, zh: "登录项（开机自启）", en: "Login Items")
        case .backgroundService(let displayName):
            return text(locale: locale, zh: "后台项目（\(displayName)）", en: "Background Item (\(displayName))")
        case .finderExtension(let displayName):
            return text(locale: locale, zh: "访达扩展（\(displayName)）", en: "Finder Extension (\(displayName))")
        case .automation(_, let targetAppName):
            return text(locale: locale, zh: "自动化（控制 \(targetAppName)）", en: "Automation (\(targetAppName))")
        case .notifications:
            return text(locale: locale, zh: "通知", en: "Notifications")
        case .camera:
            return text(locale: locale, zh: "摄像头", en: "Camera")
        case .microphone:
            return text(locale: locale, zh: "麦克风", en: "Microphone")
        case .bluetooth:
            return text(locale: locale, zh: "蓝牙", en: "Bluetooth")
        case .calendars:
            return text(locale: locale, zh: "日历", en: "Calendars")
        case .reminders:
            return text(locale: locale, zh: "提醒事项", en: "Reminders")
        case .contacts:
            return text(locale: locale, zh: "联系人", en: "Contacts")
        case .custom(let descriptor):
            return text(locale: locale, zh: descriptor.displayNameZh, en: descriptor.displayNameEn)
        }
    }
}
