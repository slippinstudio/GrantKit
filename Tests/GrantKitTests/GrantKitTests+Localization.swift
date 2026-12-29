import Foundation
import Testing
@testable import GrantKit

extension GrantKitTests {
    @Test("Matches macOS Simplified Chinese System Settings pane labels")
    func matchesMacOSLocalizedPaneLabels() {
        #expect(GrantStrings.permissionDisplayName(for: .camera, osProfile: .macOS27_3Plus, locale: .zhHans) == "摄像头")
        #expect(GrantStrings.permissionDisplayName(for: .contacts, osProfile: .macOS27_3Plus, locale: .zhHans) == "联系人")
    }

    @Test("Resolves all 8 languages and regional variants from preferred languages")
    func resolvesPreferredLanguagesAccurately() {
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["en-US"]) == .en)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-Hans-CN"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-CN"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-SG"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh"]) == .zhHans)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-Hant-TW"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-TW"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-HK"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["zh-MO"]) == .zhHant)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["ja-JP"]) == .ja)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["ko-KR"]) == .ko)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["de-AT"]) == .de)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["fr-CA"]) == .fr)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["es-MX"]) == .es)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["nl-NL", "ja-JP"]) == .ja)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: ["sv-SE"]) == .en)
        #expect(GrantLocale.resolveLanguage(preferredLanguages: []) == .en)
    }

    @Test("Matches official Apple macOS pane labels across all 8 languages")
    func matchesOfficialAppleLabelsAllEightLanguages() {
        let cases: [(GrantLocale, String, String, String, String)] = [
            (.en, "Accessibility", "System & App Protection Override", "Full Disk Access", "Camera"),
            (.zhHans, "辅助功能", "系统与App保护覆盖", "完全磁盘访问权限", "摄像头"),
            (.zhHant, "輔助使用", "覆蓋系統與App防護", "完全取用磁碟", "相機"),
            (.ja, "アクセシビリティ", "システムとアプリの保護の上書き", "フルディスクアクセス", "カメラ"),
            (.ko, "손쉬운 사용", "시스템 및 앱 보호 기능 오버라이드", "전체 디스크 접근 권한", "카메라"),
            (.de, "Bedienungshilfen", "Umgehen von Schutzfunktionen für System und Apps", "Festplattenvollzugriff", "Kamera"),
            (.fr, "Accessibilité", "Ignorer les protections du système et des apps", "Accès complet au disque", "Caméra"),
            (.es, "Accesibilidad", "Anulación de las protecciones del sistema y las apps", "Acceso total al disco", "Cámara")
        ]
        for (locale, axLegacy, ax273, fda, camera) in cases {
            #expect(GrantStrings.accessibilityPaneTitle(for: .macOS13To26, locale: locale) == axLegacy)
            #expect(GrantStrings.accessibilityPaneTitle(for: .macOS27_3Plus, locale: locale) == ax273)
            #expect(GrantStrings.permissionDisplayName(for: .fullDiskAccess, osProfile: .macOS27_3Plus, locale: locale) == fda)
            #expect(GrantStrings.permissionDisplayName(for: .camera, osProfile: .macOS27_3Plus, locale: locale) == camera)
        }
    }

    @Test("Produces non-empty plans and status/failure strings across all 8 concrete locales")
    func allLocalesHaveCompleteCopy() {
        let failures: [GrantFailure] = [
            .settingsWindowNotDetected,
            .permissionDenied,
            .userCancelled,
            .timedOut,
            .requiresAppRestart
        ]
        let statuses: [PermissionAuthorizationStatus] = [
            .granted,
            .notDetermined,
            .denied,
            .requiresApproval,
            .unavailable("test")
        ]

        for language in GrantLanguage.allCases {
            let locale = language.locale
            #expect(!locale.displayName(in: locale).isEmpty)
            for profile in OSProfile.allCases {
                for permission in PermissionKind.standardCatalog {
                    for deniedFallback in [false, true] {
                        let plan = PermissionRegistry.shared.plan(
                            for: permission,
                            context: GuidanceContext(
                                appName: "DemoApp",
                                osProfile: profile,
                                locale: locale,
                                isDeniedFallback: deniedFallback
                            )
                        )
                        #expect(!plan.systemPaneTitle.isEmpty)
                        #expect(!plan.steps.isEmpty)
                        for step in plan.steps {
                            #expect(!step.title.isEmpty)
                            #expect(!step.detail.isEmpty)
                        }
                    }
                }
            }
            for failure in failures {
                #expect(!failure.title(locale: locale).isEmpty)
                #expect(!failure.detail(locale: locale).isEmpty)
            }
            for status in statuses {
                #expect(!status.label(locale: locale).isEmpty)
            }
        }
    }

    @Test("Omits hardcoded macOS 27 version labels from user-facing notes and step details")
    func userFacingCopyOmitsHardcodedMacOS27Versions() {
        for language in GrantLanguage.allCases {
            for profile in OSProfile.allCases {
                for permission in PermissionKind.standardCatalog {
                    let plan = PermissionRegistry.shared.plan(
                        for: permission,
                        context: GuidanceContext(appName: "DemoApp", osProfile: profile, locale: language.locale)
                    )
                    #expect(!(plan.reassuranceNote?.contains("macOS 27") ?? false))
                    for step in plan.steps {
                        #expect(!step.title.contains("macOS 27"))
                        #expect(!step.detail.contains("macOS 27"))
                    }
                }
            }
        }
    }

    @Test("Failure copy does not reference removed Reopen Settings or Recheck buttons")
    func failureCopyMatchesMinimalUI() {
        let forbidden = [
            "Reopen Settings", "Recheck",
            "重新打开设置", "重新检查",
            "重新打開設定", "重新檢查",
            "設定を再度開く", "再確認",
            "설정 다시 열기", "다시 확인",
            "Einstellungen erneut öffnen", "Erneut prüfen",
            "Rouvrir les Réglages", "Revérifier",
            "Volver a abrir Ajustes", "Comprobar de nuevo"
        ]
        for language in GrantLanguage.allCases {
            let locale = language.locale
            let windowMissing = GrantFailure.settingsWindowNotDetected.detail(locale: locale)
            let timedOut = GrantFailure.timedOut.detail(locale: locale)
            for phrase in forbidden {
                #expect(!windowMissing.contains(phrase))
                #expect(!timedOut.contains(phrase))
            }
        }
    }

    @Test("Aligns denied-fallback copy with actual stage controls")
    func deniedFallbackCopyMatchesControls() {
        let autoPlan = PermissionRegistry.shared.plan(
            for: .automation(targetBundleIdentifier: "com.apple.finder", targetAppName: "Finder"),
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(autoPlan.steps[1].title.contains("Finder"))
        #expect(autoPlan.steps[1].detail.contains("Finder"))

        let notifPlan = PermissionRegistry.shared.plan(
            for: .notifications,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .zhHans, isDeniedFallback: true)
        )
        #expect(notifPlan.steps[0].title.contains("DemoApp"))
        #expect(notifPlan.steps[1].title.contains("允许通知"))

        let calPlan = PermissionRegistry.shared.plan(
            for: .calendars,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(calPlan.steps[1].title.contains("Full Access"))
        #expect(calPlan.steps[1].detail.contains("relaunch"))

        let remPlan = PermissionRegistry.shared.plan(
            for: .reminders,
            context: GuidanceContext(appName: "DemoApp", osProfile: .macOS27_3Plus, locale: .en, isDeniedFallback: true)
        )
        #expect(remPlan.steps[1].title.contains("Turn on"))
        #expect(remPlan.steps[1].detail.contains("reopen"))
    }
}
