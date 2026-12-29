import AppKit
import SwiftUI

// MARK: - Prompt-Then-Settings Stage (Screen Recording / Input Monitoring)

struct PromptThenSettingsStage: View {
    let phase: Int
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    let osProfile: OSProfile
    let permission: PermissionKind?

    var body: some View {
        if phase == 0 {
            ZStack {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        ZStack(alignment: .bottomTrailing) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.orange)
                            Circle()
                                .fill(Color.red)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    Circle()
                                        .stroke(.white, lineWidth: 1.5)
                                        .frame(width: 6, height: 6)
                                )
                                .offset(x: 3, y: 2)
                        }
                        .frame(width: 36, height: 36)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(
                                GrantStrings.text(
                                    locale: locale,
                                    en: "\(appName) requests \(paneLabel)",
                                    zhHans: "“\(appName)”请求「\(paneLabel)」",
                                    zhHant: "「\(appName)」要求「\(paneLabel)」",
                                    ja: "\(appName) が「\(paneLabel)」を要求",
                                    ko: "\(appName)이(가) ‘\(paneLabel)’ 요청",
                                    de: "„\(appName)“ fragt „\(paneLabel)“ an",
                                    fr: "\(appName) demande « \(paneLabel) »",
                                    es: "\(appName) solicita «\(paneLabel)»"
                                )
                            )
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)

                            Text(
                                GrantStrings.text(
                                    locale: locale,
                                    en: "Skip the blue Deny button and click Open System Settings.",
                                    zhHans: "不要点蓝色「拒绝」，请点左侧「打开系统设置」。",
                                    zhHant: "不要按藍色「拒絕」，請按左側「打開系統設定」。",
                                    ja: "「拒否」ではなく「“システム設定”を開く」をクリック。",
                                    ko: "파란 ‘거부’ 대신 ‘시스템 설정 열기’를 클릭하세요.",
                                    de: "Klicke auf „Systemeinstellungen öffnen“, nicht auf „Verweigern“.",
                                    fr: "Cliquez sur « Ouvrir les Réglages Système ».",
                                    es: "Pulsa «Abrir Ajustes del Sistema» en lugar de «Denegar»."
                                )
                            )
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                        }
                    }

                    Spacer(minLength: 4)

                    HStack(spacing: 6) {
                        Spacer(minLength: 2)

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Open System Settings",
                                zhHans: "打开系统设置",
                                zhHant: "打開系統設定",
                                ja: "“システム設定”を開く",
                                ko: "시스템 설정 열기",
                                de: "Systemeinstellungen öffnen",
                                fr: "Ouvrir les Réglages Système",
                                es: "Abrir Ajustes del Sistema"
                            )
                        )
                        .font(.system(size: 9.5, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.12)))
                        .overlay(TargetPulseRing(color: .orange, cornerRadius: 7))

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Deny",
                                zhHans: "拒绝",
                                zhHant: "拒絕",
                                ja: "拒否",
                                ko: "거부",
                                de: "Verweigern",
                                fr: "Refuser",
                                es: "Denegar"
                            )
                        )
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.55)))
                    }
                }
                .padding(14)
                .frame(width: 296, height: 128)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.22), radius: 10, y: 4)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.primary.opacity(0.12), lineWidth: 0.75)
                )

                MiniatureCursor(position: CGPoint(x: 196, y: 126), isClicking: true)
            }
        } else {
            let spec = permission.map { ApplePrivacyPaneVisualSpec.spec(for: $0, osProfile: osProfile, locale: locale) }
            AppleSettingsSubpaneStage(
                phase: 1,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel,
                icon: spec?.target.icon ?? "lock.shield.fill",
                badgeColor: spec?.target.badgeColor ?? .gray,
                showsPlusButton: false,
                controlStyle: .toggle,
                activeTogglePhase: 1,
                touchIDPhase: nil
            )
        }
    }
}

// MARK: - Native Prompt / Denied Fallback Stage

struct NativePromptStage: View {
    let phase: Int
    let deniedFallback: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    let osProfile: OSProfile
    let permission: PermissionKind?

    @State private var fallbackSubphase = 0

    init(
        phase: Int,
        deniedFallback: Bool,
        locale: GrantLocale,
        appIcon: NSImage,
        appName: String,
        paneLabel: String,
        osProfile: OSProfile,
        permission: PermissionKind?
    ) {
        self.phase = phase
        self.deniedFallback = deniedFallback
        self.locale = locale
        self.appIcon = appIcon
        self.appName = appName
        self.paneLabel = paneLabel
        self.osProfile = osProfile
        self.permission = permission
    }

