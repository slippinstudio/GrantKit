import Foundation

/// High-level grouping used by onboarding lists and debug playgrounds.
public enum PermissionCategory: String, CaseIterable, Codable, Sendable, Identifiable {
    case systemControl
    case privacyData
    case backgroundAndExtensions
    case hardwareAndPrompts

    public var id: String { rawValue }

    public func title(locale: GrantLocale = .system) -> String {
        switch self {
        case .systemControl:
            return GrantStrings.text(locale: locale, zh: "系统控制与保护", en: "System Control & Protection")
        case .privacyData:
            return GrantStrings.text(locale: locale, zh: "隐私与数据访问", en: "Privacy & Data Access")
        case .backgroundAndExtensions:
            return GrantStrings.text(locale: locale, zh: "登录项与扩展", en: "Login Items & Extensions")
        case .hardwareAndPrompts:
            return GrantStrings.text(locale: locale, zh: "硬件与系统弹窗", en: "Hardware & Prompts")
        }
    }
}

/// Allows host apps to integrate future macOS permissions without waiting for a package update.
public struct CustomPermissionDescriptor: Hashable, Codable, Sendable {
    public let id: String
    public let category: PermissionCategory
    public let displayNameZh: String
    public let displayNameEn: String
    public let systemImage: String
    public let settingsURLString: String?

    public init(
        id: String,
        category: PermissionCategory = .privacyData,
        displayNameZh: String,
        displayNameEn: String,
        systemImage: String = "lock.shield",
        settingsURLString: String? = nil
    ) {
        self.id = id
        self.category = category
        self.displayNameZh = displayNameZh
        self.displayNameEn = displayNameEn
        self.systemImage = systemImage
        self.settingsURLString = settingsURLString
    }
}

/// Canonical permission identifiers supported by GrantKit.
public enum PermissionKind: Hashable, Codable, Sendable, Identifiable {
    case accessibility
    case fullDiskAccess
    case inputMonitoring
    case screenRecording
    case appManagement
    case developerTools
    case loginItem
    case backgroundService(displayName: String)
    case finderExtension(displayName: String)
    case automation(targetBundleIdentifier: String, targetAppName: String)
    case notifications
    case camera
    case microphone
    case bluetooth
    case calendars
    case reminders
    case contacts
    case custom(CustomPermissionDescriptor)

    public var id: String {
        switch self {
        case .accessibility: "accessibility"
        case .fullDiskAccess: "fullDiskAccess"
        case .inputMonitoring: "inputMonitoring"
        case .screenRecording: "screenRecording"
        case .appManagement: "appManagement"
        case .developerTools: "developerTools"
        case .loginItem: "loginItem"
        case .backgroundService(let name): "backgroundService:\(name)"
        case .finderExtension(let name): "finderExtension:\(name)"
        case .automation(let bid, _): "automation:\(bid)"
        case .notifications: "notifications"
        case .camera: "camera"
        case .microphone: "microphone"
        case .bluetooth: "bluetooth"
        case .calendars: "calendars"
        case .reminders: "reminders"
        case .contacts: "contacts"
        case .custom(let descriptor): "custom:\(descriptor.id)"
        }
    }

    public var category: PermissionCategory {
        switch self {
        case .accessibility, .inputMonitoring, .screenRecording, .appManagement, .developerTools:
            return .systemControl
        case .fullDiskAccess, .calendars, .reminders, .contacts:
            return .privacyData
        case .loginItem, .backgroundService, .finderExtension:
            return .backgroundAndExtensions
        case .automation, .notifications, .camera, .microphone, .bluetooth:
            return .hardwareAndPrompts
        case .custom(let descriptor):
            return descriptor.category
        }
    }

    public var systemImage: String {
        switch self {
        case .accessibility: "hand.raised.shield.fill"
        case .fullDiskAccess: "internaldrive.fill"
        case .inputMonitoring: "keyboard.fill"
        case .screenRecording: "record.circle.fill"
        case .appManagement: "app.badge.checkmark.fill"
        case .developerTools: "hammer.fill"
        case .loginItem: "power.circle.fill"
        case .backgroundService: "gearshape.2.fill"
        case .finderExtension: "puzzlepiece.extension.fill"
        case .automation: "applescript.fill"
        case .notifications: "bell.badge.fill"
        case .camera: "camera.fill"
        case .microphone: "mic.fill"
        case .bluetooth: "wave.3.right.circle.fill"
        case .calendars: "calendar"
        case .reminders: "checklist"
        case .contacts: "person.crop.circle.fill"
        case .custom(let descriptor): descriptor.systemImage
        }
    }

    /// Registry key used for strategy overrides; ignores associated display names for built-in types.
    public var registryKey: String {
        switch self {
        case .backgroundService: "backgroundService"
        case .finderExtension: "finderExtension"
        case .automation: "automation"
        case .custom(let descriptor): "custom:\(descriptor.id)"
        default: id
        }
    }

    public static var standardCatalog: [PermissionKind] {
        [
            .accessibility,
            .inputMonitoring,
            .screenRecording,
            .appManagement,
            .developerTools,
            .fullDiskAccess,
            .calendars,
            .reminders,
            .contacts,
            .loginItem,
            .backgroundService(displayName: "Helper Service"),
            .finderExtension(displayName: "Finder Extension"),
            .automation(targetBundleIdentifier: "com.apple.finder", targetAppName: "Finder"),
            .notifications,
            .camera,
            .microphone,
            .bluetooth
        ]
    }
}
