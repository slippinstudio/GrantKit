import Foundation

/// Captures macOS privacy & settings milestones so strategies adapt cleanly
/// when Apple renames panes or splits authorization flows.
public enum OSProfile: String, CaseIterable, Codable, Sendable, Identifiable {
    /// macOS 13 (Ventura) through macOS 26 (Tahoe): classic Accessibility & drag-to-list flow.
    case macOS13To26
    /// macOS 27.0 through 27.2: Accessibility pane renamed to Device Control and Data Access.
    case macOS27_0To27_2
    /// macOS 27.3 and later: split into Accessibility (assistive tech) and System & App Protection Override.
    case macOS27_3Plus

    public var id: String { rawValue }

    public static func detect(
        from version: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion
    ) -> OSProfile {
        if version.majorVersion > 27 || (version.majorVersion == 27 && version.minorVersion >= 3) {
            return .macOS27_3Plus
        }
        if version.majorVersion == 27 {
            return .macOS27_0To27_2
        }
        return .macOS13To26
    }

    public func displayName(locale: GrantLocale = .system) -> String {
        switch self {
        case .macOS13To26:
            return GrantStrings.text(locale: locale, zh: "macOS 13 – 26", en: "macOS 13 – 26")
        case .macOS27_0To27_2:
            return GrantStrings.text(locale: locale, zh: "macOS 27.0 – 27.2", en: "macOS 27.0 – 27.2")
        case .macOS27_3Plus:
            return GrantStrings.text(locale: locale, zh: "macOS 27.3+", en: "macOS 27.3+")
        }
    }
}

/// Supported localization modes for GrantKit guidance UI.
/// Inline resolution avoids brittle `Bundle.module` lookups in dynamic test runners and embedded apps.
public enum GrantLocale: String, CaseIterable, Codable, Sendable, Identifiable {
    case system
    case zhHans = "zh-Hans"
    case en

    public var id: String { rawValue }

    public var isSimplifiedChinese: Bool {
        switch self {
        case .zhHans:
            return true
        case .en:
            return false
        case .system:
            guard let preferred = Locale.preferredLanguages.first?.lowercased() else {
                return false
            }
            return preferred.hasPrefix("zh")
        }
    }

    public var displayName: String {
        switch self {
        case .system: "System"
        case .zhHans: "简体中文"
        case .en: "English"
        }
    }
}

/// Scope selection presented by macOS 27.3+ under System & App Protection Override.
public enum GrantProtectionScope: String, CaseIterable, Codable, Sendable, Identifiable {
    /// Full Mac / all-apps control (bottom-left gray button in the 27.3 sheet).
    case overrideSystemProtection
    /// Restricted to user-chosen target apps (primary blue button in the 27.3 sheet).
    case selectSpecificApps

    public var id: String { rawValue }

    public func displayName(locale: GrantLocale = .system) -> String {
        switch self {
        case .overrideSystemProtection:
            return GrantStrings.text(locale: locale, zh: "覆盖系统保护", en: "Override System Protections")
        case .selectSpecificApps:
            return GrantStrings.text(locale: locale, zh: "选取特定 App", en: "Select Specific Apps")
        }
    }
}