    var body: some View {
        if deniedFallback {
            ZStack {
                if phase == 0 && fallbackSubphase == 0 {
                    deniedFallbackRootListView
                        .transition(.opacity)
                } else {
                    deniedFallbackSubpaneView(activePhase: max(phase, 1))
                        .transition(.opacity)
                }
            }
            .task(id: "\(phase)-\(permission?.id ?? "")-\(osProfile.rawValue)") {
                guard phase == 0 else {
                    fallbackSubphase = 1
                    return
                }
                while !Task.isCancelled {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        fallbackSubphase = 0
                    }
                    try? await Task.sleep(for: .milliseconds(2400))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeInOut(duration: 0.28)) {
                        fallbackSubphase = 1
                    }
                    try? await Task.sleep(for: .milliseconds(2400))
                }
            }
        } else {
            ZStack {
                VStack(spacing: 8) {
                    Image(nsImage: appIcon)
                        .resizable()
                        .frame(width: 34, height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "\(appName) would like access",
                            zhHans: "“\(appName)”想要请求此权限",
                            zhHant: "「\(appName)」想要要求此權限",
                            ja: "\(appName) がアクセスを求めています",
                            ko: "\(appName)이(가) 접근 권한을 요청함",
                            de: "„\(appName)“ möchte Zugriff",
                            fr: "\(appName) souhaite accéder",
                            es: "\(appName) quiere acceso"
                        )
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    Text(
                        GrantStrings.text(
                            locale: locale,
                            en: "Click Allow in the system alert to continue",
                            zhHans: "请在系统弹窗中点击「允许」继续",
                            zhHant: "請在系統提示中按一下「允許」",
                            ja: "ダイアログで「許可」をクリック",
                            ko: "알림에서 ‘허용’을 클릭하여 계속",
                            de: "Klicke im Hinweis auf „Erlauben“",
                            fr: "Cliquez sur « Autoriser » pour continuer",
                            es: "Pulsa «Permitir» en el aviso"
                        )
                    )
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                    HStack(spacing: 8) {
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Don’t Allow",
                                zhHans: "不允许",
                                zhHant: "不允許",
                                ja: "許可しない",
                                ko: "허용 안 함",
                                de: "Nicht erlauben",
                                fr: "Refuser",
                                es: "No permitir"
                            )
                        )
                        .font(.system(size: 9.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.1)))

                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Allow",
                                zhHans: "允许",
                                zhHant: "允許",
                                ja: "許可",
                                ko: "허용",
                                de: "Erlauben",
                                fr: "Autoriser",
                                es: "Permitir"
                            )
                        )
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.accentColor))
                        .overlay(
                            Group {
                                if phase >= 1 {
                                    TargetPulseRing(color: .white, cornerRadius: 7)
                                }
                            }
                        )
                    }
                    .padding(.top, 4)
                }
                .padding(14)
                .frame(width: 248)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
                )

                MiniatureCursor(
                    position: phase == 0 ? CGPoint(x: 156, y: 80) : CGPoint(x: 214, y: 128),
                    isClicking: phase >= 1
                )
            }
        }
    }

    @ViewBuilder
    private var deniedFallbackRootListView: some View {
        if let permission, permission == .notifications {
            AppleNotificationsListStage(
                locale: locale,
                appIcon: appIcon,
                appName: appName
            )
        } else {
            ApplePrivacyRootListStage(
                permission: permission,
                fallbackTitle: paneLabel,
                osProfile: osProfile,
                locale: locale
            )
        }
    }

    @ViewBuilder
    private func deniedFallbackSubpaneView(activePhase: Int) -> some View {
        if let permission {
            let spec = ApplePrivacyPaneVisualSpec.spec(for: permission, osProfile: osProfile, locale: locale)
            AppleSettingsSubpaneStage(
                phase: activePhase,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: spec.target.label,
                icon: spec.target.icon,
                badgeColor: spec.target.badgeColor,
                showsPlusButton: false,
                controlStyle: spec.controlStyle,
                activeTogglePhase: 1,
                touchIDPhase: nil
            )
        } else {
            AppleSettingsSubpaneStage(
                phase: activePhase,
                supportsDrag: false,
                locale: locale,
                appIcon: appIcon,
                appName: appName,
                paneLabel: paneLabel,
                icon: "lock.shield.fill",
                badgeColor: .gray,
                showsPlusButton: false,
                controlStyle: .toggle,
                activeTogglePhase: 1,
                touchIDPhase: nil
            )
        }
    }
}
