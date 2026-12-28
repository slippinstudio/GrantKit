# Changelog

All notable changes to GrantKit will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-28

### Added
- Adaptive macOS permission guidance supporting `macOS 13–26`, `macOS 27.0–27.2`, and the `macOS 27.3+` 5-step System & App Protection Override workflow.
- Built-in support for 17 standard macOS permissions plus extensible `CustomPermissionDescriptor` definitions.
- Non-activating side-docked `CompanionPanelController` that tracks System Settings windows via CoreGraphics public APIs.
- Pure public-API `PermissionChecker` with status inspection, prompting, and dynamic macOS 27.3+ option loading.
- SwiftUI miniature stage preview (`CompanionGuideView` and supporting stage views) with host app icon, name, Light/Dark mode, and Simplified Chinese / English localization.
- Thread-safe `PermissionRegistry` allowing host apps to override guidance plans and register custom status probes.
