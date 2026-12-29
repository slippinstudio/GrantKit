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
            return "macOS 13 – 26"
        case .macOS27_0To27_2:
            return "macOS 27.0 – 27.2"
        case .macOS27_3Plus:
            return "macOS 27.3+"
        }
    }
}

/// Concrete languages built into GrantKit guidance UI.
public enum GrantLanguage: String, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case en
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ja
    case ko
    case de
    case fr
    case es

    public var id: String { rawValue }

    public var locale: GrantLocale {
        switch self {
        case .en: .en
        case .zhHans: .zhHans
        case .zhHant: .zhHant
        case .ja: .ja
        case .ko: .ko
        case .de: .de
        case .fr: .fr
        case .es: .es
        }
    }
}

/// Supported localization modes for GrantKit guidance UI.
/// Inline resolution avoids brittle `Bundle.module` lookups in dynamic test runners and embedded apps.
public enum GrantLocale: String, CaseIterable, Codable, Sendable, Identifiable {
    case system
    case en
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ja
    case ko
    case de
    case fr
    case es

    public var id: String { rawValue }

    public var resolvedLanguage: GrantLanguage {
        switch self {
        case .system:
            return Self.resolveLanguage()
        case .en:
            return .en
        case .zhHans:
            return .zhHans
        case .zhHant:
            return .zhHant
        case .ja:
            return .ja
        case .ko:
            return .ko
        case .de:
            return .de
        case .fr:
            return .fr
        case .es:
            return .es
        }
    }

    public static func resolveLanguage(
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> GrantLanguage {
        for raw in preferredLanguages {
            let tag = raw.lowercased().replacingOccurrences(of: "_", with: "-")
            if tag.hasPrefix("zh-hant") || tag.hasPrefix("zh-tw") || tag.hasPrefix("zh-hk") || tag.hasPrefix("zh-mo") {
                return .zhHant
            }
            if tag.hasPrefix("zh-hans") || tag.hasPrefix("zh-cn") || tag.hasPrefix("zh-sg") || tag == "zh" || tag.hasPrefix("zh-") {
                return .zhHans
            }
            if tag == "ja" || tag.hasPrefix("ja-") {
                return .ja
            }
            if tag == "ko" || tag.hasPrefix("ko-") {
                return .ko
            }
            if tag == "de" || tag.hasPrefix("de-") {
                return .de
            }
            if tag == "fr" || tag.hasPrefix("fr-") {
                return .fr
            }
            if tag == "es" || tag.hasPrefix("es-") {
                return .es
            }
            if tag == "en" || tag.hasPrefix("en-") {
                return .en
            }
        }
        return .en
    }

    public var displayName: String {
        switch self {
        case .system: "System"
        case .en: "English"
        case .zhHans: "简体中文"
        case .zhHant: "繁體中文"
        case .ja: "日本語"
        case .ko: "한국어"
        case .de: "Deutsch"
        case .fr: "Français"
        case .es: "Español"
        }
    }

    public func displayName(in locale: GrantLocale) -> String {
        if self == .system {
            return GrantStrings.text(
                locale: locale,
                en: "System",
                zhHans: "跟随系统",
                zhHant: "跟隨系統",
                ja: "システム",
                ko: "시스템",
                de: "System",
                fr: "Système",
                es: "Sistema"
            )
        }
        return displayName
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
            return GrantStrings.text(
                locale: locale,
                en: "Override System Protections",
                zhHans: "覆盖系统保护",
                zhHant: "覆蓋系統防護",
                ja: "システム保護を上書き",
                ko: "시스템 보호 기능 오버라이드",
                de: "Schutzfunktionen des Systems umgehen",
                fr: "Ignorer les protections système",
                es: "Anular protecciones del sistema"
            )
        case .selectSpecificApps:
            return GrantStrings.text(
                locale: locale,
                en: "Select Specific Apps",
                zhHans: "选取特定App",
                zhHant: "選擇特定App",
                ja: "特定のアプリを選択",
                ko: "특정 앱 선택",
                de: "Bestimmte Apps auswählen",
                fr: "Choisir des apps spécifiques",
                es: "Seleccionar apps específicas"
            )
        }
    }
}
