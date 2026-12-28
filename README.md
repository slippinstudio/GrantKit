# GrantKit

Interactive, OS-adaptive macOS permission onboarding and side-docked System Settings companion guidance kit for Swift.

> [!NOTE]
> GrantKit uses **public Apple APIs only** (no private TCC probes). It adapts automatically across macOS 13 through macOS 27.3+, including the new 5-step **System & App Protection Override** workflow.

## Why GrantKit

macOS 27.3 split legacy Accessibility into assistive-only Accessibility and **System & App Protection Override**, replacing simple drag-and-drop with a multi-step picker, scope selection, five warning confirmations, and authentication. GrantKit bridges that gap with:

- **Side-docked companion panel** that tracks System Settings via CoreGraphics (`CGWindowListCopyWindowInfo`) and docks beside it (right side preferred, auto-flipping to left when space is tight) without stealing focus.
- **Original pure-SwiftUI miniature stages** that render crisp vector previews using the host app's real icon and name, adapting to Light/Dark mode and system locale.
- **Explicit progress and outcome states**: every state always shows the total steps, current step (`Step X / N`), waiting status, success confirmation, or actionable failure recovery.
- **Extensible registry**: override any pane title, deep link, or step flow—or add future macOS permissions—without modifying library internals.

## Installation

Add GrantKit using Swift Package Manager:

```swift
dependencies: [
    .package(url: "https://github.com/slippinstudio/GrantKit.git", from: "1.0.0")
]
```

## Quick Start

```swift
import GrantKit

@MainActor
final class OnboardingModel {
    private let companion = CompanionPanelController()

    func requestControlPermission() {
        companion.startGuidance(
            for: .accessibility,
            protectionScope: .overrideSystemProtection
        ) {
            print("Permission granted")
        }
    }
}
```

> [!TIP]
> You can also embed `CompanionGuideView` directly inside your app's own onboarding window alongside or instead of the floating side panel.

## Extensibility

When a future macOS release renames a System Settings pane or changes an authorization flow, register an override with `PermissionRegistry`:

```swift
PermissionRegistry.shared.register(overrideFor: .accessibility) { kind, context in
    GuidancePlan(
        permission: kind,
        osProfile: context.osProfile,
        systemPaneTitle: "Updated Pane Title",
        destination: .privacy(anchor: "Privacy_Accessibility"),
        archetype: .protectionOverride273(scope: context.protectionScope),
        reassuranceNote: nil,
        steps: [
            GuidanceStep(
                id: "step-1",
                stepNumber: 1,
                title: "Open the updated pane",
                detail: "Enable the toggle for \(context.appName).",
                stagePhase: 0
            )
        ],
        supportsAppDrag: false,
        canAutoVerify: true
    )
}
```

## Supported OS Profiles

| Profile | Accessibility Pane Name | Default Flow |
| --- | --- | --- |
| `macOS13To26` | Accessibility / 辅助功能 | Drag-to-list + toggle + Touch ID |
| `macOS27_0To27_2` | Device Control and Data Access / 设备控制和数据访问 | Drag-to-list + toggle + Touch ID |
| `macOS27_3Plus` | System & App Protection Override / 系统与 App 保护覆盖 | `+` → Recently Requested → Scope → 5× OK + Allow → Touch ID |

## Host App Requirements

GrantKit does not inject privacy declarations into your app. Add only the `Info.plist` usage descriptions and entitlements required by the permissions your host app actually requests:

| Permission | Flow Mode | `Info.plist` Key | Entitlement (Hardened Runtime / Sandbox) |
| --- | --- | --- | --- |
| Accessibility / Protection Override | `directSettings` | — | — |
| Full Disk Access | `directSettings` | — | — |
| Screen Recording | `promptThenSettings` | — | — |
| Input Monitoring | `promptThenSettings` | — | — |
| App Management / Developer Tools | `directSettings` | — | — |
| Background Services / Finder Ext | `directSettings` | — | — |
| Login Items | `directSettings` | — | — |
| Notifications | `nativePromptOnly` | — | — |
| Automation (Apple Events) | `nativePromptOnly` | `NSAppleEventsUsageDescription` | `com.apple.security.automation.apple-events` (Hardened Runtime); add `com.apple.security.scripting-targets` (or temporary exception) for App Sandbox |
| Camera | `nativePromptOnly` | `NSCameraUsageDescription` | `com.apple.security.device.camera` |
| Microphone | `nativePromptOnly` | `NSMicrophoneUsageDescription` | `com.apple.security.device.audio-input` |
| Bluetooth | `nativePromptOnly` | `NSBluetoothAlwaysUsageDescription` | `com.apple.security.device.bluetooth` |
| Calendars | `nativePromptOnly` | `NSCalendarsFullAccessUsageDescription` (macOS 14+) / `NSCalendarsUsageDescription` (macOS 13) | `com.apple.security.personal-information.calendars` |
| Reminders | `nativePromptOnly` | `NSRemindersFullAccessUsageDescription` (macOS 14+) / `NSRemindersUsageDescription` (macOS 13) | — |
| Contacts | `nativePromptOnly` | `NSContactsUsageDescription` | `com.apple.security.personal-information.addressbook` |

> [!NOTE]
> For `nativePromptOnly` permissions, macOS permanently suppresses the system prompt after the user clicks **Don't Allow**. GrantKit automatically detects `.denied` and routes the user to the corresponding System Settings pane.

## Playground App

`Playground/GrantKitPlayground.xcodeproj` is a standalone, unsigned (`ad-hoc`) debug app referencing the root Swift Package directly. It lets you:

- Test real permission prompts and live side-panel docking for 17 built-in macOS permissions.
- Simulate `macOS 13–26`, `macOS 27.0–27.2`, and `macOS 27.3+` flows side by side on a single Mac.
- Preview Light/Dark appearance, Simplified Chinese/English copy, and failure/success states.

```bash
open Playground/GrantKitPlayground.xcodeproj
```

Because `Playground/` is completely decoupled from `Package.swift`, removing that directory leaves a pure Swift package.
