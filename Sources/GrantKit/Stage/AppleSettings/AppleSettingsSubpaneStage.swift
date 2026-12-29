import AppKit
import SwiftUI

struct AppleSettingsSubpaneStage: View {
    let phase: Int
    let supportsDrag: Bool
    let locale: GrantLocale
    let appIcon: NSImage
    let appName: String
    let paneLabel: String
    var icon: String = "lock.shield.fill"
    var badgeColor: Color = .gray
    var showsPlusButton: Bool = true
    var controlStyle: AppleSubpaneControlStyle = .toggle
    var activeTogglePhase: Int = 1
    var touchIDPhase: Int? = 2

    var body: some View {
        let isEnabled = phase >= activeTogglePhase
        let isTouchID = touchIDPhase.map { phase >= $0 } ?? false
        let displayTitle = controlStyle == .notificationsDetail ? appName : paneLabel

        ZStack {
            VStack(spacing: 0) {
                AppleSettingsNavBar(
                    title: displayTitle,
                    icon: controlStyle == .notificationsDetail ? nil : icon,
                    badgeColor: badgeColor
                )

                VStack(spacing: 0) {
                    primaryRow(isEnabled: isEnabled)
                    if case .disclosureToggle(let targetAppName) = controlStyle {
                        Divider().padding(.leading, 38)
                        HStack(spacing: 7) {
                            AppleIconBadge(systemImage: "face.smiling.fill", color: .blue, size: 16)
                            Text(targetAppName)
                                .font(.system(size: 9.5, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            AppleMiniSwitch(isOn: isEnabled)
                        }
                        .padding(.leading, 28)
                        .padding(.trailing, 10)
                        .frame(height: 34)
                        .background(isEnabled ? Color.accentColor.opacity(0.08) : Color.clear)
                        .overlay(
                            Group {
                                if phase == activeTogglePhase {
                                    TargetPulseRing(cornerRadius: 6).padding(2)
                                }
                            }
                        )
                    } else if controlStyle != .notificationsDetail {
                        Divider().padding(.leading, 38)
                        placeholderRow
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color(nsColor: .controlBackgroundColor))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                )
                .padding(.horizontal, 12)
                .padding(.top, 4)

                Spacer()

                if isTouchID {
                    HStack(spacing: 6) {
                        Image(systemName: "touchid")
                            .font(.system(size: 14))
                            .foregroundStyle(.green)
                        Text(
                            GrantStrings.text(
                                locale: locale,
                                en: "Confirm with Touch ID",
                                zhHans: "输入密码或触控 ID 确认",
                                zhHant: "使用 Touch ID 或密碼確認",
                                ja: "Touch ID で確認",
                                ko: "Touch ID로 확인",
                                de: "Mit Touch ID bestätigen",
                                fr: "Confirmer avec Touch ID",
                                es: "Confirmar con Touch ID"
                            )
                        )
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.green)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    }
                    .padding(.bottom, 12)
                } else if showsPlusButton {
                    HStack(spacing: 0) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .frame(width: 22, height: 20)
                            .overlay(
                                Group {
                                    if phase < activeTogglePhase && !supportsDrag {
                                        TargetPulseRing(cornerRadius: 4)
                                    }
                                }
                            )
                        Divider().frame(height: 12)
                        Image(systemName: "minus")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.tertiary)
                            .frame(width: 22, height: 20)
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color(nsColor: .controlBackgroundColor))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.75)
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 10)
                }
            }

            if phase < activeTogglePhase && showsPlusButton {
                MiniatureCursor(
                    position: supportsDrag ? CGPoint(x: 150, y: 74) : CGPoint(x: 24, y: 164),
                    isClicking: true
                )
            } else if phase == activeTogglePhase {
                cursorForControl
            }
        }
    }

    @ViewBuilder
    private func primaryRow(isEnabled: Bool) -> some View {
        switch controlStyle {
        case .toggle:
            HStack(spacing: 8) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 4.5))
                Text(appName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                AppleMiniSwitch(isOn: isEnabled)
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(isEnabled ? Color.accentColor.opacity(0.10) : Color.clear)
            .overlay(
                Group {
                    if phase == activeTogglePhase {
                        TargetPulseRing(cornerRadius: 7).padding(1)
                    }
                }
            )
            .opacity(phase < activeTogglePhase && supportsDrag ? 0.45 : 1.0)
            .offset(y: phase < activeTogglePhase && supportsDrag ? 18 : 0)

        case .disclosureToggle:
            HStack(spacing: 6) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 8.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                Text(appName)
                    .font(.system(size: 10, weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .frame(height: 34)

        case .accessMenu:
            let menuLabel = isEnabled
                ? GrantStrings.text(
                    locale: locale,
                    en: "Full Access",
                    zhHans: "完全访问",
                    zhHant: "完整取用權限",
                    ja: "フルアクセス",
                    ko: "전체 접근",
                    de: "Voller Zugriff",
                    fr: "Accès complet",
                    es: "Acceso total"
                )
                : GrantStrings.text(
                    locale: locale,
                    en: "None",
                    zhHans: "无",
                    zhHant: "無",
                    ja: "なし",
                    ko: "없음",
                    de: "Ohne",
                    fr: "Aucun",
                    es: "Ninguna"
                )
            HStack(spacing: 8) {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 20, height: 20)
                    .clipShape(RoundedRectangle(cornerRadius: 4.5))
                Text(appName)
                    .font(.system(size: 10.5, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 4)
                HStack(spacing: 3) {
                    Text(menuLabel)
                        .font(.system(size: 9, weight: .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(isEnabled ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.08))
                )
                .overlay(
                    Group {
                        if phase == activeTogglePhase {
                            TargetPulseRing(cornerRadius: 5)
                        }
                    }
                )
            }
            .padding(.horizontal, 10)
            .frame(height: 38)

        case .notificationsDetail:
            HStack(spacing: 8) {
                Text(
                    GrantStrings.text(
                        locale: locale,
                        en: "Allow notifications",
                        zhHans: "允许通知",
                        zhHant: "允許通知",
                        ja: "通知を許可",
                        ko: "알림 허용",
                        de: "Mitteilungen erlauben",
                        fr: "Autoriser les notifications",
                        es: "Permitir notificaciones"
                    )
                )
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                Spacer()
                AppleMiniSwitch(isOn: isEnabled)
            }
            .padding(.horizontal, 10)
            .frame(height: 40)
            .background(isEnabled ? Color.accentColor.opacity(0.10) : Color.clear)
            .overlay(
                Group {
                    if phase == activeTogglePhase {
                        TargetPulseRing(cornerRadius: 7).padding(1)
                    }
                }
            )
        }
    }

    private var placeholderRow: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.primary.opacity(0.12))
                .frame(width: 20, height: 20)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.primary.opacity(0.1))
                .frame(width: 84, height: 8)
            Spacer()
            if case .accessMenu = controlStyle {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: 44, height: 16)
            } else {
                AppleMiniSwitch(isOn: false)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
    }

    private var cursorForControl: some View {
        switch controlStyle {
        case .disclosureToggle:
            MiniatureCursor(position: CGPoint(x: 292, y: 92), isClicking: true)
        case .accessMenu:
            MiniatureCursor(position: CGPoint(x: 270, y: 58), isClicking: true)
        case .toggle, .notificationsDetail:
            MiniatureCursor(position: CGPoint(x: 292, y: 58), isClicking: true)
        }
    }
}
