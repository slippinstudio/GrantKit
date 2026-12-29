# Changelog

All notable changes to GrantKit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-12-29

### Added
- Added `.system` plus 8 built-in languages (`en`, `zh-Hans`, `zh-Hant`, `ja`, `ko`, `de`, `fr`, `es`) via `GrantLanguage` and expanded `GrantLocale` resolution (including regional variants and script handling).
- Aligned all built-in permission pane titles, System Settings actions, alert buttons, and miniature stage copy with official Apple macOS 27.3 terminology across all 8 languages.
- Localized `PermissionChecker` unavailable reasons across all 8 languages with an optional `locale` parameter defaulting to `.system`.
- Localized `GrantKitPlayground` UI and added `Playground/App/InfoPlist.xcstrings` covering all 9 `NS*UsageDescription` keys in 8 languages, updating `knownRegions`.

### Changed
- Removed legacy 2-language APIs (`GrantLocale.isSimplifiedChinese`, `GrantStrings.text(locale:zh:en:)`, and `displayNameZh`/`displayNameEn`).
- Redesigned `CustomPermissionDescriptor` to use `defaultDisplayName` and `localizedDisplayNames: [GrantLanguage: String]`.
- Hardened `CompanionGuideView` and `MiniatureStageView` layout and scaling for longer `de`/`fr`/`es` labels and 3-line CJK details.

### Fixed
- Normalized `SystemSettingsWindowTracker` owner names (stripping soft hyphens and converting non-breaking spaces) so German (`System\u{00AD}einstellungen`) and French (`Réglages\u{00A0}Système`) System Settings windows match reliably.

## [1.0.0] - 2026-12-28

### Added
- Adaptive macOS permission guidance supporting `macOS 13–26`, `macOS 27.0–27.2`, and the `macOS 27.3+` 5-step System & App Protection Override workflow.
- Built-in support for 17 standard macOS permissions plus extensible `CustomPermissionDescriptor` definitions.
- Non-activating side-docked `CompanionPanelController` that tracks System Settings windows via CoreGraphics public APIs.
- Pure public-API `PermissionChecker` with status inspection, prompting, and dynamic macOS 27.3+ option loading.
- SwiftUI miniature stage preview (`CompanionGuideView` and supporting stage views) with host app icon, name, Light/Dark mode, and Simplified Chinese / English localization.
- Thread-safe `PermissionRegistry` allowing host apps to override guidance plans and register custom status probes.
