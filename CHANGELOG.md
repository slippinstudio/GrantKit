# Changelog

All notable changes to GrantKit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.4] - 2026-12-29

### Changed
- Split `PermissionRegistry.swift` into the core registry plus `Sources/GrantKit/Core/GuidancePlans/` (`BuiltInGuidancePlans`, `AccessibilityGuidancePlan`, `FullDiskAccessGuidancePlan`).
- Split `MiniatureStageView.swift` into the public router plus `Sources/GrantKit/Stage/Scenes/` (`ProtectionOverride273Stage`, `PermissionPromptStages`, `LoginAndExtensionStages`).
- Split `AppleSettingsStages.swift` into modular files under `Sources/GrantKit/Stage/AppleSettings/`.
- Split `GrantKitTests.swift` by domain into `GrantKitTests+WindowTracking`, `GrantKitTests+CompanionPanel`, and `GrantKitTests+Localization`.

## [1.0.3] - 2026-12-29

### Added
- Added window-level step inference (`SettingsFlowSnapshot.inferredStepIndex(for:)`) across `protectionOverride273`, `fullDiskAccess`, and `legacyListAdd` flows with debounced downward-step transitions in `CompanionPanelController`.

### Changed
- Streamlined `CompanionGuideView` by removing the OS profile header badge and redundant failure footer buttons, and updated `GrantFailure` localization copy across all 8 languages.
- Combined root-list and subpane transitions into cycling stage animations in `FullDiskAccess273Stage` and `NativePromptStage`, and removed hardcoded macOS version labels from user-facing notes in `PermissionRegistry`.

### Fixed
- Replaced the 300-second total polling cap in `CompanionPanelController` with a 15-second per-poll timeout recovery (`singlePollTimeout`) and tightened `SystemSettingsWindowTracker` sheet detection to require narrower-than-main-window bounds.

## [1.0.2] - 2026-12-29

### Added
- Added native macOS System Settings miniature stage components (`AppleSettingsStages.swift`) with Privacy & Security root-list entry, Notifications app list, Automation disclosure toggle, and macOS 14+ Calendar Full Access menu (falling back to a toggle on macOS 13).
- Upgraded the `macOS 27.3+` Full Disk Access flow to 4 steps across all 8 languages: root-list entry, `+` button, ordered Bypass System Protections → risk review → Turn On Full Disk Access confirmation, and Touch ID / Quit Now prompt.

### Fixed
- Resolved floating `CompanionPanelController` 320pt vertical clipping and flat corners by switching to `NSHostingController.sizeThatFits(in:)` with permanent `sizingOptions = []`, `.strokeBorder` inside `.clipShape`, and `panel.invalidateShadow()`.
- Transferred `NSPanel`, `NSHostingController`, and `Timer` ownership strictly to the main thread in `CompanionPanelController.deinit` via `Unmanaged` boxing, and replaced uncancellable `asyncAfter` stage timers with `.task(id: phase)`.
- Aligned denied-fallback copy for Automation, Notifications, Calendar (macOS 13 vs 14+), and conditional quit-and-reopen prompts for runtime TCC permissions across all 8 languages.
- Replaced the non-existent `"hand.raised.shield.fill"` SF Symbol with `"shield.lefthalf.filled"` and preserved generic fallback rendering when `MiniatureStageView` omits `permission`.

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
